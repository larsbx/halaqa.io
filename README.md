# halaqa.io

The public website for Halaqa. Plain HTML, CSS and JavaScript modules: no build step, no dependencies, no third-party requests.

```sh
npm start   # http://localhost:4173
npm test    # gate logic, in-page links and local assets
```

| Path | What it holds |
| --- | --- |
| `index.html` | All page copy |
| `styles.css` | Design tokens at the top, then layout |
| `src/gate.js` | The 14 ordered gate checks, as pure functions |
| `src/dither.js` | The dithered sky and spheres |
| `src/page.js` | Connects the page to the modules above |
| `fonts/` | Host Grotesk, Departure Mono and Reem Kufi, under the SIL Open Font License |

`src/gate.js` restates `BuzzBridge.validate/1` from
[biz-kit](https://github.com/larsbx/biz-kit/blob/main/apps/coop_substrate/lib/coop_substrate/halaqa/buzz_bridge.ex).
If the checks change there, update the list in `tests/gate.test.js` first.

Status claims on the page come from biz-kit's
[roadmap](https://github.com/larsbx/biz-kit/blob/main/docs/roadmap.md) and
[federation design](https://github.com/larsbx/biz-kit/blob/main/docs/architecture/2026-10-31-halaqa-iroh-federation-boundary.md).
Keep them in step, and don't publish details from private repositories here.

To deploy, serve this directory from any static host over HTTPS.
