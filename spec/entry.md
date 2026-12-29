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

## Comparisons

Offer and acceptance may be compared with *ījāb* and *qabūl*, and a circle's
terms with *shurūṭ* (maxim 23, [working defaults](resolution.md#circuit-form)). These pairings are candidates
chosen without specialist review or an inspected source for the first two.

The site compares the declaration with *shahāda* in its legal sense of testimony,
not the testimony of faith, and sets *ʿadāla* beside whether to rely on the one
declaring. Both are candidates awaiting review. *ʿAdāla* is not authentication:
that shows who is speaking, not whether they are upright.
