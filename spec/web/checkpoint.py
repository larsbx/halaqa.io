"""W6 offline experiment. One trusted local journal per reader and stream."""
from __future__ import annotations

from dataclasses import dataclass
import json
import sqlite3

import sync as w5
from w3 import publisher as w

DOMAIN = b"halaqa.web.checkpoint/offline-1\0"
BODY = b"halaqa.web.checkpoint-id/offline-1\0"
ACTIONS = frozenset(("pulse", "publish", "withdraw", "replace"))
MAX_RECORDS = 128
require = w.require


def digest(x):
    return w.matches(w.frame.HASH, x)


def stream_id(scope):
    """The local stream binds one individual scope or one release publisher and epoch."""
    if scope.get("kind") == "individual":
        w.fields(scope, "kind author site halaqa_id charter_hash epoch")
        w.scope(scope)
    else:
        w.fields(scope, "kind publisher epoch")
        require(scope["kind"] == "release" and scope["publisher"] == "https://halaqa.io/"
                and w.number(scope["epoch"]), "release scope")
    return w.digest(b"halaqa.web.checkpoint-stream/offline-1\0" + w.block(w.compact(scope)))


def report_id(scope, value):
    if scope["kind"] == "individual":
        require(digest(value), "individual report")
        return w5.AuthorId(value)
    w.fields(value, "manifest w2")
    require(digest(value["manifest"]) and digest(value["w2"]), "release report")
    return w5.ReleaseId(scope["publisher"], scope["epoch"], value["manifest"], value["w2"])


def in_scope(scope, r):
    if scope["kind"] == "individual":
        return isinstance(r.identity, w5.AuthorId) and r.slot[:-1] == w.scope(scope)
    return isinstance(r.identity, w5.ReleaseId) and (
        r.identity.publisher, r.identity.epoch) == (scope["publisher"], scope["epoch"])


@dataclass(frozen=True)
class Grant:
    # Independent reader input for this journal only. No key succession by signature.
    public: str
    first: int
    last: int
    actions: frozenset[str]
    stream: str


@dataclass(frozen=True)
class Policy:
    grants: tuple[Grant, ...]
    max_age: w5.Seconds
    revoked: frozenset[str] = frozenset()


@dataclass(frozen=True)
class Floor:
    stream: str
    anchor: str
    clock: int
    height: int
    tag: str
    observed: frozenset[str]
    revoked: frozenset[str]


@dataclass(frozen=True)
class Observation:
    status: str
    floor: Floor
    listed: frozenset
    retired: dict
    candidates: frozenset
    pending: frozenset
    conflicts: frozenset

    def reassess(self, dependencies):
        """Conservative dependency scan. Do not mutate past answers."""
        return {answer for answer, ids in dependencies.items()
                if any(i not in self.candidates for i in ids)}


def decode(wire, scope):
    env = w.parse(wire)
    w.fields(env, "body public signature")
    b = env["body"]
    w.fields(b, "stream height parent issued expires event")
    require(b["stream"] == stream_id(scope) and digest(b["parent"]), "stream or parent")
    require(all(w.number(b[k]) for k in ("height", "issued", "expires"))
            and 1 <= b["height"] <= MAX_RECORDS and b["issued"] < b["expires"], "bounds")
    event = b["event"]
    require(type(event) is dict and type(event.get("kind")) is str
            and event["kind"] in ACTIONS, "event")
    op = event["kind"]
    w.fields(event, {"pulse": "kind", "publish": "kind id", "withdraw": "kind id",
                     "replace": "kind id next"}[op])
    for field in ("id", "next"):
        if field in event:
            report_id(scope, event[field])
    message = w.block(w.compact(b))
    key = w.delivery._base64(env["public"], 32)
    sig = w.delivery._base64(env["signature"], 64)
    require(w.delivery.openssl_verify(key, DOMAIN + w.block(key) + message, sig), "signature")
    return w.digest(BODY + message), b, env["public"]


