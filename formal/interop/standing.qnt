// Finite projection for StandingGovernanceCases. 11, 12 and 21 identify
// exact declarations (epoch, terms). Admitted logs use signer 1 only.
module standing {
  type Facts = {
    withdrawn: bool, lostEnd: bool, lostReturn: bool, contested: bool,
    ended: bool, opposed: bool, endedNew: bool
  }
  type State = {
    facts: Facts, history: List[int], epoch: int,
    peer: Facts, peerHistory: List[int], split: bool, blocked: bool
  }
  type Attempt = { result: str, state: State }
  pure val emptyFacts: Facts = {
    withdrawn: false, lostEnd: false, lostReturn: false, contested: false,
    ended: false, opposed: false, endedNew: false
  }
  pure val initial: State = {
    facts: emptyFacts, history: List(), epoch: 1,
    peer: emptyFacts, peerHistory: List(), split: false, blocked: false
  }

  pure def pool(a: Facts, b: Facts): Facts = {
    withdrawn: a.withdrawn or b.withdrawn, lostEnd: a.lostEnd or b.lostEnd,
    lostReturn: a.lostReturn or b.lostReturn, contested: a.contested or b.contested,
    ended: a.ended or b.ended, opposed: a.opposed or b.opposed, endedNew: a.endedNew or b.endedNew
  }

  pure def headId(h: List[int]): int = if (h.length() == 0) 0 else h.nth(0)
  pure def resolve(xs: Set[str]): str =
    if (xs.contains("outOfScope")) "outOfScope"
    else if (xs.contains("deny")) "deny"
    else if (xs.contains("conflict")) "conflict"
    else if (xs.contains("unresolved")) "unresolved"
    else "permit"

  pure def evidence(pro: bool, con: bool): str =
    if (pro and con) "conflict" else if (pro) "permit"
    else if (con) "deny" else "unresolved"

  pure def continuing(mode: str, f: Facts, id: int): str = {
    val ended = (id == 11 and f.ended) or (id == 21 and f.endedNew)
    val opposed = id == 11 and f.opposed
    if (ended or opposed) evidence(opposed, ended)
    else if (mode == "noDefault") "unresolved" else "permit"
  }

  pure def review(mode: str, s: State, h: List[int], prior: int, id: int, actor: int): str = {
    val f = s.facts
    val old = headId(h)
    val scope = mode != "wrongCharter" and id / 10 == s.epoch and old == prior
    val eligible = actor == 1 or actor == 4
    val firstKey = s.epoch == 1 and actor == 1
    val grant = if (not(eligible) or (firstKey and f.withdrawn)) "deny"
      else if (firstKey and f.contested) "conflict"
      else if (s.epoch == 2 and mode == "oldGrant") "unresolved" else "permit"
    val succession = if (old == 0) "permit" else resolve(Set(
      if (old / 10 > s.epoch or h.indices().exists(i => h.nth(i) == id)) "deny" else "permit",
      evidence((old == 11 and f.ended) or (old == 21 and f.endedNew), old == 11 and f.opposed),
      if (mode == "closed" or mode == "noRole" or (s.epoch == 2 and f.lostReturn)) "deny"
      else if (mode == "missingLink") "unresolved" else "permit"
    ))
    resolve(Set(
      if (scope) "permit" else "outOfScope", grant, succession, continuing(mode, f, id),
      if (mode == "unsigned" or (mode == "badKey" and s.epoch == 2)) "unresolved" else "permit"
    ))
  }

  pure def live(mode: str, s: State): str =
    if (s.blocked) "conflict"
    else if (s.history.length() == 0) "outOfScope"
    else {
      val rest = s.history.tail()
      review(mode, s, rest, headId(rest), headId(s.history), 1)
    }

  pure def propose(mode: str, s: State, prior: int, id: int, actor: int): Attempt = {
    val result = review(mode, s, s.history, prior, id, actor)
    { result: result, state: if (result == "permit")
      { ...s, history: List(id).concat(s.history) } else s }
  }

