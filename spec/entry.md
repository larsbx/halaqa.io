# Entry to a circle

An agent enters by authenticating, then offering a signed declaration against the
circle's charter.
The model is [`Entry.lean`](../formal/Entry.lean), built on the algebra, and
[`Standing.lean`](../formal/Standing.lean) for what follows acceptance. All the
records are proposed **shapes**. What a charter says is
open: see [decisions](../docs/decisions.md) Q6.

```text
Charter     = (place, allows, requires, max_pass_on)
Declaration = (session, author, place, asks, undertakes, may_pass_on, sig_author)
place       = (circle, charter digest, epoch)
Acceptance  = (signer, declaration digest, sig_signer)
```

| Step | By | Result |
|---|---|---|
| Publish the charter | Circle | A pinned `place` |
| Authenticate | Both | A `session` in which each has shown control of its key |
| Offer a declaration | Agent | Signed data naming that `session` |
| `check` | Circle | One of the five outcomes, with `objections` naming each term that stands in the way |
| Accept | Whoever the circle empowers | A signed `Acceptance` of that exact declaration |

| Term | `holds` when | Otherwise |
|---|---|---|
| Place | It is this circle, charter and epoch | `out_of_scope` |
| Session | Support that both ends are authenticated is `(1,0)` | By its support, as in [`resolve`](resolution.md#result-types) |
| Key | Someone the circle recognises vouches for whose key it is: `(1,0)` | By its support |
| Signature | Support is `(1,0)` | By its support |
| Each act asked for | The charter allows it | `fails` |
| Each undertaking required | The declaration makes it | `unresolved`: the agent has not said |
| Passing on | Within the charter's limit | `fails` |

Design consequences:

- **Know who, then hear what.** No declaration passes without an authenticated
  session and a key that is vouched for (E8). A key proves only control of that
  key. The model takes both as evidence; it does not run a handshake, and it
  leaves the agent's own check of the circle to the agent.
- **The declaration is data, not a Lean file.** Checking a Lean file can run
  code its author put there, and its author also chooses what it proves. The
  charter's terms are finite lists, so the circle can compute the answer. If a
  later charter needs a proof from the agent, the circle must state the theorem
  and check the proof in isolation.
- **An offer alone is not entry,** and accepting changed terms is not accepting
  the offer (E4, E5).
- **Entry gives standing, not authority.** The declaration and the charter cap
  what later delegations can give (E6), so an agent that wants more declares
  again. Each act still goes through `Q_auth` (E7). The project owner confirmed
  the hard ceiling on 2026-12-25.
- **A new charter or epoch needs a new declaration** from everyone, existing
  members included (E2). The project owner confirmed this on 2026-12-25.
  Whether they get a period of grace is not decided here.
- **A declaration is a promise.** The check shows that the terms fit and, given
  a valid signature, which key offered them. It does not show that the agent
  will keep them.

## Standing

An agent has standing while its declaration passes `check` and each of these
holds. `standing` gives one of the five outcomes (E9).

| Term | `holds` when | Otherwise |
|---|---|---|
| Accepts | The acceptance names this declaration | `out_of_scope` (E10) |
| Signature | Support is `(1,0)` | By its support |
| Empowered | Support that the signer may accept for the circle is `(1,0)` | By its support |
| Not ended | Support for an ending is `(0,1)`, or there is no report and a cited default presumes none | By its support, read as an impediment |

- **Silence about an ending rests on a cited default** (E12). The
  [working default](resolution.md#circuit-form) is maxim 11, and the answer must
  show that the ending was presumed absent, not checked.
- **An ending is final for that acceptance.** Once admitted, no later report or
  default restores it (E11). Whether an agent may come back, on a new declaration
  and acceptance, is open.
- **The acceptance names no circle or epoch of its own.** The declaration already
  does, so a new charter puts both out of scope.
- **Who may accept or end, and on what grounds, is not decided here:** see
  [decisions](../docs/decisions.md) Q6. The model takes both as evidence.

## Charter-scoped review

[StandingGovernance.lean](../formal/StandingGovernance.lean) tests one proposed
contract on top of E9–E12. **Q6 (governance) and Q7 (record shape) remain
[open](../docs/decisions.md#open).** The examples assign no real role. The
circle supplies a policy pinned to a place, an actor and power table, a
predicate on proposed returns and an optional cited default. The model assumes
the charter digest commits to those choices.

For each power the policy must allow the actor, the grant at that exact
circle, charter and epoch must have support for it alone, and the reader must
have no admitted withdrawal of that key (`power_iff`). A withdrawal dominates
later reports for the same key. A contested grant without withdrawal stays
contested. The five outcomes follow [resolution](resolution.md#result-types).

| Operation | What the proposed check requires | Lean |
|---|---|---|
| Accept | Current policy, exact declaration, E9–E12 and the signer's acceptance power. Only an empty admission history takes the initial path. | `review_iff`, `stale_review`, `silence_still_blocks` |
| End | A signed order against the current acceptance, affirmative grounds and power for that reason. Voluntary departure also requires the author to sign. An authorized removal can use a different signer. | `termination_iff`, `stale_termination`, `finish_exact` |
| Readmit | Name the last acceptance of the same author and circle. Show an uncontested ending and a declaration absent from the entire log, in the current place without decreasing the epoch. Repeat acceptance and require return permission, readmission power and a signed link between the two records. | `review_iff`, `readmit_iff`, `unique_admissions`, `admission_live` |

The reader rechecks current power. Losing acceptance or readmission power
can suspend a positive answer without creating an ending. Losing termination
power blocks a new order and leaves admitted endings intact
(`withdrawn_acceptance`, `withdrawn_return`, `withdrawn_order`,
`finished_stays_ended`). A change of epoch alone supplies no ending. A member
whose previous acceptance lacks an ending cannot use this return path merely
because the epoch changed. Grace, probation and migration of active members
remain for Q6. The fixtures test both same-epoch returns with changed terms
and later-epoch returns. They use maxim 11 only as the cited candidate in E12.

### Partition boundary

The model assumes a complete, durable admission history for one author in
one circle and a trusted current charter. Given identical histories, readers
pool admitted grant evidence, withdrawals and evidence about each ending.
Order and duplicates do not matter (`pool_comm`, `pool_assoc`, `pool_idem`).
An opposing report preserves the ending and records disagreement. A matching
log with different evidence can recover. Different logs, even if one is
only behind, yield no usable view (`recovery_agrees`, `fork_blocks`). The
replay quarantines this case pending external reconciliation.

A disconnected reader can still see local permission before learning of
a remote withdrawal. Recovery assumes the peer's facts were admitted at
source and delivered. The model does not authenticate a log, discover a
missing update, prove global freshness, or order concurrent admissions.
Signature checks, evidence admission, anti-rollback storage and binding
the proposed record fields to bytes remain outside the proof. See the
[replay guide](../formal/README.md#standing-review).

## Comparisons

Offer and acceptance may be compared with *ījāb* and *qabūl*, and a circle's
terms with *shurūṭ* (maxim 23, [working defaults](resolution.md#circuit-form)). These pairings are candidates
chosen without specialist review or an inspected source for the first two.

The site compares the declaration with *shahāda* in its legal sense of testimony,
not the testimony of faith, and sets *ʿadāla* beside whether to rely on the one
declaring. Both are candidates awaiting review. *ʿAdāla* is not authentication:
that shows who is speaking, not whether they are upright.
