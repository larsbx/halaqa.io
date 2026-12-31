"""Local, synchronous Lean validation. No peer supplies code, policy or JSON."""
import json
import subprocess
from pathlib import Path

import checkpoint as c


def atom(s):
    """Injective embedding of opaque text, including leading zeroes."""
    return int.from_bytes(b'\1' + s.encode('utf-8'), 'big')


def identity(i):
    if isinstance(i, c.w5.AuthorId):
        return {"individual": {"id": list(i.digest.encode())}}
    return {"release": dict(publisher=atom(i.publisher), epoch=i.epoch,
                            manifest=list(i.manifest.encode()), w2=list(i.w2.encode()))}


def floor(f):
    return dict(stream=atom(f.stream), anchor=atom(f.anchor), clock=f.clock,
                height=f.height, tag=atom(f.tag), seen=list(map(atom, f.observed)),
                denied=list(map(atom, f.revoked)))


def copy(scope, tag, b, pub):
    e = b["event"]
    op = e["kind"]
    if op == "pulse":
        event = "pulse"
    else:
        i = identity(c.report_id(scope, e["id"]))
        event = ({"replace": {"old": i, "next": identity(c.report_id(scope, e["next"]))}}
                 if op == "replace" else {op: {"id": i}})
    tip = dict(stream=atom(b["stream"]), height=b["height"], tag=atom(tag),
               issued=b["issued"], untilTime=b["expires"])
    return dict(body=dict(tip=tip, parent=atom(b["parent"]), event=event), signer=atom(pub))


def receipt(r):
    return dict(after=floor(r.floor), hold=None if r.status == "fresh" else r.status,
                listed=list(map(identity, r.listed)), candidates=list(map(identity, r.candidates)),
                retired=[[identity(i), identity(j) if j is not None else None]
                         for i, j in r.retired.items()],
                pending=list(map(atom, r.pending)), conflicts=list(map(atom, r.conflicts)))


class Mismatch(RuntimeError):
    pass


class LeanChecker:
    """One process per serial caller. Any error aborts the enclosing transaction."""
    def __init__(self, lean="lean"):
        self.lean = lean

    def __enter__(self):
        self.process = subprocess.Popen(
            [self.lean, "-DwarningAsError=true", "--run", str(Path(__file__).with_name("CheckTime.lean"))],
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
        return self

    def __exit__(self, kind, *_):
        with self.process as proc:
            proc.stdin.close()
            if proc.wait() and kind is None:
                raise Mismatch("Lean checker failed")

    def verify(self, **message):
        self.process.stdin.write(json.dumps(message, separators=(",", ":")) + "\n")
        self.process.stdin.flush()
        if self.process.stdout.readline() != "ok\n":
            raise Mismatch("Lean rejected " + message["op"])

    def deliver(self, before, after, old, incoming, result):
        self.verify(op="deliver", before=floor(before), after=floor(after),
                    old=[x.hex() for x in old], incoming=[x.hex() for x in incoming],
                    result=[x.hex() for x in result])

    def deny(self, before, keys, after):
        self.verify(op="deny", before=floor(before), keys=list(map(atom, keys)), after=floor(after))

    def read(self, scope, old, witness, copies, policy, now, advertised, visible, result):
        request = dict(before=floor(old), witness=None if witness is None else floor(witness),
                       copies=[copy(scope, *p) for p in copies],
                       grants=[dict(signer=atom(g.public), first=g.first, last=g.last,
                                    actions=list(g.actions)) for g in policy.grants],
                       now=now, budget=policy.max_age.value,
                       advertised=None if advertised is None else atom(advertised),
                       visible=list(map(identity, visible)))
        self.verify(op="read", request=request, result=None if result is None else receipt(result))
