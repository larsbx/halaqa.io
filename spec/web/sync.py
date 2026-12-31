"""W5 offline, one local reader per SQLite file. No transport or review decision."""
from __future__ import annotations

from base64 import b64encode
from dataclasses import dataclass
from pathlib import Path
import json
import sqlite3
import subprocess

from w3 import publisher as w

MAX_PACKETS, MAX_BYTES, MAX_PAIR = 64, 1 << 20, 1 << 18
BRIDGE = Path(__file__).with_name("sync-release.mjs")
EMPTY = b'{\n  "publisher": "https://halaqa.io/",\n  "epoch": 0,\n  "keys": []\n}\n'


@dataclass(frozen=True)
class Seconds:
    value: int


@dataclass(frozen=True)
class Milliseconds:
    value: int


@dataclass(frozen=True)
class Reader:
    seconds: Seconds
    millis: Milliseconds
    raw_pins: tuple[dict, ...] = ()
    spki_policy: bytes = EMPTY


@dataclass(frozen=True)
class Individual:
    wire: bytes


@dataclass(frozen=True)
class Release:
    manifest: bytes
    detached: bytes


Packet = Individual | Release


@dataclass(frozen=True)
class AuthorId:
    digest: str


@dataclass(frozen=True)
class ReleaseId:
    publisher: str
    epoch: int
    manifest: str
    w2: str


@dataclass(frozen=True)
class EnvelopeId:
    digest: str


@dataclass(frozen=True)
class BundleEntry:
    pair: str
    position: int


@dataclass(frozen=True)
class Report:
    identity: AuthorId | ReleaseId
    body: bytes
    claim_id: str
    w2: str
    slot: tuple | None


@dataclass(frozen=True)
class Copy:
    identity: EnvelopeId | BundleEntry
    report: Report
    packet: Packet


@dataclass(frozen=True)
class Inventory:
    copies: frozenset[Copy]

    @property
    def reports(self):
        return frozenset(c.report for c in self.copies)

    def missing_from(self, other: Inventory) -> frozenset[Packet]:
        # Exact comparison even inside overlapping ID buckets. Send a whole
        # release once. Never use equality of the two report lists to stop.
        return frozenset(c.packet for c in self.copies - other.copies)


@dataclass(frozen=True)
class View:
    inventory: Inventory
    observations: dict[Copy, str]
    conflicts: frozenset[tuple[str, Copy, Copy]]
    visible: frozenset[Report]


def _release(packet, policy, millis):
    data = {"policy": b64encode(policy).decode()}
    if packet is not None:
        data.update(manifest=b64encode(packet.manifest).decode(),
                    detached=b64encode(packet.detached).decode())
    try:
        out = subprocess.run(["node", BRIDGE], input=w.compact(dict(data, millis=millis)),
                             capture_output=True, timeout=10, check=True)
        return json.loads(out.stdout)
    except (OSError, subprocess.SubprocessError, ValueError) as e:
        raise w.Refused("release verification") from e


def _raw_binding(pin):
    return w.scope(pin) + (pin["public_key"],)


def _pins(reader):
    w.require(type(reader.seconds) is Seconds and type(reader.millis) is Milliseconds
              and w.number(reader.seconds.value) and w.number(reader.millis.value), "clock")
    w.require(type(reader.spki_policy) is bytes, "policy")
    pins = {}
    for supplied in reader.raw_pins:
        w.require(type(supplied) is dict and "public_key" in supplied, "policy")
        p = supplied.copy()
        # Exercise the pilot's strict policy checks even for an absent copy.
        w._recognize({"body": p | {"written_at": 0}, "public_key": p["public_key"]},
                     p, reader.seconds.value)
        k = _raw_binding(p)
        w.require(k not in pins, "duplicate raw binding")
        pins[k] = p
    return pins


def _rows(packet, reader, pins, denied):
    if type(packet) is Individual:
        env, _ = w.check_copy(packet.wire)
        b = env["body"]
        scope = w.scope(b)
        key = scope + (env["public_key"],)
        pin = pins.get(key)
        status = w._recognize(env, pin, reader.seconds.value)
        if ("raw", *key) in denied:
            status = "fails"
        content = b["content"]
        r = Report(AuthorId(env["report_id"]), w.compact(b), content["claimId"],
                   content["id"], scope + (b["slot"],))
        yield Copy(EnvelopeId(w.digest(packet.wire)), r, packet), status
    else:
        result = _release(packet, reader.spki_policy, reader.millis.value)
        status = result["recognition"]
        if ("spki", result["publisher"], result["epoch"], result["keyId"]) in denied:
            status = "revoked"
        pair = w.digest(b"w5-offline-pair\0" + w.block(packet.manifest) + w.block(packet.detached))
        rows = json.loads(packet.manifest)["reports"]
        w.require(len(rows) <= 64, "release count")
        for n, item in enumerate(rows):
            rid = ReleaseId(result["publisher"], result["epoch"], result["manifest"], item["id"])
            r = Report(rid, packet.manifest, item["claimId"], item["id"], None)
            yield Copy(BundleEntry(pair, n), r, packet), status


