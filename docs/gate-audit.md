# Audit of the current gate

A dated record of `BuzzBridge` in `larsbx/biz-kit`, taken at `5729d37b`. The gate
is one consumer of reports and a conformance harness, not the protocol. Its inputs
are trusted assertions, not verified wire data, so these findings do not show a
reachable production exploit.

Observed by running `BuzzBridge.resolve/1` before and after [PR #568][fix], with
its hash helper stubbed. The baseline is a valid input with `evidence_grade` 3
and `min_evidence` 2.

| Change to the valid input | Before | Now | Result type needed |
|---|---|---|---|
| `evidence_grade` = 1 | refused | `insufficient_evidence` | `Derived deny` |
| `evidence_grade` absent, `nil` or `"0"` | **admitted** | `evidence_unresolved` | `Unresolved`, or malformed |
| `revoked` absent or `"unknown"` | **admitted** | `revocation_unresolved` | `Unresolved` |
| `basis` absent or unrecognised | **admitted** | `unknown_delegation_basis` | `OutOfScope`, or malformed |
| charter hash and epoch absent on both sides | **admitted** | `context_mismatch` | `Unresolved` |
| `allowed_tools` absent | raised an exception | `tool_not_allowed` | malformed |
| `active` absent | refused | `inactive_delegation` | `Unresolved` |
| non-member and stale epoch | `not_member` only | `not_member` only | both in `D` |
| `evidence_grade` 9 with `min_evidence` 0 | same `resolution_hash` as the baseline | different `resolution_hash`, since [PR #574][record] | different context identity |

**Closed:** the fail-open cases. The gate's tests remove or corrupt each
required fact and expect a refusal; they pass in that repository's CI with the
real hash helper. This is test evidence, not a proof.

**Closed: delegation binding,** in [PR #571][bind].

| Change to the valid input | Before | Now |
|---|---|---|
| `to` names another agent, or `author` absent | **admitted** | `delegate_mismatch` |
| `halaqa_id` of the delegation is another circle | **admitted** | `delegation_context_mismatch` |
| `now` outside `not_before <= now < expires_at` | **admitted** | `delegation_not_in_force` |
| any of those times absent | **admitted** | `delegation_period_unresolved` |

These were observed on the merged code with the hash helper stubbed, and the
gate's 65 tests pass in the same setup. CI has since passed with the real hash
helper on the merge commit `e0028a8c` (job `ledger-and-orchestration`,
2026-12-23). This is test evidence, not a proof.

**Closed: standing authority at commitment,** in [PR #573][commit].
`commit_and_execute/4` reads the current delegation and policy immediately
before the durable append. Before, it took neither, so none of these changes
could stop an effect.

| Change after `resolve/1` admits | Now; nothing is appended or executed |
|---|---|
| delegation revoked | `delegation_revoked` |
| revocation state unknown | `revocation_unresolved` |
| delegation inactive | `inactive_delegation` |
| `now` outside the period | `delegation_not_in_force` |
| charter or epoch changed | `context_mismatch` |
| delegation names another circle | `delegation_context_mismatch` |
| another delegation ID is read back | `delegation_mismatch` |
| delegation cannot be read | `missing_delegation` |

Observed on the merged code with the hash helper stubbed. The same job passed
with the real helper on the pull request's head `074d0a73`, whose gate code is
identical to the merge commit's. This is test evidence, not a proof.

**Closed: recorded grounds,** in [PR #574][record]. The certificate records the
author, capability, tool, evidence grade and evidence threshold, and
`resolution_hash` covers them. Resolution and commitment run the same authority
check, the second against the certificate.

| Change after `resolve/1` admits | Before | Now |
|---|---|---|
| delegation names another recipient | **executed** | `delegate_mismatch` |
| capability withdrawn | **executed** | `capability_not_delegated` |
| tool withdrawn | **executed** | `tool_not_allowed` or `tool_not_delegated` |
| evidence threshold raised above the grade | **executed** | `insufficient_evidence` |
| a recorded fact in the certificate altered | not checked | `resolution_hash_mismatch` |

A proposal that cannot be canonically encoded, such as one with a float in
`effect`, is refused as `unencodable_proposal`; before, the hash helper raised.
Observed on the merged code with a stand-in hash helper. The same job passed
with the real helper on the pull request's head `f1f52ec5`, whose gate code is
identical to the merge commit's. This is test evidence, not a proof.

**Still open:**

1. The certificate records an evidence grade, not which evidence, so commitment
   cannot notice evidence being withdrawn. It names no requirement set, and it
   does not record the clock reading used at resolution.
2. `resolution_hash` is unkeyed. It detects altered fields, not a certificate
   forged as a whole.
3. Only the first failing check is reported.
4. Outside evidence and revocation, some absent facts still get the reason for
   a known failure, as in the `active`, charter and `allowed_tools` rows.
5. `delegate/2` returns no capability or tool set, so narrowing of those is
   not expressed.
6. Authority can change between the read and the append. The gate's documentation
   requires `append` to reject that; nothing enforces it.
7. `delegate/2` does not set the child's `to`, `halaqa_id` or period, so its
   result is refused until a caller completes it. Nothing checks that what the
   caller adds stays within the parent.
8. `policy.now` is the caller's clock. The gate cannot tell whether it is right.
9. An attestation is checked for its type label only.

[fix]: https://github.com/larsbx/biz-kit/pull/568
[bind]: https://github.com/larsbx/biz-kit/pull/571
[commit]: https://github.com/larsbx/biz-kit/pull/573
[record]: https://github.com/larsbx/biz-kit/pull/574
