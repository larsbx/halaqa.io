module cross_circle_progress {
  import cross_circle.* from "./cross_circle"

  pure def reviewService(s: State): Attempt =
    if (authorize(s, Summary) == "permit") {
      val prepared = attempt(s, Prepare(Summary))
      if (prepared.accepted) attempt(prepared.state, Commit) else refused(s)
    } else attempt(s, Refer)

  action serviceTurn = {
    val result = reviewService(state)
    all { result.accepted, state' = result.state }
  }

  action scheduledStep = any { step, serviceTurn }

  pure def dutyAt(s: State, epoch: Epoch): Duty =
    if (s.epoch == epoch) s.duty
    else if (epoch == First) s.priorDuty
    else NoDuty

  pure def disposed(duty: Duty): bool = duty == Discharged or duty == Referred

  val pendingAtFirst = dutyAt(state, First) == Pending
  val pendingAtNext = dutyAt(state, Next) == Pending
  val disposedAtFirst = disposed(dutyAt(state, First))
  val disposedAtNext = disposed(dutyAt(state, Next))

  val serviceEnabledWhenPending = state.duty == Pending implies reviewService(state).accepted

  // Weak fairness requires a turn only when it remains continuously enabled.
  temporal fairService = serviceTurn.weakFair(Set(state))
  temporal eventualDisposition =
    (pendingAtFirst leadsTo disposedAtFirst) and (pendingAtNext leadsTo disposedAtNext)
  temporal progressUnderFairService = fairService implies eventualDisposition
}