def conflicts(copies, remembered):
    """Structural ambiguity is unconditional. A slot requires local history."""
    buckets = {}
    found = set()
    for c in copies:
        r = c.report
        groups = [("copy", c.identity), ("report", r.identity)]
        if r.slot is not None and r in remembered:
            groups.append(("slot", r.slot))
        for group in groups:
            kind, _ = group
            previous = buckets.setdefault(group, [])
            for other in previous:
                if ((kind == "copy" and c.packet != other.packet)
                        or (kind == "report" and r != other.report)
                        or (kind == "slot" and r.identity != other.report.identity)):
                    found.update(((kind, c, other), (kind, other, c)))
            previous.append(c)
    return frozenset(found)


def _record(packet):
    if type(packet) is Individual:
        w.require(type(packet.wire) is bytes and 0 < len(packet.wire) <= 4096, "envelope")
        return ("individual", packet.wire, b"")
    w.require(type(packet) is Release and type(packet.manifest) is bytes
              and type(packet.detached) is bytes and packet.manifest and packet.detached
              and len(packet.manifest) + len(packet.detached) <= MAX_PAIR, "pair")
    return ("release", packet.manifest, packet.detached)


class Store:
    """Private single-reader store. Only the permitted packets cross a boundary."""
    def __init__(self, path):
        self.db = sqlite3.connect(path)
        self.db.executescript("""
          CREATE TABLE IF NOT EXISTS packets(
            id INTEGER PRIMARY KEY, kind TEXT NOT NULL, a BLOB NOT NULL, b BLOB NOT NULL,
            UNIQUE(kind,a,b));
          CREATE TABLE IF NOT EXISTS seen(
            packet INTEGER NOT NULL, position INTEGER NOT NULL,
            PRIMARY KEY(packet,position));
          CREATE TABLE IF NOT EXISTS revoked(binding BLOB PRIMARY KEY);
        """)

    def close(self):
        self.db.close()

    def receive(self, packets):
        # One bounded atomic batch. No authorisation comes from storage.
        with self.db:
            self.db.execute("BEGIN IMMEDIATE")
            count, size = self.db.execute(
                "SELECT count(*),coalesce(sum(length(a)+length(b)),0) FROM packets").fetchone()
            total = 0
            for i, packet in enumerate(packets):
                w.require(i < MAX_PACKETS, "batch count")
                row = _record(packet)
                length = len(row[1]) + len(row[2])
                total += length
                w.require(total <= MAX_BYTES, "batch bytes")
                if not self.db.execute("INSERT OR IGNORE INTO packets(kind,a,b) VALUES(?,?,?)", row).rowcount:
                    continue
                count, size = count + 1, size + length
                w.require(count <= MAX_PACKETS and size <= MAX_BYTES, "store capacity")
                # Validate every new packet independently of the sender's view.
                list(_rows(packet, Reader(Seconds(0), Milliseconds(0)), {}, set()))

    def _read(self, reader, pins, denied):
        for number, kind, a, b in self.db.execute("SELECT id,kind,a,b FROM packets"):
            w.require(kind in ("individual", "release") and (kind != "individual" or not b), "store")
            packet = Individual(a) if kind == "individual" else Release(a, b)
            _record(packet)
            for n, (c, status) in enumerate(_rows(packet, reader, pins, denied)):
                yield (number, n), c, status

    def inventory(self):
        return Inventory(frozenset(c for _, c, _ in
                         self._read(Reader(Seconds(0), Milliseconds(0)), {}, set())))

    def assess(self, reader):
        """Reverify on use. Positive observations can only sustain a fork hold."""
        pins = _pins(reader)
        policy = _release(None, reader.spki_policy, reader.millis.value)
        withdrawals = {("raw", *k) for k, pin in pins.items() if pin["revoked"]}
        withdrawals.update(("spki", policy["publisher"], policy["epoch"], p["keyId"])
                           for p in policy["keys"] if p["revoked"])
        # Commit independently of inventory availability and verification.
        with self.db:
            self.db.executemany("INSERT OR IGNORE INTO revoked VALUES(?)",
                                ((w.compact(k),) for k in withdrawals))
        with self.db:
            self.db.execute("BEGIN IMMEDIATE")
            denied = {tuple(json.loads(row[0])) for row in self.db.execute("SELECT binding FROM revoked")}
            seen = set(self.db.execute("SELECT packet,position FROM seen"))
            status, history = {}, set()
            for loc, c, result in self._read(reader, pins, denied):
                status[c] = result
                if result in ("holds", "recognised"):
                    seen.add(loc)
                if loc in seen:
                    history.add(c.report)
            self.db.executemany("INSERT OR IGNORE INTO seen VALUES(?,?)", seen)
            faults = conflicts(status, history)
            blocked = {c.report.identity for _, c, _ in faults}
            visible = frozenset(c.report for c, s in status.items()
                                if s in ("holds", "recognised") and c.report.identity not in blocked)
            return View(Inventory(frozenset(status)), status, faults, visible)


def reconcile(left: Store, right: Store, permit) -> tuple[frozenset[Packet], frozenset[Packet]]:
    """Offline round on a pre-authorised common slice. A release is indivisible.

    The caller supplies a fixed predicate on packets. Each host filters before
    comparison. A failed second transfer leaves the first available for retry.
    """
    def offer(host):
        inventory = host.inventory()
        allowed = {p for p in {c.packet for c in inventory.copies} if permit(p) is True}
        return Inventory(frozenset(c for c in inventory.copies if c.packet in allowed))

    a, b = offer(left), offer(right)
    to_left, to_right = b.missing_from(a), a.missing_from(b)
    left.receive(to_left)
    right.receive(to_right)
    return to_left, to_right
