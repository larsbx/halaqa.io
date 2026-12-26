> **A dated record.** The text describes the repository it was written in, now
> retired, whose `shared/`, `.polyglot/`, `_config/` and `scripts/` paths no longer exist.
> The reference decoders and vectors it names are beside this file. To check them:
> `python3 spec/federation/check.py`.

# Halaqa federation over Iroh: proposed producer/consumer boundary

Date: 2026-10-31 (America/New_York).
Status: **PROPOSED / offline format experiment; no protocol adoption.**

This proposal connects Halaqa collaboration, SANAD+ evidence, normative
resolution and biz-kit domain admission over Iroh. ActivityStreams is an
optional representation profile; HTTP ActivityPub interoperability belongs
in an optional adapter. ActivityPub's specified HTTP delivery is not supplied
by a native Iroh binding. Neither this document nor its fixtures are canonical
Halaqa, SANAD+, HAI or governance formats.

## Sources and implementation ownership

Inspected sources: Halaqa `ea522e4b3d78b53f8f5d1b5a58765af8078ee8d8`;
biz-kit `66b4ec160a1f2cae6f31b027cfad52f8960cafcc`.

| Concern | Proposed owner / existing implementation | Status |
| --- | --- | --- |
| Event, replication and evidence semantics | Halaqa's designated subsystem owners and canonical homes under `shared/` | Controlled placeholders; review remains required |
| Peer streams, gossip and blob transfer | Iroh; biz-kit's `native/marketplace_gossip` already provides a public discovery pilot | Live protocol generalization pending |
| Canonical candidate admission | Halaqa protocol gateway | Not implemented; this draft cannot substitute for it |
| Business commands and effects | Existing biz-kit domain admission and durable signed log | New federation call sites remain disabled |
| Financial authority | Hawala's separately governed native capability contract | Outside this profile |
| Offline synthetic producer | Proposed-format fixture author in this directory | Test data only; no authoritative event producer designated |
| Offline consumer | `scripts/halaqa_federation_draft.py`; biz-kit uses a hash-pinned test-only copy | Format oracle only; no production receiver designated |

Existing biz-kit `CoopSubstrate.Halaqa.BuzzBridge` is a transport-neutral
conformance implementation. Its input booleans (including
`author_signature_valid`) are trusted harness assertions, not wire proof.
No network decoder may call it with remotely supplied validity, membership,
delegation or policy assertions. Its `commit_and_execute` and in-memory
`reserve` helpers do not establish production authorization or durable
exactly-once effects. See biz-kit's `apps/coop_substrate/docs/halaqa_buzz_integration_v1.md`.

## Proposed native exchanges

The intended transport profile will negotiate an owner-approved version
and features over authenticated Iroh streams. No ALPN is activated here.
The names below describe proposed operations, not implemented endpoints.

| Operation | Purpose | Authority boundary |
| --- | --- | --- |
| DescribeActor | Resolve an actor and its signed, versioned endpoint bindings | Endpoint possession does not establish actor authority |
| DeliverCandidate | Deliver a proposal or public activity to an addressed inbox | Receipt is not permission, canonical admission or execution |
| GetObject / ListCollection | Retrieve permitted objects and bounded collection pages | Recheck disclosure policy; no unrestricted dereferencing |
| GetDeliveryStatus | Reconcile the original immutable operation ID after a lost reply | Unknown remains unknown; never create a replacement effect ID |
| FetchEvidence | Retrieve disclosed content by verified hash | Availability and content integrity do not prove evidence truth |
| PublicAnnounce | Gossip public discovery candidates | No private inboxes, grants, financial traffic or business commands |

Stable actor/object identities must be separate from endpoint addresses.
Actor-to-key and actor-to-endpoint bindings need signed succession, revocation
and recovery rules. Existing HTTPS identifiers need an explicit native
resolution rule; do not rewrite IDs or fetch their URLs opportunistically.
ActivityStreams contexts are bundled and pinned. Unsupported extensions,
ambiguous versions and remote context requests fail closed.

## Proposed receiver stages

1. Decode a bounded frame and refuse duplicate keys, unsupported versions,
   malformed values or unknown fields.
2. Verify the original signed bytes and actor/key binding. A relay or gossip
   neighbor is not necessarily the originator. Preserve the signed original;
   a JSON representation is not a replacement signature transcript.
3. Check the current cooperative scope, charter/norm revisions, epoch, causal
   dependencies, evidence closure, permitted disclosure and explicit delegation.
   The exact rules remain owned by their respective subsystems.
4. Pass only independently verified local facts into the designated gateway.
   Preserve UNKNOWN, AMBIGUOUS, CONTESTED, UNVERIFIED, CONFLICTING and
   OUT-OF-SCOPE where relevant; do not reduce them to an authorization boolean.
5. For a biz-kit business effect, recheck current domain grants and preconditions
   at the existing mutation boundary, commit the authorized intent before
   execution, and retain the result under the original operation/effect ID.

Format success, signature success, durable receipt, canonical admission and
effect completion are distinct results. A partition cannot prove absence of
revocation or complete evidence. A deterministic fold must use the selected
valid-event/conflict policy; arrival order and local timestamps cannot choose
normative authority. A global conflict or consensus algorithm is not adopted.

