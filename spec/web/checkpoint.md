# W6 · What can a reader still rely on after a partition?

**Offline proposal.** A reader can have a recent, continuous history while
another reader has already heard of a withdrawal. The Lean counterexample
`unseen_withdrawal` exhibits both states. The local result is always relative
to the evidence, clock and policy used for that observation.

[W5](sync.md) retains immutable reports and signatures. W6 adds a separate
journal of signed publication events. It never rewrites W5, recalls copies,
adjudicates content, counts independent sources or authorises an effect.
[Q14 and Q17](../../docs/decisions.md#open) remain open. This experiment
selects no public encoding, trust root or authority to revoke. Q1 and Q10
remain open too. There is no network receiver or production signer.

## An example with two readers

One publisher lists A, replaces it with B, and withdraws B. Both readers
hold W5 copies of A and B. They use a 30-second maximum age in the fixture.

| Reader observation | Result | What can proceed to review |
|---|---|---|
| Last known issuance is at 1200. Reader checks at 1229. Another reader already knows about the withdrawal. | Locally fresh at height 1 | A, under this reader's inputs |
| Same bytes arrive again at 1230 | Stale at the exclusive limit | Nothing |
| Withdrawal at height 3 arrives without height 2 | Gap. Retain the new bytes and ask for the missing predecessor. | Nothing |
| Replacement at height 2 arrives | Continuous through height 3. A points to B and B is withdrawn. | Nothing |
| A peer advertises height 1 as current | Rollback. Keep height 3. | Nothing |
| A pulse advances the history to height 4 | Fresh. Both earlier lifecycle changes still stand. | Nothing |
| An alternate height 2 arrives | Fork. Keep both histories and the last committed ledger for audit. | Nothing |

The [replay](TimeReplay.lean) also distinguishes a harmless retry from
an older head advertisement and tests a reversed reader clock.
A competing fork can leave readers with different prior ledgers. With the
same competing bodies both withhold all candidates. There is no winner
chosen by sequence, timestamp, arrival order or number of signatures.

## Inputs and identity

The reader provisions a scope, a trusted predecessor tag at height zero,
a positive age budget, a clock and a local set of grants. A grant names a
stream, raw Ed25519 public key, inclusive range of heights and permitted
actions. It represents independently resolved local recognition and
competence for the experiment. A peer never supplies those decisions.
A new key needs its own grant. Keep appropriate historical grants if they
remain supported. Known key denials persist locally. If a previously
accepted body loses all supported signatures, hold the view until a
supported copy of that same body is available. The experiment defines no
general process for reinstatement or disputed key ownership.

| W5 domain | Stream scope | Event target |
|---|---|---|
| Individual | Author, site, circle, charter and epoch | W3 author report ID |
| Release | Publisher and epoch | Manifest digest and W2 report ID |

A report can enter the candidate set only through W5's current local
`visible` projection in the exact stream. A replacement cannot confer its
predecessor's recognition. A missing replacement leaves the predecessor
retired. The [release pilot](publisher.md) keeps its SPKI fingerprints and
millisecond windows. The [individual pilot](report-auth.md) keeps raw keys
and second windows. W6 checks that the two local time readings refer to
the same Unix second. It never converts a pin, signature or validity window.

### Experimental signed bytes

[Fixture generation](checkpoint-fixtures.mjs) and [verification](checkpoint.py)
use separate implementations. The W3 compact sorted JSON, strict parsing,
integer bounds and 4096-byte ceiling apply here. The envelope contains
exactly `body`, `public` and `signature`. Keys and signatures use canonical
padded base64. The body contains exactly `stream`, `height`, `parent`,
`issued`, `expires` and `event`. Each signed checkpoint carries one event.
All times in this journal use integer Unix seconds. Time claims are inputs
to the policy, without independent evidence of issuance time.

Let C be the compact encoding, L a four-byte unsigned big-endian byte count
followed by its bytes, and H the W3 prefixed SHA-256 digest. Each domain
ends with one zero byte. The signature covers the raw key and body.

```text
stream = H("halaqa.web.checkpoint-stream/offline-1\0" || L(C(scope)))
tag    = H("halaqa.web.checkpoint-id/offline-1\0" || L(C(body)))
signed = "halaqa.web.checkpoint/offline-1\0" || L(rawKey) || L(C(body))
```

The reader retains exact envelopes. Two keys signing an identical body
produce one checkpoint tag. Distinct bodies under one tag stop projection.
Neither W3 signature transcript is accepted as a W6 transcript.

## Replay rules

1. Revalidate each packet and compare the exact stream. At most 128 signed
   envelopes per batch and per journal, with heights 1 through 128. Overflow
   refuses the batch. There is no eviction or compaction. A new epoch needs
   its own explicitly provisioned anchor. Cross-epoch handoff remains open.
2. Keep the union of the reader's previously accepted body tags and those
   supported now. Unrecognised signatures alone cannot introduce an accepted
   fork. An advertised but unsupported head stops that observation. The model
   requires the caller to identify a current-head claim explicitly.
3. Require one body per height, an unbroken parent link, nondecreasing issuance
   times and issuance before expiry. A future link waits. A later height never
   bridges a hole. A conflicting height, wrong parent, reversed issuance or
   invalid lifecycle transition holds the stream. No automatic recovery from
   equivocation is defined.
4. Apply the event table in order. Stale history can establish a past
   retirement. It cannot supply a fresh candidate. Keep all original bytes.
5. Reject a clock below the remembered maximum and a claimed current head
   below the committed height. The freshness test on the continuous tip is
   `issued ≤ now < min(expires, issued + maxAge)`. Receiving an old envelope
   again does not change its issuance time. An empty journal is missing.
6. Intersect the listed IDs with W5's currently visible reports only when
   fresh. Use `Observation.reassess` to flag past answers with dependencies
   outside this stream's candidate set. Supply dependencies for this stream
   only. The caller retains and re-examines the original answers.

| Event | Required state | New state |
|---|---|---|
| `pulse` | Continuous prefix | No change to reports |
| `publish(id)` | Unseen ID | Listed |
| `withdraw(id)` | Listed ID | Withdrawn, with no successor |
| `replace(id,next)` | Listed ID and unseen successor | Old ID permanently points to successor. Successor becomes listed. |

These are candidate rules. They disallow resurrection, self-replacement
and cycles. A retry uses the original event. A duplicate semantic operation
at another height is a distinct record and must satisfy the table. Retirement
of a successor never restores its predecessor.

### What survives a restart

SQLite stores exact packets and reader-local memory. The reader's floor
includes stream and anchor, highest clock, committed height and tag, observed
tags and denied keys. Ordinary replay uses the retained database. A trusted
external copy of this reader's floor can also be passed as `witness`.
The witness tag must be on the committed branch at the witnessed height,
even if competing tags are also present. Recovery follows parents from
the stored head through previously observed bodies to the anchor and
replays their events. It checks the stored clock against the last issuance.
Only then can newly recognised bodies advance the journal. An existing
journal with missing tables or a missing memory row fails to open.

Restoring an older database below the witness fails the check, including when only
a pending tag or denial has been lost. Reconcile missing evidence and
restore the trusted local context before using the result. Exchanging a
peer's floor would import its trust decisions.

Restoring the database and its only witness together can go undetected.
The external witness needs independent storage and integrity. The proposed
comparison is between snapshots from this reader. It assumes intact records
and does not protect against an attacker rewriting the database. W5 and W6
assessments are separate observations. A host must still bind current policy,
evidence and time in its own pre-commit check. No P5, P6 or P7 closure follows.

## Proof and test boundary

[WebTime.lean](../../formal/WebTime.lean) imports W5. It takes signature and
competence decisions, typed identifiers, stream labels, time and an anchored
prefix as inputs. The model treats a checkpoint tag as a checked body identity.

| Property | Lean declarations |
|---|---|
| A checked suffix advances exactly its length without leaving the stream. Split delivery gives the same replay. | `step_iff`, `continuity`, `continued`, `partition_replay` |
| Missing links and competing branches prevent readiness | `missing_successor`, `fork_after_partition`, `fork_survives_repair`, `partition_safety` |
| Neither replay nor a reversed clock renews old evidence | `rollback`, `fresh_bounds`, `replay_cannot_refresh` |
| A committed floor retains its history. Independent memory detects lost evidence or same-height substitution. | `floor_preserved`, `lost_history`, `substituted_head`, `no_downgrade`, `hold_preserves_history` |
| Withdrawal and replacement persist through valid extensions and successors need independent W5 recognition | `withdrawal_persists`, `replacement_persists`, `replacement_needs_own_copy` |

### W6.1–W6.5 · Executable reader

[WebTimeReader.lean](../../formal/WebTimeReader.lean) defines one executable
`observe` function. Its input is the complete local snapshot for one stream,
including previously observed bodies and bodies now supported. The caller
resolves signed copies into typed links, supplies recognition and competence
for each body, and supplies W5 visibility. A never-supported signature
alone does not enter this pool. Loss of support for a previously observed
body holds the view. A retained prior ledger is historical data only.

`ReadyStar` requires an ordering containing exactly the observed bodies that
can replay from the anchor under current policy. The retained tip must be
the anchor or occur in that history. The complete replay must satisfy time
and head constraints, list the target and have W5 support for it. This
specification never calls the reader, the sorter or the prefix scanner.
The reader checks the entire snapshot for inconsistent heights and tags,
deduplicates, sorts and replays only the contiguous prefix due by the
reader's current second. The stored maximum clock detects rollback. It
cannot bring forward a future event.

| Obligation | Model result |
|---|---|
| W6.1 · Eligibility | `sound` and `complete` give `offers_iff` in both directions. `refines_ready` recovers the W6 safety predicate. |
| W6.2 · Head binding | `bound_head` and `advertised_member` connect the exact replayed ledger to its tip. An advertisement is an optional tag. It supplies no timestamp. |
| W6.3 · Time | `scan_iff` characterises full replay. `no_future_commit` bounds the issuance time of every advance, including partial progress before gaps. |
| W6.4 · Forks | `fork_anywhere` holds the prior ledger even when a predecessor is missing. Clock or head rollback may take diagnostic priority. |
| W6.5 · Reconstruction | `reconstruction` proves equal readings for equal evidence membership at fixed context, including permutations and retries. `unique_replay` proves uniqueness of successful histories. |

On a fork, two readers with different earlier commitments may retain
different ledgers for audit. A fixed snapshot includes that prior commitment.
No theorem assumes that two different sequences of policy updates give
the same memory. The result also leaves the local freshness limitation
in `unseen_withdrawal` intact.

The [Python tests](test_checkpoint.py) exercise both W3 pilots, faulty
records, restoration, partitions and repair. The [comparison](compare_time.py)
checks 26 symbolic Lean observations against signed fixture replay, including
the head tag and height, both report states and both candidate bits. A
missing advertised body yields `unknownHead`. At 1219 the withdrawal issued
at 1220 leaves the committed height at 2. Competing height-2 bodies trigger
a fork even when height 1 is missing. The anchor alone supplies no signed
head. A structural fork still takes priority over lost support, and a
reversed clock retains an already committed withdrawal for audit.
These are finite comparisons.

### Checked transactions

The [Python adapter](check_time.py) runs a local [Lean checker](CheckTime.lean).
Pass a live checker to each journal whose writes need validation.

```python
from check_time import LeanChecker
from checkpoint import Journal

with LeanChecker() as checker:
    journal = Journal(path, scope, anchor, checker=checker)
    try:
        journal.receive(packets)
        result = journal.assess(policy, store, reader, witness=previous)
    finally:
        journal.close()
```

The standalone Python mode remains available without Lean. In checked
mode the same SQLite transaction supplies the pre-state and the proposed
rows read back after the writes. A mismatch or checker failure aborts that
transaction. Local denials commit separately before W5 assessment so a W5
failure cannot undo them. The external witness is checked against that
updated local floor. A refusal during branch recovery must also agree with
Lean. Validation of packet bytes and input types precedes this comparison.

The checker receives decoded bodies with each signing key, scoped grants,
the stored denials, current W5 visibility, time, optional advertisement
and the two floors. It recomputes support per copy and runs the W6 reader.
It compares status, every floor field, the listed reports, withdrawals,
replacement targets, candidates, pending tags and conflicts. It reopens
the proposed state with the old floor as witness. Lists representing sets
are compared by membership. The JSON between the two local processes is
private to this test and supplies no protocol wire decision.

| Claim | Lean proof |
|---|---|
| Walking parent tags succeeds exactly for a branch from the anchor. Recovery checks a legal historical replay and the witness. | [`walk_iff`, `restore_iff`, `witness_ancestor`](../../formal/WebTimeRecovery.lean) |
| A checked result matches every typed projection field. For each report its candidate bit holds exactly under `ReadyStar`. A recovery refusal matches failed restoration. | [`check_iff`, `checked_candidates`, `refused_iff`](../../formal/WebTimeRecovery.lean) |
| Restart recovers the committed branch followed by a legal suffix. All earlier retirements persist. | [`checked_restart`](../../formal/WebTimeRecovery.lean), [`checked_extension`, `checked_retirement`](../../formal/WebTimeTrace.lean) |
| Each delivery unions exact packets and preserves local memory. A full round of missing packets equalises inventories. A clean extension of inventory preserves the recovered prior. | [`delivery_iff`, `repair`, `replay_same_copies`](../../formal/WebTimeRecovery.lean), [`partition_round`, `restore_after_delivery`](../../formal/WebTimeTrace.lean) |

A round consists of two independent commits. If interrupted, either side
can retry. Equal inventories can still yield different outcomes under
different grants, W5 visibility, clocks or earlier commitments.
[Transaction tests](test_time_recovery.py) exercise a killed writer, a
restored backup, a lower witness on a different branch, missing evidence,
one-sided delivery, restart and retry. Negative controls alter SQL writes
and proposed results.

The proof applies to typed inputs and accepted transitions. Trust remains
in the Python decoder, signature checks, W5 projection, local encoding,
Lean runtime, SQLite and independent witness storage. The tests exercise
these boundaries without proving universal Python semantics, physical
durability, permission to transmit or network liveness. Q14 and Q17 stay
open.

Run from the repository root with the [W5 prerequisites](sync.md).

```sh
set -eo pipefail
export LEAN_PATH="$(mktemp -d)"
for m in ContextAlgebra Entry WebPublisher WebReportAuth WebSync WebTime WebTimeReader WebTimeRecovery WebTimeTrace; do
  lean -DwarningAsError=true -o "$LEAN_PATH/$m.olean" "formal/$m.lean"
done
python3 spec/web/test_checkpoint.py
python3 spec/web/test_time_recovery.py
lean -DwarningAsError=true --run spec/web/TimeReplay.lean | python3 spec/web/compare_time.py
```

This reader requires a fresh check as a test parameter. It applies no
presumption from silence. See the [working defaults](../resolution.md#circuit-form)
for the separate discussion of maxims 11 and 23. W4 corroboration, authorised
delivery, live clock evidence, witness distribution and governance for
fork recovery remain [open](../../docs/obligations.md).
