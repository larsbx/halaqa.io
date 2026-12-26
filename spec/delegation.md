# Delegation and attestation

These are proposed **shapes**, not rules. Who may delegate, for how long, and
what an attestation is worth are open: see
[decisions](../docs/decisions.md) Q4 and Q13.

```text
Delegation  = (id, from, to, acts, purpose, depth, tools, context,
               valid_from, valid_until, authority, parent, sig_from)
Attestation = (id, claim, by, grounds, context, attested_at, sig_by)
```

**Delegation**

| Field | On the site | In the gate | Meaning |
|---|---|---|---|
| `from` | yes | no | On whose behalf the agent acts |
| `to` | yes | `to`, must equal `author` | The one agent that may rely on it |
| `acts` | yes | `capabilities` | A finite set of acts; empty grants nothing |
| `purpose` | yes | `purpose` | What the acts must serve |
| `depth` | `mayPassOn` | `remaining_depth`, `may_delegate` | How many more times it may be passed on; `0` means never |
| `sig_from` | `signature` | trusted input | Covers every other field |
| `id`, `parent` | no | `id`, `parent_purpose` | Links a passed-on delegation to its source |
| `tools` | no | `tools` | Which tools the acts may use |
| `context` | no | `halaqa_id`, must equal the proposal's; charter and epoch are checked on the proposal only | The circle and rules it was given under |
| `valid_from`, `valid_until` | no | `not_before`, `expires_at` | When it applies, as claimed by `from` |
| `authority` | no | `basis`, `office_ref` | Where `from` got the power: an office, or `parent` |

**Attestation**

| Field | On the site | In the gate | Meaning |
|---|---|---|---|
| `claim` | yes | no | Hash of the exact claim vouched for |
| `by` | yes | no | Who vouches |
| `grounds` | `basis` | no | References to what the attester relied on |
| `sig_by` | `signature` | no | Covers every other field |
| `id`, `context`, `attested_at` | no | no | Identity, circle and claimed time |

The gate checks only that an attestation is labelled `TypedAttestation`. The
site's `basis` is called `grounds` here because the gate already uses `basis`
for the source of a delegation.

Design consequences:

- **A delegation is evidence, not permission.** It supplies premises for
  `Q_auth`. It never answers `Q_norm`.
- **It names one recipient.** A proposal may rely on it only if the author of
  the proposal is `to`.
- **Passing it on can only narrow it.** Under `parent`, the child's `from` is
  the parent's `to`; `acts`, `tools`, `purpose` and the validity period stay
  within the parent's; and `depth` is strictly smaller.
- **Revocation is a separate record** by a party the circle recognises. An
  unknown revocation state is `Unresolved`, never "not revoked".
- **An attestation covers one claim** and nothing derived from it. It raises
  `p_r` or `n_r` in [`resolve`](resolution.md#circuit-form) only if the circle admits the attester for that
  kind of claim.
- **Vouching is not witnessing.** `grounds` must let a reader tell direct
  knowledge from a relayed report, and an empty list means none was stated.