## Offline draft-0 byte experiment

This unsigned fixture format is **never permitted on a live ingress**. It
tests bounded field decoding and payload-byte preservation before signing and
authority formats are supplied. A passing result is exactly
`FORMAT_ONLY_UNVERIFIED`; it is not a SANAD+ verification result. Context hashes,
actor labels and parent hashes are syntax, not verified references. Payloads
are opaque bytes; their semantics and disclosure suitability are not checked.

Input: UTF-8 JSON object, at most 8,192 bytes, maximum structural depth 8,
no duplicate keys or non-JSON numeric constants. Exactly these fields:

| Field | Proposed experiment rule |
| --- | --- |
| `schema` | Exact `halaqa-federation-candidate/draft-0` |
| `message_id`, `halaqa_id`, `sender`, `recipient` | 1–128 ASCII characters; first alphanumeric, remainder alphanumeric or `. _ : -` without spaces |
| `charter_hash`, `payload_hash` | `sha256:` followed by exactly 64 lowercase hex digits |
| `epoch` | Integer 0 through 2^53−1; booleans and floating point values refused |
| `kind` | `proposal` or `public_activity`; neither is an authority assertion |
| `parents` | At most 16 unique digest labels in ascending lexical order |
| `payload` | Canonical padded RFC 4648 base64; 1–4,096 decoded bytes |

`payload_hash` is SHA-256 of the exact decoded payload bytes. No Unicode,
JSON, key-order or whitespace normalization applies to those bytes. Outer
JSON is not declared canonical or signed. Canonical base64 is verified by
decode/re-encode equality, including unused padding bits. Unknown fields,
including asserted authorization or signature fields, are refused in draft-0.

`vectors.json` retains exact raw frame bytes as base64 and expected decoded
payload bytes, or an exact format-refusal code. All 40 vectors are synthetic:
6 format-valid/unverified and 34 refused. No digest is a charter adoption
record; no fixture signature or authoritative canonical bytes are invented.

Run `python3 scripts/check-halaqa-federation-draft.py` and
`python3 -m unittest discover -s scripts/tests -p test_federation_draft.py -v`.
These commands perform no network access, persistence or effect execution.
They establish neither a second-language receiver nor Iroh interoperability.

## Required implementation sequence

The follow-up signed draft-1 experiment (superseded by [draft-2](signed-draft-2.md))
adds 48 synthetic Ed25519 cases and explicit local TEST key/context bindings.
It prepares F1 signing decisions; it does not adopt a production grammar,
close F2 or change this unsigned format's live-ingress prohibition.

| Stage | Concrete acceptance |
| --- | --- |
| F0 — This proposal | Exact-byte corpus, mutation controls and pinned biz-kit consumer; preserve all 47 controlled placeholders and disabled authority/effect switches |
| F1 — Owner decisions | Recover governing source; designate actual producer/consumer; approve wire bytes, signing domain, actor succession, normative context and disclosure/replication contracts through existing review routes |
| F2 — Verified candidate boundary | Independent Rust and Elixir decoders/verifiers agree on signed vectors; reject forged validity flags, altered payload/context/audience, stale epochs, revoked keys, missing evidence and delegation amplification |
| F3 — Native Iroh delivery | Two independent peers with application HTTP disabled; version negotiation, bounded inbox/outbox, durable receipts, lost-ACK recovery, same-ID changed-body conflicts, revocation and partition/restart tests; test direct and configured relay paths |
| F4 — Biz-kit integration | Bind verified candidates to real current scoped grants and domain admission; no duplicate writer; demonstrate durable idempotency, crash recovery and revocation races at the mutation point |
| F5 — Optional compatibility | Map supported ActivityStreams types while retaining original evidence and IDs; gateway owns HTTP signing and never upgrades an HTTP assertion into Halaqa authority |

Transport-side durable inbox/outbox and domain admission must specify their
transaction/recovery relationship. There is no cross-node ACID or exactly-once
claim. Redis can schedule delivery; durable replay/effect facts remain with
the designated owner. The financial pipeline is excluded from this experiment.

## Compatibility and rollback

Do not replace the existing marketplace gossip schema, HAI bridge inputs or
`senad-transcript` draft with draft-0. No live transport selects this format,
and there is no downgrade from a verified future profile to this unsigned
experiment. Removal deletes only these offline tools and fixtures. A future
live rollout must retain original signed events, permanent IDs, tombstones,
revocations and receipts, and fence old writers before any switch.

The subsystem/human review routes remain documented in `AGENTS.md` and
`_config/stub-classification.md`. This preparation does not populate their
controlled homes or claim owner approval. GitHub CI is review evidence;
canonical source/CI estate rules in `.polyglot/README.md` remain applicable.

References: [ActivityStreams](https://www.w3.org/TR/activitystreams-core/),
[ActivityPub delivery](https://www.w3.org/TR/activitypub/#delivery),
[Iroh](https://docs.rs/iroh/1.4.1/iroh/).
