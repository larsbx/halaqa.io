# halaqa.io

Halaqa is an interoperability protocol for AI agents. This repository holds its design, its
proofs and its public website. **The design is a proposal**: start with
[`spec/principles.md`](spec/principles.md).

The website, with its wait list and newsletter signup, runs as one Cloudflare Worker: static files from `public/`, signups in a D1 database. Pages load nothing from other sites; the signup form posts to that Worker wherever the page is hosted. The [Web Profile 0.1 draft](spec/web/profile.md) ships as static files. After editing English content or its evidence, run `npm run profile` and commit the generated files with the source.

```sh
npm ci
npm test                                              # needs Node 22.13 or newer
npx wrangler d1 migrations apply halaqa-io --local    # once, for local signups
npm start                                             # http://localhost:8787
```

| Path | What it holds |
| --- | --- |
| `public/index.html` | Home page copy, in English. Every page is written in English and translated in the browser |
| [`public/objective-intake.html`](public/objective-intake.html) | The objective-intake exposition and comparison of theories |
| [`public/mathematics-and-fiqh.html`](public/mathematics-and-fiqh.html) | Draft exposition comparing formal theories with terms and practices in Islamic legal scholarship |
| [`public/protocol-verification.html`](public/protocol-verification.html) | Research exposition on context, temporal action, and deontic obligations in agent interoperability |
| [`public/llms.txt`](public/llms.txt) | A guide to the site and design for AI agents, in English. Edit [the guide](spec/web/guide.txt) when a page or status claim changes, then run `npm run profile` |
| `public/src/i18n.js` | Languages and how the page is translated |
| `public/src/i18n/` | One catalogue per language, keyed by the English text. `research/` adds what only the research pages say |
| `public/src/prefs.js` | Applies the saved theme and language before first paint |
| `public/src/shell.js` | What every page shares: Settings, theme and language |
| `public/src/research.js` | The research pages: the shell and their dithered backdrops |
| `public/styles.css` | Design tokens at the top, then layout |
| `public/src/report.js` | The example report: how it is verified, then how its status is resolved, as pure functions |
| `public/src/circuits/` | The library of proved circuits and their player. `nets.js` is generated from [`formal/ContextCircuits.lean`](formal/ContextCircuits.lean) |
| `public/src/circuit.js` | The rules shown as circuits, and the words for their answers |
| `public/src/dither.js` | The dithered sky and spheres |
| `public/src/page.js` | Connects the home page to the modules above |
| `public/fonts/` | Host Grotesk, Departure Mono, Reem Kufi and four Noto families, under the SIL Open Font License |
| `worker/signups.js` | Signup rules over D1 |
| `worker/messages.js` | Signup replies, pages and email in each language |
| `worker/index.js` | HTTP routes, confirmation email and the confirm/leave page |
| `migrations/` | Database schema |
| [`formal/`](formal/README.md) | The context algebra and circle entry in Lean, with a guide to their theorems |
| [`spec/`](spec/principles.md) | The design: [principles](spec/principles.md), [reports](spec/report.md), [entry](spec/entry.md), [delegation](spec/delegation.md), [resolution](spec/resolution.md), [consultation](spec/consultation.md), [terms](spec/terms.md) |
| [Objective intake](spec/intake/README.md) | Draft standard, reference processor, and synthetic School Ops and sale cases |
| [Interoperability verification](spec/verification.md) | Draft model, Islamic-sciences comparisons, scenario families, and verification claims |
| `spec/federation/` | Draft contracts for exchange over Iroh, [unsigned](spec/federation/draft-0.md) and [signed](spec/federation/signed-draft-2.md), with test vectors and reference decoders |
| [`map/`](map/CONTEXT.md) | Every concept, what exists for it and where the missing parts go, plus its flows as staged scaffolds |
| [`docs/obligations.md`](docs/obligations.md) | What must be proved, what is, and the order of work |
| [`docs/decisions.md`](docs/decisions.md) | What is settled, what is open and who decides, and where the page differs from the design |
| [ADR 0001](docs/adr/0001-protocol-verification.md) | Proposed verification toolchain, alternatives, trade-offs, and evaluation criteria |
| [`docs/research.md`](docs/research.md), [`docs/gate-audit.md`](docs/gate-audit.md) | Sources and theories compared; findings on the gate in biz-kit |

