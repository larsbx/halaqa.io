# W5 · Recovering signed copies after a partition

**Offline proposal.** Two readers can hold the same report and still need
to exchange signatures. Alice holds a copy under the old key. Bob holds the
same body under its successor. After Alice learns only the successor is
recognised, reporting equal body inventories would strand her. Both readers
therefore compare exact copies. They reassess the recovered bytes locally.

This is an experiment under [Q10, Q14 and Q17](../../docs/decisions.md#open).
It selects no transport, wire standard, key issuer, recovery authority or
public endpoint. A caller must establish permission to disclose the complete
data and inventory metadata in each direction before running the example.

## What the two inventories mean

The [reference model](sync.py) stores verified packets. It derives one set of
immutable reports and one set of signed copies. It keeps the original W2
claim and report IDs as cross-references. Matching both does not identify
the signed object. The tags below have only local meaning.

| | [Individual draft](report-auth.md) | [Release pilot](publisher.md) |
|---|---|---|
| Verification | Whole canonical envelope through `check_copy` | Original manifest and complete detached bundle through `verifyReports` |
| Signature domain | `halaqa.web.report-signature/draft-1` followed by NUL | `halaqa.web/report-signature/0.1` in the signed JSON array |
| Reader binding | Raw key bytes with SHA-256 over raw bytes, complete author scope and local voucher | SHA-256 over DER SPKI, publisher, epoch and local pin |
| Clock | Unix seconds | Unix milliseconds |
| Report index | `AuthorId(report_id)` with exact canonical body | `ReleaseId(publisher,epoch,manifestDigest,W2.id)` with original manifest |
| Copy index | `EnvelopeId(copy_id)` with exact envelope | `BundleEntry(pair,position)` with both original files |
| Unit of exchange | One envelope | Whole verified pair, even when only one entry is wanted |

The local pair label hashes ASCII `w5-offline-pair`, a zero byte, then
the manifest and detached file each preceded by its four-byte big-endian
length. Positions start at zero. This label indexes storage only. It never
enters either signed message. A new manifest or epoch gives a distinct release
context. A different key can sign the same manifest in the same epoch. No
individual slot, author, clock or report ID is fabricated for release rows.
The [Node bridge](sync-release.mjs) uses the existing #46 verification code.
The clock wrappers reject a unit swap at the API boundary. A caller can still
mislabel an integer. There is no time inference or automatic pin conversion.

## One offline round

1. Open one private SQLite file per reader. Supply a fixed, independently
   authorised common predicate on whole packets to `reconcile`. Only literal
   true permits inclusion. Filtering precedes comparison. A different policy
   for each direction requires a separate disclosure analysis.
2. On each side reverify the bytes and derive both indexes. Compare the
   permitted copy sets, including exact bytes in overlapping identifier
   buckets. This deliberately assumes an offline comparison with access to
   those witnesses. It makes no claim of bandwidth savings or metadata privacy.
3. Take both differences from those snapshots. Transfer each missing packet
   once per direction. Refuse unknown packet types, malformed signatures,
   incomplete bundles and over-budget batches. Recompute all identifiers.
   Commit each incoming batch atomically. A break between commits leaves a
   recoverable one-sided update. Take fresh snapshots on retry.
4. Reassess locally at use. Neither inventories nor deliveries contain reader
   policies, ownership results, quarantine decisions, review or admission.
   A stored copy can be valid yet unrecognised. A missing verifier stops the
   read. No fallback to the other domain or to unsigned data exists.

The demonstration bounds a store and a batch to 64 packets and 1 MiB of
packet bytes each. An individual envelope is at most 4096 bytes. One release
pair is at most 256 KiB with at most 64 reports. Repeated packets within a
batch consume its input budget. Overflow refuses the batch without eviction.
These are test limits. Progress assumes a union that fits, available verifiers,
retention and eventual successful service of both differences. Local policy
history, SQLite overhead, CPU and long-term resource management need separate
limits. There is no live networking or hostile storage model.

## Recognition and conflict history

A successful assessment updates local memory. Previously observed positive
attribution may sustain a conflict hold, never grant current recognition.
The local resolver supplies at most one resolved raw pin per exact binding.
Conflicting support stays contested under #47. The release reader checks
the #46 policy separately, even before any release arrives. A validated
revocation is retained per domain, key and scope across restarts. Replaying
an older positive pin for that binding cannot clear this denial. Reinstatement
and policy rollback protection are open. A peer can still lack news of the
withdrawal. Each reader must obtain its own updated evidence.

| Observation | Retained evidence and effect |
|---|---|
| Equal packet | One exact packet. Reassess with the current reader. |
| New signature on the same report | Keep both copies. One currently recognised copy can suffice for that report. |
| Equal typed copy ID with unequal packet bytes | Keep both witnesses and block both affected report IDs. |
| Equal typed report ID with different immutable contents | Keep all bodies and block that ID across signatures. |
| Different individual report IDs in the same author, site, circle, charter, epoch and slot | Keep both. Once each report has been recognised here, hold both even if one key later expires or is revoked. |

The last condition is a conservative **candidate** local rule. It prevents
an unknown key alone from freezing a recognised slot. It can also prolong a
hold after an attribution mistake. There is no automatic winner or release.
Raw evidence is retained even for an as yet unrecognised fork. The reader
reconstructs holds from immutable packets and local observation markers.
The store assumes an intact local database. It has no signed history of
policy decisions, trusted time, recovery from deletion, or rollback detector.
`visible` means currently attributed and outside these holds. It grants no
permission, truth, finding, admissibility, legal effect or relay authority.

## Claims and checks

[WebSync.lean](../../formal/WebSync.lean) models typed rows after parsing and
verification. Delta repair assumes decidable membership of the destination
inventory. The model uses both W3 recognition predicates. Hashing, faithful
projection, cryptography and the effective local policy are inputs.

| Claim in the model | Theorems |
|---|---|
| Union and exact deltas tolerate repeats and reordered delivery | `join_comm`, `join_assoc`, `retry`, `index_union`, `repair`, `both_repaired`, `reordered_delivery` |
| A fixed permitted slice repairs without adding withheld rows | `slice_repair`, `withheld`. The implementation must apply the same permission to every entry of a pair. |
| Equal report sets can miss a rotated copy. Receiving a recognised copy restores present attribution | `rotation_gap`, `rotation_recovers` |
| Revocation or mismatched release epoch blocks the affected recognition | `raw_revoked`, `spki_revoked`, `release_epoch` |
| Same evidence and same reader inputs including history give the same projection. Different readers may disagree | `reassess`, `visible_converges`, `local_only`, `readers_can_differ` |
| Both conflicting IDs remain held as evidence and local memory grow | `both_blocked`, `preserve`, `no_revival` |
| For a finite fixed target, eventual receipt and retention of every member give a common catch-up time. Equality also needs no out-of-target rows | `catch_up`, `quiescent_convergence` |

[Controls](test_sync.py) cover real fixture signatures, induced aliases at
the typed index boundary, repeated and interrupted exchanges, clock edges,
rotation, partitions, restarts and independent readers. The [Lean replay](SyncReplay.lean)
and [comparison](compare_sync.py) check seven individual-report states by
counts of reports, copies, visible reports and blocked IDs. The replay
uses symbolic labels, assumes successful verification and has no digest
collisions. Agreement on counts is a finite regression check. The release
codec, SQLite implementation and full reader correspondence remain unproved.

From the repository root, with Lean 4.34.1 and the W3 prerequisites, run

```sh
set -eo pipefail
export LEAN_PATH="$(mktemp -d)"
for m in ContextAlgebra Entry WebPublisher WebReportAuth WebSync; do
  lean -DwarningAsError=true -o "$LEAN_PATH/$m.olean" "formal/$m.lean"
done
python3 spec/web/test_sync.py
lean -DwarningAsError=true --run spec/web/SyncReplay.lean | python3 spec/web/compare_sync.py
```

[Obligations](../../docs/obligations.md) remain open for running software.
W4 must examine shared origins and independent corroboration. Counting
signatures or distinct report IDs cannot do that. The [W6 experiment](checkpoint.md) models checkpoint
continuity, freshness, withdrawal and replacement separately. A repaired inventory
cannot prove completeness or detect an unseen revocation. Q14 still covers
wire, extension and identity choices. Q17 still covers voucher competence,
rotation, revocation and recovery. Q10 and Q19 remain open.
