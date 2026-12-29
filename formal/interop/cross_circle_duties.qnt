module cross_circle_duties {
  import cross_circle.* from "./cross_circle"

  type Cell = { phase: str, bearer: str, basis: str, work: str, actor: str }
  type Ledger = { context: State, communal: List[Cell], personal: List[Cell] }
  type ApprovalEvent = {
    epoch: Epoch, slot: int, bearer: str, basis: str, work: str,
    approved: bool, indispensable: bool
  }
  type CommunityEvent = { epoch: Epoch, actor: str, sufficient: bool }
  type PersonalEvent = { epoch: Epoch, slot: int, actor: str, work: str }
  type OrderKey = { epoch: Epoch, slot: int }
  type LedgerEvent = ContextInput(Event) | OpenCommunal(Epoch)
    | OpenPersonal(ApprovalEvent) | RecordCommunal(CommunityEvent)
    | RecordPersonal(PersonalEvent) | ReferCommunal(Epoch) | ReferPersonal(OrderKey)
  type LedgerAttempt = { accepted: bool, ledger: Ledger }

  pure val emptyCell: Cell = { phase: "Absent", bearer: "", basis: "", work: "", actor: "" }
  pure val ledgerInitial: Ledger = {
    context: initial, communal: List(emptyCell, emptyCell),
    personal: List(emptyCell, emptyCell, emptyCell, emptyCell)
  }

  pure def epochIndex(epoch: Epoch): int = if (epoch == First) 0 else 1
  pure def personalIndex(epoch: Epoch, slot: int): int = 2 * epochIndex(epoch) + slot

  pure def referCell(cell: Cell): Cell =
    if (cell.phase == "Pending") { ...cell, phase: "Referred" } else cell

  pure def rotateLedger(ledger: Ledger, rotatedContext: State): Ledger = {
    val index = epochIndex(ledger.context.epoch)
    val first = 2 * index
    val second = first + 1
    {
      context: rotatedContext,
      communal: ledger.communal.replaceAt(index, referCell(ledger.communal[index])),
      personal: ledger.personal.replaceAt(first, referCell(ledger.personal[first]))
        .replaceAt(second, referCell(ledger.personal[second]))
    }
  }

  pure def acceptLedger(ledger: Ledger): LedgerAttempt = { accepted: true, ledger: ledger }
  pure def refuseLedger(ledger: Ledger): LedgerAttempt = { accepted: false, ledger: ledger }

  pure def contextInput(ledger: Ledger, event: Event): LedgerAttempt = {
    val result = attempt(ledger.context, event)
    if (not(result.accepted)) refuseLedger(ledger)
    else if (event == Rotate) acceptLedger(rotateLedger(ledger, result.state))
    else if (Set(Receive, Authenticate, Align, AdmitFor, AdmitAgainst,
                 GrantSummary, RevokeSummary, RestrictSummary).contains(event))
      acceptLedger({ ...ledger, context: result.state })
    else refuseLedger(ledger)
  }

  pure def ledgerAttempt(ledger: Ledger, event: LedgerEvent): LedgerAttempt = {
    val current = ledger.context.epoch
    val permitted = authorize(ledger.context, Summary) == "permit"
    match event {
      | ContextInput(e) => contextInput(ledger, e)
      | OpenCommunal(epoch) => {
        val index = epochIndex(epoch)
        if (epoch == current and evidenceStatus(snapshot(ledger.context)) == "holds"
          and ledger.communal[index].phase == "Absent")
          acceptLedger({ ...ledger, communal: ledger.communal.replaceAt(index, { ...emptyCell, phase: "Pending" }) })
        else refuseLedger(ledger)
      }
      | OpenPersonal(a) => {
        val index = personalIndex(a.epoch, a.slot)
        val admitted = a.approved and (a.basis == "Executive" or (a.indispensable and a.work == "Perform"))
        val cell = { ...emptyCell, phase: "Pending", bearer: a.bearer, basis: a.basis, work: a.work }
        if (a.epoch == current and ledger.communal[epochIndex(a.epoch)].phase == "Pending" and
          permitted and ledger.personal[index].phase == "Absent" and admitted)
          acceptLedger({ ...ledger, personal: ledger.personal.replaceAt(index, cell) })
        else refuseLedger(ledger)
      }
      | RecordCommunal(receipt) => {
        val index = epochIndex(receipt.epoch)
        val cell = ledger.communal[index]
        if (receipt.epoch == current and permitted and cell.phase == "Pending" and receipt.sufficient)
          acceptLedger({ ...ledger, communal: ledger.communal.replaceAt(index,
            { ...cell, phase: "Completed", actor: receipt.actor }) })
        else refuseLedger(ledger)
      }
      | RecordPersonal(receipt) => {
        val index = personalIndex(receipt.epoch, receipt.slot)
        val cell = ledger.personal[index]
        val matches = receipt.actor == cell.bearer and receipt.work == cell.work
        val sufficient = cell.work == "Perform" or ledger.communal[epochIndex(receipt.epoch)].phase == "Completed"
        if (receipt.epoch == current and permitted and cell.phase == "Pending" and matches and sufficient)
          acceptLedger({ ...ledger, personal: ledger.personal.replaceAt(index,
            { ...cell, phase: "Completed", actor: receipt.actor }) })
        else refuseLedger(ledger)
      }
      | ReferCommunal(epoch) => {
        val index = epochIndex(epoch)
        val cell = ledger.communal[index]
        if (epoch == current and cell.phase == "Pending")
          acceptLedger({ ...ledger, communal: ledger.communal.replaceAt(index, referCell(cell)) })
        else refuseLedger(ledger)
      }
      | ReferPersonal(key) => {
        val index = personalIndex(key.epoch, key.slot)
        val cell = ledger.personal[index]
        if (key.epoch == current and cell.phase == "Pending")
          acceptLedger({ ...ledger, personal: ledger.personal.replaceAt(index, referCell(cell)) })
        else refuseLedger(ledger)
      }
    }
  }

  var duties: Ledger
  action initLedger = duties' = ledgerInitial

  action advanceLedger(e: LedgerEvent): bool = {
    val result = ledgerAttempt(duties, e)
    all { result.accepted, duties' = result.ledger }
  }

  // Check a finite slice with two epochs and two independent orders in First.
  pure val eventsForCheck: Set[LedgerEvent] = Set(
    ContextInput(Receive), ContextInput(Authenticate), ContextInput(Align),
    ContextInput(AdmitFor), ContextInput(AdmitAgainst), ContextInput(GrantSummary),
    ContextInput(RevokeSummary), ContextInput(Rotate),
    OpenCommunal(First), OpenCommunal(Next),
    OpenPersonal({ epoch: First, slot: 0, bearer: "A", basis: "Executive", work: "Perform",
      approved: true, indispensable: false }),
    OpenPersonal({ epoch: First, slot: 1, bearer: "A", basis: "Factual", work: "Perform",
      approved: true, indispensable: true }),
    RecordCommunal({ epoch: First, actor: "B", sufficient: true }),
    RecordCommunal({ epoch: Next, actor: "B", sufficient: true }),
    RecordPersonal({ epoch: First, slot: 0, actor: "A", work: "Perform" }),
    RecordPersonal({ epoch: First, slot: 0, actor: "B", work: "Perform" }),
    RecordPersonal({ epoch: First, slot: 1, actor: "A", work: "Perform" }),
    ReferPersonal({ epoch: First, slot: 0 }), ReferPersonal({ epoch: First, slot: 1 })
  )

  action ledgerStep = {
    nondet e = eventsForCheck.oneOf()
    advanceLedger(e)
  }

  action serviceFirst = any {
    advanceLedger(RecordPersonal({ epoch: First, slot: 0, actor: "A", work: "Perform" })),
    advanceLedger(ReferPersonal({ epoch: First, slot: 0 }))
  }

  val personalReceiptsBound = duties.personal.indices().forall(i =>
    duties.personal[i].phase != "Completed" or duties.personal[i].actor == duties.personal[i].bearer
  )

  val firstOrderPending = duties.personal[0].phase == "Pending"
  val firstOrderDisposed = Set("Completed", "Referred").contains(duties.personal[0].phase)
  val otherActorLeftOrderOpen = duties.communal[0].phase == "Completed" and
    duties.communal[0].actor == "B" and firstOrderPending

  temporal receiptHistory = always(
    (duties.communal[0].phase == "Completed" implies always(duties.communal[0].phase == "Completed")) and
    (duties.communal[1].phase == "Completed" implies always(duties.communal[1].phase == "Completed")) and
    (duties.personal[0].phase == "Completed" implies always(duties.personal[0].phase == "Completed")) and
    (duties.personal[1].phase == "Completed" implies always(duties.personal[1].phase == "Completed"))
  )

  temporal fairReview = serviceFirst.weakFair(Set(duties))
  temporal ledgerTemporal =
    receiptHistory and (fairReview implies (firstOrderPending leadsTo firstOrderDisposed))
}