`public/src/report.js` illustrates the proposed report design. It isn't the protocol: isnāds,
findings and qualifiers are not implemented yet, and the page says so. Its findings and
qualifiers are samples, not rulings.

The copy leads with verification, not message passing. Hadith scholarship transmits *authenticated*
knowledge, so don't present a signature or a chain as proof that a report is sound, and keep
"accepted" distinct from "certain". Keep three things apart: authentication (who sent this, unchanged),
the isnād (source, provenance and citation of the information) and proof (what supports the claim).

Status claims on the page come from biz-kit's
[roadmap](https://github.com/larsbx/biz-kit/blob/main/docs/roadmap.md) and
[federation design](https://github.com/larsbx/biz-kit/blob/main/docs/architecture/2026-10-31-halaqa-iroh-federation-boundary.md).
The research section cites published work only. Check a reference before adding it, and keep the
pairings with Islamic terms labelled as candidates until specialists have reviewed them.
Keep them in step, and don't publish details from private repositories here.

## Languages and theme

Settings in the header switches the theme (device, light or dark) and the language: English, Arabic, Bengali, French, Hindi, Indonesian, Turkish or Urdu. Both choices stay in the browser's `localStorage`. `?lang=ar` on any page links to a language directly. Signup replies, the confirmation email and the confirm page follow it.

English is the source. **When you change English copy on any page, update that entry in every catalogue**: the English text is the key, and `npm test` lists what is missing or stale. `translate="no"` marks what stays as it is, such as code samples. `data-context` tells apart an English word that needs two translations.

A new page loads `prefs.js` and a module that imports `shell.js`, and `tests/shell.test.js` fails until it has Settings, translations and the dithered backdrops.

The translations are drafts, and the site says so. They need review by native speakers who know the fiqh and hadith terms.

Colours are `light-dark()` pairs at the top of `styles.css`. `--field`, `--alert`, `--grey` and `--paper` carry text; `--live` and `--teal` don't.

## Signups

- Every copy of the site, on any host or domain, saves to the same database: the form in `public/index.html` posts to `https://halaqa-io.larsbendixen.workers.dev/api/signup`. Only local development saves locally.
- To change that address, update the form and both entries in `public/_headers`; `npm test` checks that they agree. A host with its own content security policy must allow it in `connect-src` and `form-action`.
- Each list is a separate choice: one row per email address and list.
- Nobody counts as subscribed until `confirmed_at` is set. **Only ever email confirmed rows.**
- Leaving a list deletes its row. Every newsletter must link to `/signup/manage?token=<that row's token>`.
- Without an `EMAIL` binding, signups are stored unconfirmed and the form says so. They still need a confirmation request once email is on.

```sh
npx wrangler d1 execute halaqa-io --remote --command \
  "SELECT list, confirmed_at IS NOT NULL AS confirmed, count(*) AS people FROM signups GROUP BY 1, 2"
```

See the [W3 publisher pilot](spec/web/publisher.md) for offline report signing and reader recognition.

## Deploy

From the release checkout, run `node spec/web/check-live.mjs` after deployment. It checks the six published profile resources for HTTP 200, media type and exact bytes. A local Worker origin may be passed as the first argument.

`npm run deploy` applies migrations and publishes the Worker. It needs a Cloudflare login or `CLOUDFLARE_API_TOKEN`.

In a Claude Code cloud session with the token saved as a network secret, `wrangler deploy` fails with a 401 at the asset upload: the session's proxy replaces Wrangler's short-lived upload token. Two ways round it: deploy through Workers Builds or your own machine, or bundle `public/` into the Worker's own script, which needs no asset upload. Pushing to `main` does not deploy by itself until Workers Builds is connected.

1. Connect this repository to the `halaqa-io` Worker (Cloudflare dashboard, Settings, Builds) with deploy command `npm run deploy`, so each push to `main` goes live.
2. Move halaqa.io's DNS from Namecheap to Cloudflare, and recreate any @halaqa.io forwarding in Cloudflare Email Routing, since Namecheap's forwarding depends on its own DNS. Then add the `routes` line in `wrangler.jsonc`.
3. For confirmation emails, onboard halaqa.io to Cloudflare Email Sending on the Workers Paid plan. Then add the `send_email` line.

## License

[Apache License 2.0](LICENSE), covering the code, page copy, design documents, test vectors and Lean proofs in this repository. The fonts in `public/fonts/` keep their own SIL Open Font License, included beside them. Works the page links to have their own terms.
