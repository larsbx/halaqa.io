# Research

Where the design comes from, and the theories it is compared with. Nothing here
is adopted.

The [protocol verification exposition](../public/protocol-verification.html)
compares the functions of context, deontic judgment, temporal action, and
evidence with Islamic legal and textual reasoning. The
[protocol chapter](../spec/verification.md) states the candidate model, and
[ADR 0001](adr/0001-protocol-verification.md) compares ways to verify it.

## Sources

File paths are in the *uṣūl* repository, `usul-al-fiqh-deontic-circuits`, at the revision
shown. It is cited rather than linked, as on the page.

| Source | Revision | Used for |
|---|---|---|
| [Public site](../public/index.html) | this repository | Verification, standards, the eight concepts, circuits and type sketches |
| Conditions of a sound report (`docs/plain-english/Hadith/ClassicalCriteria.md`) and classes of report (`docs/plain-english/Hadith/Nukhba.md`) | `6df5be0b` | The five conditions and grades in the [report](../spec/report.md) |
| [`BuzzBridge`][gate] in `larsbx/biz-kit` | `5729d37b` | The existing gate, after PRs [#568][fix], [#571][bind], [#573][commit] and [#574][record] |
| IDA context theory (`docs/research/ida-context-theory.md`) | `6df5be0b` | Internal candidate for contexts, admission and preservation |
| Islamic Deontic Algebra (IDA) spec (`docs/research/islamic-deontic-algebra-spec.md`) | `6df5be0b` | Rulings, partial rulings, `Result` |
| Deontic circuits (`docs/architecture/deontic-circuits-harness.md`) and the finite-valued boundary (`docs/architecture/finite-valued-boolean-boundary.md`) | `6df5be0b` | The circuit form in [resolution](../spec/resolution.md) |
| Sheaf context site (`docs/architecture/sheaf-context-site.md`) and its Lean proofs (`formal/lean/Usul/Cat/Sheaf.lean`) | `6df5be0b` | Local verdicts, gluing and obstruction |
| [Context algebra](../formal/ContextAlgebra.lean) (this repository) | Lean 4.34.1 | The formal core of [principles](../spec/principles.md) and [resolution](../spec/resolution.md) |
| [Entry](../formal/Entry.lean) (this repository) | Lean 4.34.1 | The entry step in [entry](../spec/entry.md) |
| [Standing](../formal/Standing.lean) (this repository) | Lean 4.34.1 | Acceptance and standing in [entry](../spec/entry.md#standing) |
| [Standing governance](../formal/StandingGovernance.lean) and [replay](../formal/interop/replay_standing.py) | Lean 4.34.1 and Quint 0.35.1 | [Charter-scoped review](../spec/entry.md#charter-scoped-review) |
| Maxims bank (`corpus/proposals/sadi_qawaid.json`), schemata (`docs/architecture/schemata.md`) and distinctions (`corpus/furuq`) | `6df5be0b` | Resource for the deontic parts of [resolution](../spec/resolution.md) |
| Published theories of context | [below](#theories-of-context-to-compare) | Candidates for comparison |

**ACT.** The project owner has confirmed that Algebraic Context Theory is the
context theory of the *uṣūl* and IDA repositories, as a working basis.
`formal/ContextAlgebra.lean` distils its core. Milestones `ACT-00` to `ACT-09`
in the *uṣūl* repository mean *act classification*, not this theory.

`BuzzBridge` is a conformance harness. Its inputs are trusted assertions, not
verified wire data. The findings below concern its decision logic; they do
not show a reachable production exploit.

## Theories of context to compare

`context` needs a formal account. The candidates below are published theories;
the internal IDA context theory is compared on the same terms. None is adopted.

| Theory | Central idea | Bears on | Compare with |
|---|---|---|---|
| Typed context (`docs/research/ida-context-theory-manuscript.md`) (this project, 2026) | Premises and conclusions move along checked arrows; evidence is admitted again at the destination | P5, P10 | *Taḥqīq al-manāṭ* |
| [Logic of context][mcc] (McCarthy, 1993) | `ist(c, p)`: `p` is true in context `c` | Naming the context of a claim | *Qarīna* |
| [Information flow][inf] (Barwise and Seligman, 1997) | Information moves through channels connecting parts of a system | M2, P10 | *Isnād* |
| [Local models][lms] (Ghidini and Giunchiglia, 2001) | Local reasoning, related by compatibility | M3, P10 | Open |
| [Contextual integrity][ci] (Barth and others, 2006) | Norms of transmission belong to a context | M4 | Open |
| [Sheaf-theoretic contextuality][sh] (Abramsky and Brandenburger, 2011) | Locally consistent views may have no global one | `Conflict`, M3 | *Ikhtilāf* |

[Serafini and Bouquet (2004)][sb] compare formal theories of context in AI and
are a starting point. For the normative side, Rahman, Zidani and Young
[relate Ibn Ḥazm's analysis to modern deontic logic][rzy].

**Reasons for these pairings,** from the project's own sourced glossary
and proofs. The site first used others and now matches the table:

- **Sheaf theory belongs with *ikhtilāf*.** The Lean development models recorded
  juristic disagreement as the obstruction to gluing, and that is the only
  pairing in this table with a formal development behind it.
- ***Taʿāruḍ* is conflict between proofs, not between verdicts.** It is met by a
  procedure: *jamʿ*, then *naskh*, then *tarjīḥ*, then *tawaqquf*
  (`Usul.resolve`, after Ibn ʿUthaymīn). Other schools order the steps
  differently, so the protocol must not fix one order for every circle.
- ***Amāna* there is a trust over property** and the trustee's freedom from
  liability. Reading it as norms for passing on information is an extension
  that no inspected source supports.
- ***Qarīna* is an indication that changes how a text is taken.** This confirms
  that it is evidence within a context, not a name for context itself.

The internal development cites McCarthy and Buvač, and Goguen and Burstall on
institutions. It does not cite the other theories in this table.

**Limits.** These works were identified mostly from abstracts and listings, not
full texts. The "bears on" and "compare with" columns are this project's
conjectures. Before one is adopted, someone must read the source, state the
correspondence as definitions, and show which obligations in the [list](obligations.md) it
discharges or cannot express.

[gate]: https://github.com/larsbx/biz-kit/blob/5729d37b9f9047be1543dd9945de9f7da252e8a3/apps/coop_substrate/lib/coop_substrate/halaqa/buzz_bridge.ex
[fix]: https://github.com/larsbx/biz-kit/pull/568
[bind]: https://github.com/larsbx/biz-kit/pull/571
[commit]: https://github.com/larsbx/biz-kit/pull/573
[record]: https://github.com/larsbx/biz-kit/pull/574
[mcc]: https://www.ijcai.org/proceedings/1993/78
[inf]: https://resolve.cambridge.org/core/books/information-flow/local-logics/783BF910753AEA2F6E7DD168022C962E
[lms]: https://doi.org/10.1016/S0004-3702(01)00064-9
[ci]: https://www.andrew.cmu.edu/user/danupam/bdmn-oakland06.pdf
[sh]: https://arxiv.org/abs/1102.0264
[sb]: https://doi.org/10.1016/j.artint.2003.11.001
[rzy]: https://doi.org/10.1007/978-3-030-90749-5_8
