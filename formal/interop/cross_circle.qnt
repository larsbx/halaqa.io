module cross_circle {
  type Epoch = First | Next
  type Transport = Absent | Received | Authenticated
  type Act = Summary | Full
  type Duty = NoDuty | Pending | Discharged | Referred
  type Evidence = { pro: bool, con: bool }
  type Snapshot = { epoch: Epoch, aligned: bool, evidence: Evidence }
  type Plan = { view: Snapshot, act: Act }
  type PlanSlot = NoPlan | Planned(Plan)
  type Receipt = { plan: Plan, atCommit: Snapshot, hadGrant: bool, restricted: bool }
  type State = {
    epoch: Epoch, transport: Transport, aligned: bool, evidence: Evidence,
    grant: bool, restricted: bool, duty: Duty, priorDuty: Duty,
    plan: PlanSlot, receipts: List[Receipt]
  }
  type Event = Receive | Authenticate | Align | AdmitFor | AdmitAgainst
    | GrantSummary | RevokeSummary | RestrictSummary | OpenReview
    | Prepare(Act) | Commit | Refer | Rotate
  type Attempt = { accepted: bool, state: State }

  pure val silent: Evidence = { pro: false, con: false }
  pure val initial: State = {
    epoch: First, transport: Absent, aligned: false, evidence: silent,
    grant: false, restricted: false, duty: NoDuty, priorDuty: NoDuty,
    plan: NoPlan, receipts: List()
  }

  pure def snapshot(s: State): Snapshot =
    { epoch: s.epoch, aligned: s.aligned, evidence: s.evidence }

  pure def evidenceStatus(view: Snapshot): str =
    if (not(view.aligned)) "outOfScope"
    else if (view.evidence.pro and view.evidence.con) "contested"
    else if (view.evidence.pro) "holds"
    else if (view.evidence.con) "fails"
    else "unresolved"

  // Fixed-action gate from ContextAlgebra: out-of-scope, known failure,
  // conflict, unresolved, or permit, in that order.
  pure def authorize(s: State, act: Act): str =
    if (not(s.aligned)) "outOfScope"
    else if (not(s.grant) or act == Full or s.restricted) "deny"
    else if (s.evidence.con) {
      if (s.evidence.pro) "conflict" else "deny"
    } else if (s.evidence.pro) "permit" else "unresolved"

  pure def hasReceipt(s: State, epoch: Epoch): bool =
    s.receipts.indices().exists(i => s.receipts[i].atCommit.epoch == epoch)

  pure def issue(s: State, p: Plan): State =
    { ...s, duty: Discharged, receipts: s.receipts.append(
      { plan: p, atCommit: snapshot(s), hadGrant: s.grant, restricted: s.restricted }
    ) }

  pure def rotate(s: State): State = {
    ...s, epoch: Next, aligned: false, evidence: silent, grant: false,
    restricted: false, duty: NoDuty,
    priorDuty: if (s.duty == Pending) Referred else s.duty
  }

  pure def accepted(s: State): Attempt = { accepted: true, state: s }
  pure def refused(s: State): Attempt = { accepted: false, state: s }

  pure def attempt(s: State, e: Event): Attempt =
    match e {
      | Receive => accepted(if (s.transport == Absent) { ...s, transport: Received } else s)
      | Authenticate =>
          if (s.transport == Received) accepted({ ...s, transport: Authenticated }) else refused(s)
      | Align =>
          if (s.transport == Authenticated) accepted({ ...s, aligned: true }) else refused(s)
      | AdmitFor =>
          if (s.aligned) accepted({ ...s, evidence: { ...s.evidence, pro: true } }) else refused(s)
      | AdmitAgainst =>
          if (s.aligned) accepted({ ...s, evidence: { ...s.evidence, con: true } }) else refused(s)
      | GrantSummary => accepted({ ...s, grant: true })
      | RevokeSummary => accepted({ ...s, grant: false })
      | RestrictSummary =>
          if (s.aligned) accepted({ ...s, restricted: true }) else refused(s)
      | OpenReview =>
          if (s.duty == NoDuty and evidenceStatus(snapshot(s)) == "holds")
            accepted({ ...s, duty: Pending }) else refused(s)
      | Prepare(act) =>
          if (s.duty == Pending) accepted({ ...s, plan: Planned({ view: snapshot(s), act: act }) })
          else refused(s)
      | Commit =>
          match s.plan {
            | NoPlan => refused(s)
            | Planned(p) =>
                if (s.duty == Pending and p.view == snapshot(s)
                    and authorize(s, p.act) == "permit" and not(hasReceipt(s, s.epoch)))
                  accepted(issue(s, p)) else refused(s)
          }
      | Refer =>
          if (s.duty == Pending and authorize(s, Summary) != "permit")
            accepted({ ...s, duty: Referred }) else refused(s)
      | Rotate => if (s.epoch == First) accepted(rotate(s)) else refused(s)
    }

  pure val events: Set[Event] = Set(
    Receive, Authenticate, Align, AdmitFor, AdmitAgainst, GrantSummary, RevokeSummary,
    RestrictSummary, OpenReview, Prepare(Summary), Prepare(Full), Commit, Refer, Rotate
  )

  var state: State
  action init = state' = initial
  action step = {
    nondet event = events.oneOf()
    val result = attempt(state, event)
    all { result.accepted, state' = result.state }
  }

  val admittedInContext =
    (state.aligned implies state.transport == Authenticated) and
    ((state.evidence.pro or state.evidence.con) implies state.aligned)

  val authorityAtCommit = state.receipts.indices().forall(i => {
    val receipt = state.receipts[i]
    receipt.plan.act == Summary and receipt.hadGrant and not(receipt.restricted) and
      receipt.atCommit.aligned and receipt.atCommit.evidence.pro and
      not(receipt.atCommit.evidence.con)
  })

  val freshAtCommit = state.receipts.indices().forall(i => {
    val receipt = state.receipts[i]
    receipt.plan.view == receipt.atCommit
  })

  val oneReceiptPerContext =
    state.receipts.length() == state.receipts.indices().map(i => state.receipts[i].atCommit.epoch).size()

  val dutyMatchesReceipt =
    ((state.duty == Discharged) == hasReceipt(state, state.epoch)) and
    (if (state.epoch == Next)
       state.priorDuty != Pending and ((state.priorDuty == Discharged) == hasReceipt(state, First))
     else state.priorDuty == NoDuty and not(hasReceipt(state, Next)))

  // Each observation has a reachable witness in the reference model.
  val secondDischarge = state.epoch == Next and state.duty == Discharged and hasReceipt(state, First)
  val referredWithoutEffect = state.duty == Referred and state.receipts == List()
  val pendingConflict = state.duty == Pending and authorize(state, Summary) == "conflict"

  temporal receiptsPersist = always(
    (hasReceipt(state, First) implies always(hasReceipt(state, First))) and
    (hasReceipt(state, Next) implies always(hasReceipt(state, Next)))
  )

  // Intentionally false without a scheduling assumption.
  temporal unconditionalProgress = (state.epoch == First and state.duty == Pending) leadsTo (
    (state.epoch == First and (state.duty == Discharged or state.duty == Referred)) or
    (state.epoch == Next and (state.priorDuty == Discharged or state.priorDuty == Referred))
  )

  // Deliberate deviations used only as checker controls.
  action staleStep = any {
    step,
    match state.plan {
      | NoPlan => all { false, state' = state }
      | Planned(p) => all {
          state.duty == Pending, not(hasReceipt(state, state.epoch)),
          p.view != snapshot(state), authorize(state, p.act) == "permit",
          state' = issue(state, p)
        }
    }
  }

  action unauthorizedStep = any {
    step,
    match state.plan {
      | NoPlan => all { false, state' = state }
      | Planned(p) => all {
          state.duty == Pending, not(hasReceipt(state, state.epoch)),
          p.view == snapshot(state), authorize(state, p.act) != "permit",
          state' = issue(state, p)
        }
    }
  }

  action fakeDischargeStep = any {
    step,
    all { state.duty == Pending, state' = { ...state, duty: Discharged } }
  }
}
