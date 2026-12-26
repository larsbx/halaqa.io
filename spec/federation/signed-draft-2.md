> **A dated record.** The text describes the repository it was written in, now
> retired, whose `shared/`, `.polyglot/`, `_config/` and `scripts/` paths no longer exist.
> The reference decoders and vectors it names are beside this file. To check them:
> `python3 spec/federation/check.py`.

# Signed candidate experiment: draft-2

Date: 2026-11-01 (UTC).
Status: **PROPOSED / OFFLINE TEST ONLY. No owner adoption or live ingress.**

This extends the [draft-0 boundary](draft-0.md)
with an executable Ed25519 experiment. It does not replace draft-0,
marketplace gossip, HAI, SANAD+ or canonical Halaqa formats. No production
producer/verifier, Rust/Gleam component or authority source is designated.

## Producer, consumer and evidence

The producer is a synthetic fixture author. The consumer is the offline
Python reference `scripts/halaqa_federation_signed_draft.py`, using OpenSSL
Ed25519 verification. Success is `SIGNATURE_VALID_AUTHORITY_UNVERIFIED`,
with `authority_verified=false` and `production_receiver=false`.

There are 74 synthetic cases: 8 signature-valid and 66 refused. The previous
48 cases are reissued under the new domain; 25 encoding regressions and one
legacy-profile refusal are added. Positive signatures use the same disclosed
fixture seeds. Python/OpenSSL, independent Elixir/OTP and independent
Rust/ed25519-dalek consumers in biz-kit agree on these cases and exact verified
bytes. Python and OTP share OpenSSL; dalek provides a separate cryptographic
implementation. This finite corpus does not establish complete parser or
cryptographic equivalence. No signature is a governance attestation.

Test key 1 uses publicly disclosed seed bytes 0x00–0x1f; test key 2 uses
0x20–0x3f. Anyone can reproduce their signatures; never provision them as
real credentials. The corpus includes public keys/signatures and positive
cases' exact transcript bytes. No operational secrets are supplied.

## Proposed exact bytes

Outer frame: UTF-8 JSON object, at most 12,288 bytes, maximum depth 8. Duplicate
keys, unknown fields and non-JSON numbers are refused. Exactly these fields:

| Field | Experiment rule |
| --- | --- |
| `schema` | `halaqa-federation-signed-experiment/draft-2` |
| `candidate` | Canonical padded base64 of original complete draft-0 frame bytes; decoded size at most 8,192 |
| `key_id` | Draft-0 ASCII identifier grammar; matched against an external TEST pin |
| `issued_at`, `expires_at` | Integer Unix seconds in 0..2^53−1; increasing, lifetime at most 300 seconds |
| `signature` | Canonical padded base64 of exactly 64 Ed25519 bytes |

The signature input concatenates the following. Lengths count bytes;
`u32be` and `u64be` are fixed-width unsigned big-endian integers:

1. ASCII `halaqa.federation.signed-experiment/draft-2` followed by one NUL.
2. `u32be(len(key_id_ascii))`, followed by key ID ASCII bytes.
3. `u64be(issued_at)`, followed by `u64be(expires_at)`.
4. `u32be(len(original_candidate_bytes))`, followed by those exact bytes.

No implicit separators, JSON canonicalization, Unicode normalization or
prehash is added. Use Ed25519, not Ed25519ph. All candidate fields, including
sender, recipient, scope, epoch, ID and exact payload bytes, are bound through
the original frame. Changing candidate whitespace invalidates the signature;
reordering outer JSON keys leaves the transcript unchanged.

## Strict encoding profile and version transition

Draft-1 accepted a trivial synthetic identity-key signature through the tested
OpenSSL and OTP backends while dalek's strict verifier refused it. Draft-2
supersedes that experiment with explicit pre-verification encoding checks.
This is a draft harness discrepancy; no production receiver uses either profile.

For both the public key A and signature point R (the first 32 signature bytes),
clear the compressed sign bit and decode y as little-endian. Require
`y < p`, where `p = 2^255 - 19`, and refuse these five y values for either sign:

- `0`
- `1`
- `p - 1`
- `2707385501144840649318225287225658788936804267575313519463743609750303402022`
- `55188659117513257062467267217118295137698188065244968500265048394206261417927`

These canonical small-order encodings follow the public table in
[libsodium 1.0.18 ge25519_has_small_order](https://github.com/jedisct1/libsodium/blob/1.0.18/src/libsodium/crypto_core/ed25519/ref10/ed25519_ref10.c).
The noncanonical aliases y=p and y=p+1 are already refused by the range rule.
Decode S (the final 32 signature bytes) as little-endian and require
`S < L`, where `L = 2^252 + 27742317777372353535851937790883648493`.
Violation yields `invalid_signature`; valid encoding still requires actual
Ed25519 verification. This is not custom curve arithmetic or a claim of prime
subgroup validation. Rust additionally uses
[ed25519-dalek 2.2.0 verify_strict](https://docs.rs/ed25519-dalek/2.2.0/ed25519_dalek/struct.VerifyingKey.html#method.verify_strict).

Both the schema and signing domain change to draft-2. Draft-1 frames return
`signed_schema`; no legacy or unsigned fallback is permitted. The old contract
and corpus remain historical artifacts. Test identity pins remain synthetic.

## Explicit local TEST policy

Each case separately supplies `sender`, `recipient`, `halaqa_id`,
`charter_hash`, `epoch`, `key_id`, `public_key`, `now`, and `revoked`.
Policy is never taken from the signed envelope. Actor/key and context must
match the test pin, the key must not be marked revoked, and the supplied
clock must satisfy `issued_at <= now < expires_at`. Integers cannot be
booleans/floats; `revoked` must be boolean. The public key is 32 raw Ed25519 bytes.

These are fixture assertions, not proof of membership, identity succession,
revocation freshness, charter adoption, evidence closure, delegation, normative
resolution, disclosure or business authority. The second-key positive case
tests explicit replacement of a TEST pin, not authenticated key rotation.

Unavailable/timed-out OpenSSL fails closed. Verification performs no key
lookup, remote context fetch, unsigned fallback or call into BuzzBridge,
canonical admission or an effect adapter. It writes only temporary verification
files. No live ingress can select this experiment.

## Replay and next decisions

This verifier is stateless: an identical unexpired signed candidate can pass
again. Expiry is only a test-clock check. There is no permanent replay
consumption, durable inbox or exactly-once effect. The eventual receiver needs
permanent actor/message/content bindings and conflict handling; a partition
does not establish that a locally supplied revocation view is current.

Run `python3 scripts/check-halaqa-federation-signed-draft.py` and
`python3 -m unittest discover -s scripts/tests -p test_federation_signed_draft.py -v`.
Requirements: Python 3.10+ and an OpenSSL CLI supporting Ed25519 `pkeyutl -rawin`.
No new Python dependency or deployed service is added.

Owner review still must select actual producer/verifier, signing domain and
bytes, actor/key succession and recovery, current scope/epoch sources,
disclosure/evidence rules, replay/conflict storage and rollback. Executable
success is evidence, not approval. F2 has finite cross-language fixture evidence;
production identity/evidence/admission remain pending. F3 requires direct/relay
Iroh tests with application HTTP disabled.
Removing this experiment changes no canonical state or business effect.

References: [OpenSSL pkeyutl](https://docs.openssl.org/3.0/man1/openssl-pkeyutl/),
[RFC 8410](https://www.rfc-editor.org/rfc/rfc8410),
[RFC 8032](https://www.rfc-editor.org/rfc/rfc8032).