def _event(scope, e, listed, retired):
    op = e["kind"]
    if op == "pulse":
        return True
    i = report_id(scope, e["id"])
    if op == "publish":
        if i in listed or i in retired:
            return False
        listed.add(i)
        return True
    if i not in listed:
        return False
    new = None
    if op == "replace":
        new = report_id(scope, e["next"])
        if new in listed or new in retired:
            return False
        listed.add(new)
    listed.remove(i)
    retired[i] = new
    return True


def _validate(policy, stream, now):
    for t in (policy.max_age, now):
        require(type(t) is w5.Seconds and w.number(t.value), "seconds")
    require(policy.max_age.value > 0, "age")
    for grant in policy.grants:
        require(grant.stream == stream and w.number(grant.first) and w.number(grant.last)
                and 1 <= grant.first <= grant.last and type(grant.actions) is frozenset
                and grant.actions <= ACTIONS, "grant")
        w.delivery._base64(grant.public, 32)
    for key in policy.revoked:
        w.delivery._base64(key, 32)


class Journal:
    """Append-only evidence. The local clock, observed tags and denials never travel."""
    def __init__(self, path, scope, anchor):
        self.stream = stream_id(scope)
        self.scope = dict(scope)
        require(digest(anchor), "anchor")
        self.anchor = anchor
        self.db = sqlite3.connect(path)
        self.db.executescript("""
          CREATE TABLE IF NOT EXISTS evidence(wire BLOB PRIMARY KEY);
          CREATE TABLE IF NOT EXISTS memory(
            id INTEGER PRIMARY KEY CHECK(id=1), stream TEXT, anchor TEXT,
            clock INTEGER, height INTEGER, tag TEXT);
          CREATE TABLE IF NOT EXISTS seen(tag TEXT PRIMARY KEY);
          CREATE TABLE IF NOT EXISTS denied(pub TEXT PRIMARY KEY);
        """)
        with self.db:
            self.db.execute("INSERT OR IGNORE INTO memory VALUES(1,?,?,0,0,?)",
                            (self.stream, anchor, anchor))
        if self.db.execute("SELECT stream,anchor FROM memory").fetchone() != (self.stream, anchor):
            self.db.close()
            raise w.Refused("wrong journal")

    def close(self):
        self.db.close()

    def inventory(self):
        return frozenset(r[0] for r in self.db.execute("SELECT wire FROM evidence"))

    def receive(self, wires):
        with self.db:
            self.db.execute("BEGIN IMMEDIATE")
            for n, wire in enumerate(wires):
                require(n < MAX_RECORDS, "batch")
                decode(wire, self.scope)
                self.db.execute("INSERT OR IGNORE INTO evidence VALUES(?)", (wire,))
            require(self.db.execute("SELECT count(*) FROM evidence").fetchone()[0] <= MAX_RECORDS,
                    "capacity")

    def _floor(self):
        row = self.db.execute("SELECT stream,anchor,clock,height,tag FROM memory").fetchone()
        return Floor(*row, frozenset(r[0] for r in self.db.execute("SELECT tag FROM seen")),
                     frozenset(r[0] for r in self.db.execute("SELECT pub FROM denied")))

    def assess(self, policy, store, reader, *, advertised=None, witness=None):
        """Recheck the local W5 view and replay one serialised W6 observation.

        advertised is a claimed current tag, never inferred from delivery order.
        witness is an optional independently retained floor from this reader.
        """
        now = reader.seconds
        _validate(policy, self.stream, now)
        require(type(reader.millis) is w5.Milliseconds and w.number(reader.millis.value)
                and reader.millis.value // 1000 == now.value, "clock pair")
        require(advertised is None or digest(advertised), "advertised")
        # Persist learnt denials even when another verifier is unavailable.
        with self.db:
            self.db.executemany("INSERT OR IGNORE INTO denied VALUES(?)",
                                ((key,) for key in policy.revoked))
        view = store.assess(reader)
        with self.db:
            self.db.execute("BEGIN IMMEDIATE")
            old = self._floor()
            if witness is not None:
                require((witness.stream, witness.anchor) == (old.stream, old.anchor)
                        and witness.clock <= old.clock and witness.height <= old.height
                        and witness.observed <= old.observed and witness.revoked <= old.revoked
                        and (witness.height < old.height or witness.tag == old.tag),
                        "storage rollback")
            return self._project(policy, view, old, now.value, advertised, witness)

    def _project(self, policy, view, old, now, advertised, witness):
        known, accepted, conflicts = {}, set(), set()
        for wire in self.inventory():
            tag, b, pub = decode(wire, self.scope)
            # Keep both envelopes but never choose an ambiguous body by iteration order.
            require(tag not in known or known[tag] == b, "ambiguous checkpoint identity")
            known[tag] = b
            if pub not in old.revoked and any(
                    g.public == pub and g.first <= b["height"] <= g.last
                    and b["event"]["kind"] in g.actions for g in policy.grants):
                accepted.add(tag)
        seen = old.observed | accepted
        require(seen <= known.keys(), "lost evidence")
        by_height = {}
        for tag in seen:
            by_height.setdefault(known[tag]["height"], set()).add(tag)
        for group in by_height.values():
            if len(group) > 1:
                conflicts.update(group)
        self.db.executemany("INSERT OR IGNORE INTO seen VALUES(?)", ((t,) for t in accepted))

        listed, retired = set(), {}
        chain = [self.anchor]
        issued, expires = 0, 0
        status = "missing"
        for h in sorted(by_height):
            group = by_height[h]
            if h != len(chain):
                status = "gap"
                break
            if len(group) != 1:
                break
            tag, = group
            b = known[tag]
            if b["parent"] != chain[-1] or b["issued"] < issued:
                conflicts.add(tag)
                break
            if b["issued"] > now:
                status = "future"
                break
            if not _event(self.scope, b["event"], listed, retired):
                conflicts.add(tag)
                break
            chain.append(tag)
            issued, expires = b["issued"], b["expires"]
            status = "fresh" if now < min(expires, issued + policy.max_age.value) else "stale"

        for prior in (old, witness):
            if prior and prior.height < len(chain) and chain[prior.height] != prior.tag:
                conflicts.update((prior.tag, chain[prior.height]))
        # Never lower the committed head. An earlier fork may shorten the
        # unambiguous prefix, so projections remain held for review.
        if conflicts:
            status = "fork"
        elif seen - accepted:
            status = "unrecognised"
        elif advertised is not None and advertised not in seen:
            status = "unknownHead"
        height, head = old.height, old.tag
        if not conflicts and not (seen - accepted) and len(chain) - 1 > height:
            height, head = len(chain) - 1, chain[-1]
        if (now < old.clock or (advertised == self.anchor and height > 0)
                or (advertised in seen and known[advertised]["height"] < height)):
            status = "rollback"
        if conflicts or seen - accepted or len(chain) - 1 < old.height:
            # Preserve the prior ledger as history only. A newly discovered
            # earlier fork or reversed clock cannot revive a retired report.
            listed, retired, history = set(), {}, []
            cursor = old.tag
            for level in range(old.height, 0, -1):
                require(cursor in seen and known[cursor]["height"] == level, "lost prefix")
                history.append(cursor)
                cursor = known[cursor]["parent"]
            require(cursor == self.anchor, "lost anchor")
            chain = [self.anchor, *reversed(history)]
            for tag in chain[1:]:
                require(_event(self.scope, known[tag]["event"], listed, retired), "lost history")
        self.db.execute("UPDATE memory SET clock=?,height=?,tag=? WHERE id=1",
                        (max(now, old.clock), height, head))
        visible = {r.identity for r in view.visible if in_scope(self.scope, r)}
        candidates = listed & visible if status == "fresh" else set()
        return Observation(status, self._floor(), frozenset(listed), retired,
                           frozenset(candidates), frozenset(seen - set(chain)), frozenset(conflicts))


def reconcile(a, b, permit):
    """One offline W6 round. W5 packet exchange is separately permitted."""
    require((a.stream, a.anchor) == (b.stream, b.anchor), "different streams")
    left, right = a.inventory(), b.inventory()
    a.receive(x for x in right - left if permit(x) is True)
    b.receive(x for x in left - right if permit(x) is True)
