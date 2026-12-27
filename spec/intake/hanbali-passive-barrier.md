# Passive gloved contact as a source-review case

**Research draft.** The fixture concerns an adult wife touching the bare hand
of her adult husband through an intact ordinary glove. He only receives the
contact, both experience *shahwa*, and there is no independent nullifier.
The question concerns the scope of reported Ḥanbalī positions. A qualified
scholar decides whether to adopt a reading or a proposed derivation.

| Primary text | Evidence for the fixture |
| --- | --- |
| Al-Mardāwī, *al-Inṣāf*, vol. 2, pp. 47 and 51 | He reports a minority view that barrier contact with *shahwa* can invalidate the toucher's wuḍūʾ. He discusses the recipient dispute where the toucher's act falls under an invalidating rule. He attributes an analogy about the toucher and a report about a male recipient to two works by al-Qāḍī. The passages leave their combination implicit. [Barrier report][insaf-barrier] · [Recipient discussion][insaf-recipient] |
| Al-Zarkashī, *Sharḥ Mukhtaṣar al-Khiraqī*, discussion of the fifth nullifier | He reports the barrier view separately. In his discussion of bodily contact, he distinguishes whether a woman's touch is treated like a man's and whether the person touched also loses wuḍūʾ, with the recipient's own *shahwa* relevant to the latter dispute. [Text][zarkashi] |
| Ibn Taymiyya, *Sharḥ al-ʿUmda*, vol. 1, pp. 329–330 | He discusses the recipient's own *shahwa* under the recipient-invalidation report and immediately excludes contact through a barrier even with *shahwa*. His stated reason is that the relevant touch has not occurred. [Text][umda] |
| Al-Buhūtī, *Kashshāf al-Qināʿ*, fifth nullifier | His exposition preserves the recipient's wuḍūʾ even with the recipient's own *shahwa*. [Text][buhuti] |

The fixture records preservation under the attributed reading of *Sharḥ
al-ʿUmda* and leaves the proposed combination of the minority reports in
source review. An explicit extension of the male-recipient report to barrier
contact, or a qualified review of a scoped *takhrīj*, could address the gap.

## Replay

The [Lean model](../../formal/PassiveBarrierReview.lean) reuses the context
algebra's descent criterion. The bare and gloved cases agree on both spouses'
*shahwa* and differ on whether direct skin contact took place. Under the
modeled *ʿUmda* reading, forgetting the barrier changes the result.
The replay checks that disputed coverage keeps the combined question in
source review. When a control assumes clear coverage, a cause requiring
direct skin contact fails at the target, while a broadly stated cause
reaches scholarly review only.

From the repository root with Lean 4.34.1:

```sh
mkdir -p build
lean -DwarningAsError=true -o build/ContextAlgebra.olean formal/ContextAlgebra.lean
LEAN_PATH=build lean -DwarningAsError=true formal/PassiveBarrierReview.lean
```

These checks concern the finite model and its attributed inputs.

[insaf-barrier]: https://files.turath.io/pdf/mshkinsf/mshki02.pdf#page=47
[insaf-recipient]: https://babelmadina.com/livre/s_finsaf/27
[zarkashi]: https://www.islamicbook.ws/asol/hanbali/shrh-alzrkshi-001.html
[umda]: https://qurangallery.com/maktabah/book/151/p/246
[buhuti]: https://khzanah.com/books/21642/text/ar/22
