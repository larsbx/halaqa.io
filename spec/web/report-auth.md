# Who signed this report?

**W3 offline experiment, draft 1.** The [Web Profile 0.1](profile.md) remains unsigned.
The example key and publisher are fictional. No new public resource, signing
service, issuer, trust root or ingress is proposed for activation. This is a
candidate for review under [Q14 and Q17](../../docs/decisions.md#open).

A reader can reproduce the example with `python3 spec/web/w3/test_publisher.py`.
The example signs “Two plus two equals five” and cites a nonexistent proof.
The signature checks. One test reader recognises the key. Another reader has
no voucher and records unresolved ownership. Neither receives a finding,
proof, admission, grade, ruling or permission from this operation.

## Relationship to release signatures

The [release pilot in PR #46](https://github.com/larsbx/halaqa.io/pull/46)
binds reports to the digest of a complete manifest. This experiment lets a
reader authenticate one immutable report across deliveries. The common
reference is the pair of W2 identifiers. A release signature cannot be
reinterpreted as a report signature, or vice versa. Each verifier must
check its own transcript and reader policy. In particular the release pilot
hashes SPKI bytes and uses milliseconds, while this draft hashes raw keys
and uses seconds. Never copy key pins or time values between the two.
Neither experiment adopts a production format.

## Decisions for review

| Question and owner | Candidate to test | Choice still needed |
|---|---|---|
| Q14 · subsystem owner | A durable signed body, separate signature copies, optional short-lived addressed wrappers. Keep both W2 identifiers. | Approve or replace the framing, domain, limits, slot convention, identifier migration and extension policy. This covers only the report subset. Result, qualifier semantics and encoding, certificate and receipt formats remain open. |
| Q17 · governance | Reader-local evidence about a specific publisher key for a site, circle, charter, epoch and web-report purpose. A missing voucher leaves ownership unresolved. | Who may vouch, on what evidence, with what threshold, exclusions and expiry? Who can rotate, revoke or recover keys, and what makes the view current? |

Freezing the author to the transport sender would make a relay speak for the
author. Binding a recipient and five-minute expiry into the report would
force new report identities during normal retransmission. Keeping the
signature outside the report ID permits multiple signing keys for one
immutable report. It requires a separate inventory of copies so peers can
recover a missing signature after rotation.

For Q17, an independently provisioned exact pin has a small audit surface but
requires distribution to each reader. A charter-scoped register of vouchers
could support several issuers and recovery, but needs an agreed authority,
conflict and rollback policy. The fixture models only their resolved input.
Neither first sight, TLS, a matching domain, a self-issued key list, a relay
signature nor a signature by a predecessor selects a recognised issuer here.

## Four identities and a delivery

| Name | Exact dependency | Example of a change |
|---|---|---|
| `content.claimId` | W2 scoped claim | Changing the statement or its scope changes this ID. |
| `content.id` | W2 claim, HTML version and evidence | An unrelated edit to that HTML file changes this ID while the claim survives. |
| `report_id` | Domain and canonical body below | A different author, site, context, publication slot, claimed time or initial qualifier creates a different report. |
| `copy_id` | Hash of the entire canonical W3 envelope | A new signing key can issue a new copy of the same report. |
| Delivery | Exact federation frames, addressed to one recipient | Different relays, recipients, clocks and delivery signatures leave the inner bytes alone. |

The immutable author is the named publisher in this experiment. A site is
a scoped claim about publication, never a key directory. A slot is an opaque
author-assigned token for one issuance within full scope. Retry with the same
slot and body. Use a new slot for a different issuance. No ordering, precedence,
withdrawal, replacement or independence follows from those tokens.

## Q14 candidate bytes

`H(x)` is `sha256:` followed by 64 lowercase hexadecimal digits over bytes
`x`. `L(x)` is the length in bytes as unsigned 32-bit big endian followed by
`x`. `||` concatenates. ASCII literals shown with `\0` end in one zero byte.
IDs used as bytes include their ASCII prefix. `C` is the following restricted
[RFC 8785](https://www.rfc-editor.org/rfc/rfc8785) encoding.

- One UTF-8 JSON object of 1–4096 bytes, nesting depth at most eight counting
  the root. Reject BOMs, duplicate decoded keys at any depth, unknown or
  missing fields, malformed UTF-8, unpaired surrogates and any wire differing
  from re-encoding. No whitespace outside strings, trailing LF or padding.
- All field names are fixed ASCII. Sort object keys recursively in ascending
  ASCII order. Preserve array order. No Unicode normalisation. Escape quote
  and backslash, encode the five short control escapes as `\b \t \n \f \r`,
  other U+0000–001F as lowercase `\u00xx`, all other characters literally.
  No floats, negative numbers, negative zero, exponents, booleans or null in
  the envelope. Integers are shortest decimal in 0 through 9007199254740991.
- `token` follows [draft-0](../federation/draft-0.md), ASCII
  `[A-Za-z0-9][A-Za-z0-9._:-]{0,127}`. All base64 is standard alphabet with
  canonical padding and zero pad bits. Decode and require exact round trip.
  Timestamps are integer Unix seconds. Type checks precede comparisons.

The six envelope fields are closed. `schema` is exactly
`halaqa-web-signed-report/draft-1`, `body` is the object below,
`public_key` encodes 32 raw Ed25519 bytes, `key_id` is `H(raw public key)`,
`report_id` is derived below, and `signature` encodes 64 bytes. The schema
fixes the domain and algorithm. There is no algorithm negotiation or legacy
fallback. `copy_id` is computed locally and never embedded.

| Body field | Required representation |
|---|---|
| `author`, `slot`, `halaqa_id` | One token each. |
| `site` | Exact lowercase HTTPS root, up to 255 ASCII bytes, final slash required. Two or more dot-separated labels of 1–63 bytes, starting with a letter, ending with letter or digit, letters, digits and internal hyphens only. No port, userinfo, query or fragment. |
| `charter_hash`, `epoch` | A digest in H format and an integer. Together with `halaqa_id` they name the claimed place. |
| `written_at` | Claimed author time. The signature gives no independent time witness. |
| `content` | A complete W2 report including both original IDs. |
| `qualifiers0` | Ordered list of 0–4 exact opaque initial qualifier byte strings, each 1–256 bytes encoded in base64. Required even when empty. No interpretation or relay rights. |

**W2 bridge.** Reject extra keys throughout. Reconstruct compact UTF-8 JSON
using the string encoding above in the following **insertion order**, only
for W2 computations. Sorting those objects for W2 hashing would break #43.

1. Use `scope,statement` or `scope,topic,question,statement`. Each is a string
   with at least one character outside space, tab, LF and CR. Recompute
   `claimId = H(compact(claim))`.
2. Source order is `url,sha256,language`. Require the literal site followed by
   `(?:[a-z0-9-]+\.html)?#claim-[a-z0-9-]+`, a bare 64-digit lowercase hex
   digest and `en`. Each of 1–8 ordered evidence objects uses
   `kind,declaration,url,sha256`. Require `lean-model-source`, a token, a
   commit-pinned module citation and a bare digest. The full citation grammar is
   `https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/blob/[0-9a-f]{40}/formal/[A-Za-z0-9_]+\.lean#L[1-9][0-9]*`.
   Treat links as inert text. No fetch or source evaluation occurs.
3. Recompute `id = H(compact({claimId,claim,source,evidence}))` in that order.
   Compare both IDs. The complete `content` object has exactly these four
   fields and `id`. W3 now sorts keys for its own bytes. Reviewers check
   source bytes, scope and proof correspondence separately.

```text
B          = C(body)
report_id  = H("halaqa.web.report-id/draft-1\0" || L(B))
transcript = "halaqa.web.report-signature/draft-1\0"
             || L(key_id) || L(report_id) || L(B)
signature  = Ed25519.Sign(test_key, transcript)
copy_id    = H(C(envelope))
```

Use pure [Ed25519](https://www.rfc-editor.org/rfc/rfc8032) over the entire
transcript. The [reference reader](w3/publisher.py) reuses the existing
[draft-2](../federation/signed-draft-2.md) base64, point and scalar checks
and OpenSSL verification. It refuses mismatched IDs, encodings and signatures.
Unavailable verification stops evaluation. No fallback to an unsigned copy.
The [known-answer vector](w3/vector.json) includes exact wire and transcript
bytes. The [Node generator](w3/fixtures.mjs) uses public deterministic fixture
inputs. Never provision these as credentials. In any future signing flow,
the key holder would review the body and sign with a separate tool. No real
private key belongs in this tree, the model context or a generated site.

## Q17 recognition

The reader verifies the signature with the **claimed** public key. Except
for a refusal, the cryptographic result is always
`SIGNATURE_VALID_AUTHORITY_UNVERIFIED`. A separate local observation answers
whose key it is. The [entry model](../entry.md) similarly separates key
support and signature support. W3 authenticates no session and creates no entry.

The test resolver supplies one pin or none for the exact W3 purpose and
`(author,site,halaqa_id,charter_hash,epoch,key_id)`. A pin repeats the five
scope fields and raw public key in canonical base64, with strict booleans
`pro,con,revoked` and integer-second windows `valid_from < valid_until` and
`checked_at < review_by`. These are external inputs. No field in the report
can supply them. The harness takes a separate local `now`. Malformed policy
or clock stops the check. Apply the first matching row.

| Condition after successful verification | Local ownership observation |
|---|---|
| Missing pin | `unresolved` |
| Different publisher, site, circle, charter or epoch | `outOfScope` |
| Different public key | `unresolved` |
| Known revocation for this exact binding | `fails`, even with stale positive support |
| Either `valid_from ≤ written_at ≤ now < valid_until` or `checked_at ≤ now < review_by` fails | `unresolved` |
| Current `pro,con` of 10, 00, 01 or 11 | `holds`, `unresolved`, `fails` or `contested`, respectively |

Only `holds` on a valid copy supports current attribution under this local
test view. All five observations concern the key binding alone. Keep W2
unsigned input separately labelled. Set aside invalid signed copies.
A missing voucher cannot refute content. No report selects the reader's
standards. Authentication leaves [route examination, findings, grade,
verification and use](../report.md#verification) to their own stages. A
citation is neither an isnād nor evidence of a successful Lean run.

**Lifecycle boundary.** The resolver must preserve dissent and known
revocations across reloads, reject rollback and distinguish purpose, scope,
key bytes and epoch. It must not pick the first of conflicting vouchers.
A production decision needs a locally trusted issuer set, versioned voucher
evidence, revocation source, independent recovery path and freshness policy.
Replacing the test pin simulates new policy only. Even a dual signature cannot
authorise its own succession. A backdated `written_at` cannot override known
revocation or prove signing before compromise. Retain historical observations
with their policy snapshot and evaluation time separately from current
recognition. Re-evaluate on use. A partition can hide a revocation even within
the local time window. No checkpoint, historical validity or completeness
claim follows, and no default is applied here.

## Preparing W5

The optional offline adapter places the **whole W3 wire** in the unchanged
draft-0 payload, sets `kind=proposal` and `parents=[]`, and uses draft-2
for addressed delivery. The payload hash is `copy_id`. Keep delivery retries
stable per sender and recipient by deriving
`message_id = H("halaqa.web.delivery-id/draft-1\0" || L(sender) || L(recipient) || L(copy_id))`
over ASCII fields. Each delivery uses the transport's own sender,
recipient, test pin, time window, scope and original frame bytes. The relay
can differ from the publisher. Verify the outer frame, then the inner copy,
and require equal circle, charter and epoch and the derived message ID. Never
use the transport pin to recognise the author. A new recipient needs a new
wrapper. Expiring a wrapper does not delete a report. Refuse public activity
as this adapter's carrier. These synthetic deliveries exercise no real relay.
Q10 remains open. Disclosure, retention and relay require independent checks.

For permitted offline inventories, retain exact immutable copies, including
distinct signatures, and compare byte sets after a partition. A future host
can exchange permitted copy IDs, request missing bytes, verify them locally
and rederive its indexes. A report-ID-only inventory misses rotated signatures.
Never import another reader's trust decision. The experiment unions bytes,
rechecks local recognition and groups recognised bodies by report ID and
by full scope plus slot. Equal bytes are idempotent. Distinct bytes for one
copy digest, distinct bodies for one report digest, or multiple reports for
one slot quarantine the affected recognised IDs. Preserve conflicting records
for review. No last-writer rule. Repeated signatures confer no additional
support. Even distinct reports can share an origin. That is W4 work.

A receiving host should keep conflicting observations and revocation history
durably, with explicit policy for releasing quarantine. The toy projection
is recalculated from currently recognised copies, so it is not that durable
ledger. Later annotations, withdrawals and replacements need independent
records, signatures, scope and competence checks. Preserve originals. W5
still needs an authorised transport, persistent conflict handling, resource
limits across batches and a recovery protocol under explicit availability
assumptions. W6 owns checkpoint continuity, withdrawal and freshness.
No durable exactly-once execution or network progress is inferred.

## Evidence and open obligations

[WebReportAuth.lean](../../formal/WebReportAuth.lean) reuses `Entry.Place`,
`Entry.shown_iff`, `Support`, `Wires.status` and `answer`. The
[obligation register](../../docs/obligations.md) remains open for running software.

| Interface | What the model establishes | What remains external |
|---|---|---|
| `authentic_iff`, `valid_key_alone_insufficient`, `revocation_blocks`, `stale_blocks` | Exact recognition conditions and refusal to infer ownership from a signature | Q17 resolver, session authentication under E8, trustworthy clocks and revocation state |
| `origin_binding`, `resign_same_report` | M1 at the key level given signature soundness and faithful transcript encoding. Attribution still needs Q17. A fixed body has one report ID. | Codec correspondence, cryptography, key custody and hash collision assumptions |
| `review_unchanged`, `review_cannot_authenticate`, `answer_unchanged`, `signed_false_possible` | V2 in the typed observation transition, including a countermodel to inferring truth, admission and authority | Independent review, V1 and V5, host enforcement and D3 scope |
| `merge_idem`, `merge_comm`, `merge_assoc`, `partition_repair` | Set-union laws and equality after both inventories are exchanged, including retries | W4 independence, complete M3 and M5, permitted delivery, durable W5 and F2 progress |

From the repository root with Node 22.13+, Python 3.10+, OpenSSL with
Ed25519 support, and Lean 4.34.1, run the following offline checks after
installing the existing Node dependencies.

```sh
set -eo pipefail
npm test
python3 spec/federation/check.py
python3 spec/web/w3/test_publisher.py
mkdir -p build
export LEAN_PATH="$PWD/build"
for m in ContextAlgebra Entry WebReportAuth; do
  lean -DwarningAsError=true -o "build/$m.olean" "formal/$m.lean"
done
lean -DwarningAsError=true --run spec/web/w3/Replay.lean | python3 spec/web/w3/compare.py
```

The replay compares fifteen named local recognition outcomes on one verified
fixture, with symbolic key and place labels in Lean. It supplies finite
agreement only. The [controls](w3/test_publisher.py) also exercise malformed
inputs, mutation, time edges, key replacement, replay after storage, two
recipients, forks and all twelve W2 identity pairs. Node and Python construct
the bytes separately. The cryptographic backends may share OpenSSL.
