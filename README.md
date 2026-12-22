# halaqa.io

The public website for Halaqa, with its wait list and newsletter signup. It runs as one Cloudflare Worker: static files from `public/`, signups in a D1 database. There is no build step, and pages make no third-party requests.

```sh
npm ci
npm test                                              # needs Node 22.13 or newer
npx wrangler d1 migrations apply halaqa-io --local    # once, for local signups
npm start                                             # http://localhost:8787
```

| Path | What it holds |
| --- | --- |
| `public/index.html` | All page copy |
| `public/styles.css` | Design tokens at the top, then layout |
| `public/src/gate.js` | The 14 ordered gate checks, as pure functions |
| `public/src/dither.js` | The dithered sky and spheres |
| `public/src/page.js` | Connects the page to the modules above |
| `public/fonts/` | Host Grotesk, Departure Mono and Reem Kufi, under the SIL Open Font License |
| `worker/signups.js` | Signup rules over D1 |
| `worker/index.js` | HTTP routes, confirmation email and the confirm/leave page |
| `migrations/` | Database schema |

`public/src/gate.js` restates `BuzzBridge.validate/1` from
[biz-kit](https://github.com/larsbx/biz-kit/blob/main/apps/coop_substrate/lib/coop_substrate/halaqa/buzz_bridge.ex).
If the checks change there, update the list in `tests/gate.test.js` first.

Status claims on the page come from biz-kit's
[roadmap](https://github.com/larsbx/biz-kit/blob/main/docs/roadmap.md) and
[federation design](https://github.com/larsbx/biz-kit/blob/main/docs/architecture/2026-10-31-halaqa-iroh-federation-boundary.md).
The foundations section follows the context theory and algebra specification in
[usul-al-fiqh-deontic-circuits](https://github.com/larsbx/usul-al-fiqh-deontic-circuits), pinned by commit.
Keep them in step, and don't publish details from private repositories here.

## Signups

- Each list is a separate choice: one row per email address and list.
- Nobody counts as subscribed until `confirmed_at` is set. **Only ever email confirmed rows.**
- Leaving a list deletes its row. Every newsletter must link to `/signup/manage?token=<that row's token>`.
- Without an `EMAIL` binding, signups are stored unconfirmed and the form says so. They still need a confirmation request once email is on.

```sh
npx wrangler d1 execute halaqa-io --remote --command \
  "SELECT list, confirmed_at IS NOT NULL AS confirmed, count(*) AS people FROM signups GROUP BY 1, 2"
```

## Deploy

`npm run deploy` applies migrations and publishes the Worker. It needs a Cloudflare login or `CLOUDFLARE_API_TOKEN`.

In a Claude Code cloud session with the token saved as a network secret, `wrangler deploy` fails with a 401 at the asset upload: the session's proxy replaces Wrangler's short-lived upload token. Deploy through Workers Builds or from your own machine.

1. Connect this repository to the `halaqa-io` Worker (Cloudflare dashboard, Settings, Builds) with deploy command `npm run deploy`, so each push to `main` goes live.
2. Move halaqa.io's DNS from Namecheap to Cloudflare, and recreate any @halaqa.io forwarding in Cloudflare Email Routing, since Namecheap's forwarding depends on its own DNS. Then add the `routes` line in `wrangler.jsonc`.
3. For confirmation emails, onboard halaqa.io to Cloudflare Email Sending on the Workers Paid plan. Then add the `send_email` line.