  pure def finish(mode: str, s: State, ev: str): Attempt = {
    val remote = ev == "remoteClose"
    val f = if (remote) s.peer else s.facts
    val h = if (remote) s.peerHistory else s.history
    val target = if (ev == "closeNew") 21 else 11
    val leave = ev == "leave" or ev == "proxyLeave"
    val result = resolve(Set(
      if (mode == "wrongCharter" or target / 10 != s.epoch or headId(h) != target
        or ev == "otherTarget") "outOfScope" else "permit",
      if (leave) {
        if (mode == "noLeave" or ev == "proxyLeave") "deny" else "permit"
      } else if (ev == "wrongRole" or ev == "wrongGround" or (s.epoch == 1 and f.lostEnd))
        "deny" else if (mode == "oldGrant" and s.epoch == 2) "unresolved" else "permit",
      if (mode == "unsignedOrder") "unresolved"
      else if (mode == "dispute") "conflict" else "permit"
    ))
    val updated = if (target == 11) { ...f, ended: true } else { ...f, endedNew: true }
    { result: result, state: if (result != "permit") s
      else if (remote) { ...s, peer: updated } else { ...s, facts: updated } }
  }

  pure def ok(s: State): Attempt = { result: "permit", state: s }
  pure def attempt(mode: str, s: State, ev: str): Attempt = {
    val f = s.facts
    if (s.blocked) { result: "conflict", state: s }
    else if (ev == "accept") propose(mode, s, 0, 11, 1)
    else if (ev == "mismatch") { result: "outOfScope", state: s }
    else if (ev == "outsider") propose(mode, s, 0, 11, 3)
    else if (ev == "repeat") propose(mode, s, headId(s.history), 11, 4)
    else if (ev == "sameEpoch") propose(mode, s, 11, 12, 1)
    else if (ev == "return") propose(mode, s, 11, 21, 1)
    else if (ev == "bypass") propose(mode, s, 0, 21, 1)
    else if (ev == "rotate") ok({ ...s, epoch: 2 })
    else if (ev == "withdrawAccept") ok({ ...s, facts: { ...f, withdrawn: true } })
    else if (ev == "withdrawEnd") ok({ ...s, facts: { ...f, lostEnd: true } })
    else if (ev == "withdrawReturn") ok({ ...s, facts: { ...f, lostReturn: true } })
    else if (ev == "againstEnd") ok({ ...s, facts: { ...f, opposed: true } })
    else if (ev == "contest") ok({ ...s, facts: { ...f, contested: true } })
    else if (ev == "partition") ok({ ...s, peer: f, peerHistory: s.history, split: true })
    else if (ev == "remoteOther") {
      val x = propose(mode, { ...s, history: s.peerHistory, facts: s.peer }, 0, 12, 1)
      { result: x.result, state: { ...s, peerHistory: x.state.history } }
    }
    else if (ev == "remoteContest") ok({ ...s, peer: { ...s.peer, contested: true } })
    else if (ev == "remoteWithdraw") ok({ ...s, peer: { ...s.peer, withdrawn: true } })
    else if (ev == "recover") {
      if (s.history != s.peerHistory) { result: "conflict", state: { ...s, blocked: true } }
      else ok({ ...s, facts: pool(f, s.peer), split: false })
    } else if (Set("close", "closeNew", "otherTarget", "wrongRole", "wrongGround",
      "leave", "proxyLeave", "remoteClose").contains(ev)) finish(mode, s, ev)
    else { result: "unknown", state: s }
  }

  type Row = { result: str, standing: str, charterEpoch: int, history: List[int],
    ended: bool, opposed: bool, endedNew: bool, withdrawn: bool, split: bool, blocked: bool }
  pure def snapshot(mode: str, x: Attempt): Row = {
    val s = x.state
    { result: x.result, standing: live(mode, s), charterEpoch: s.epoch, history: s.history,
      ended: s.facts.ended, opposed: s.facts.opposed, endedNew: s.facts.endedNew,
      withdrawn: s.facts.withdrawn, split: s.split, blocked: s.blocked }
  }

  pure def trace(mode: str, events: List[str]): List[Row] =
    events.foldl({ state: initial, rows: List() }, (acc, ev) => {
      val x = attempt(mode, acc.state, ev)
      { state: x.state, rows: acc.rows.append(snapshot(mode, x)) }
    }).rows
}
