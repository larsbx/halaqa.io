# The context algebra, in Lean

[`ContextAlgebra.lean`](ContextAlgebra.lean) states and proves the rules behind the concepts on halaqa.io. It is one file with no dependencies beyond Lean itself. To check it with Lean 4.34.1:

```sh
lean -DwarningAsError=true formal/ContextAlgebra.lean   # no output means every proof holds
```

| Concept on the page | Theorems |
| --- | --- |
| Context | `same_reports_same_answer` |
| Evidence | `Support.join_comm`, `join_assoc`, `join_idem`, `join_silent`, `support_append`, `repetition_adds_nothing` |
| Authority | `authority_narrows`, `linked_length` |
| Gate | `gate_open_iff`, `gate_open_with_defaults` |
| Verdict | `permit_iff`, `silence_is_not_permission`, `silence_needs_defaults` |
| Carrying, Summary | `descends_iff`, `not_descends` |
| Agreement | `agree_iff_no_clash` |
| The premise circuit | `circuit_correct` |
| Defaults from maxims | `evidence_beats_default`, `presumed_absent_iff` |

**What this shows.** The rules hold for this small model. There are no gaps (`sorry`), and no axioms beyond Lean's standard `propext`, `Quot.sound` and `Classical.choice`.

**What it doesn't show.** The model leaves out signatures, time, revocation as an event, and how reports are admitted. It says nothing about running software. Which maxim supplies a default is an input, so the file proves nothing about Islamic law and issues no ruling.

Labels such as `P1` and `C3` in the comments number the protocol's proof obligations. "In this model" marks results that cover only part of one. The file is a published copy: edit it in the protocol repository, then copy it here.

Licensed under [Apache 2.0](../LICENSE).
