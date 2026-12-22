import { LISTS, allowRetry, confirm, find, leave, parseSignup, request as requestSignup } from './signups.js';

const HEADERS = {
  'cache-control': 'no-store',
  'referrer-policy': 'no-referrer', // tokens travel in the manage URL
  'x-content-type-options': 'nosniff',
  'content-security-policy': "default-src 'none'; style-src 'self'; font-src 'self'; img-src 'self'; form-action 'self'; base-uri 'none'; frame-ancestors 'none'",
};
const escape = s => String(s).replace(/[&<>"']/g, c => `&#${c.charCodeAt(0)};`);
const names = lists => lists.map(list => LISTS[list]).join(' and ');

const page = (title, body, status = 200) => new Response(`<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>${title}</title><meta name="robots" content="noindex"><link rel="icon" href="/favicon.svg"><link rel="stylesheet" href="/styles.css"></head>
<body class="notice"><main><h1>${title}</h1>${body}<p><a href="/">Back to halaqa.io</a></p></main></body></html>`,
{ status, headers: { ...HEADERS, 'content-type': 'text/html; charset=utf-8' } });

// The form works with and without JavaScript, so it answers in either format.
const answer = (request, status, message) => request.headers.get('accept')?.includes('application/json')
  ? Response.json({ message }, { status, headers: HEADERS })
  : page(status < 400 ? 'Thank you' : 'Not saved', `<p>${escape(message)}</p>`, status);

const confirmationEmail = (env, to, lists, url) => ({
  from: { email: env.FROM, name: 'Halaqa' },
  to,
  subject: 'Confirm your Halaqa signup',
  text: `Someone asked to add this address to the Halaqa ${names(lists)}.\n\nTo confirm, open this link and press Confirm:\n${url}\n\nIf it wasn't you, ignore this email and you won't be added.`,
});

const signup = async (request, env) => {
  const form = await request.formData().catch(() => new FormData());
  const { success } = await env.LIMIT.limit({ key: request.headers.get('cf-connecting-ip') ?? 'unknown' });
  if (!success) return answer(request, 429, 'Too many attempts. Wait a minute and try again.');

  const entry = parseSignup(form);
  if (entry.error) return answer(request, 400, entry.error);

  // The same reply whether or not the address is known, so the form can't be used to look people up.
  const reply = answer(request, 200, env.EMAIL
    ? 'Check your inbox for a link to confirm. Already confirmed? Then you’re all set.'
    : 'Saved. We’ll ask you to confirm by email before we send anything else.');
  if (form.get('website')) return reply; // hidden field: only bots fill it in

  const token = crypto.randomUUID();
  const pending = await requestSignup(env.DB, entry, token, Date.now());
  if (!env.EMAIL || !pending.length) return reply;

  const url = new URL(`/signup/manage?token=${token}`, request.url).href;
  try {
    await env.EMAIL.send(confirmationEmail(env, entry.email, pending, url));
    return reply;
  } catch (error) {
    console.error('confirmation email failed', error.code ?? error.name);
    await allowRetry(env.DB, token);
    return answer(request, 502, 'We couldn’t send the confirmation email. Please try again.');
  }
};

// Reading this page changes nothing: mail scanners open links, people press buttons.
const manage = async (env, token) => {
  const rows = await find(env.DB, token);
  if (!rows.length) return page('Nothing here', '<p>This link has been replaced by a newer one, or you have already left.</p>', 404);

  const button = (action, label, list = '') => `<form method="post" action="/signup/${action}">
    <input type="hidden" name="token" value="${escape(token)}"><input type="hidden" name="list" value="${list}"><button>${label}</button></form>`;
  const pending = rows.filter(r => !r.confirmed_at).map(r => r.list);
  return page(pending.length ? 'Confirm your signup' : 'You’re on the list', [
    pending.length ? `<p>Join the ${names(pending)}?</p>${button('confirm', 'Confirm')}` : `<p>You’ve joined the ${names(rows.map(r => r.list))}.</p>`,
    ...rows.map(r => button('leave', `Leave the ${LISTS[r.list]}`, r.list)),
  ].join(''));
};

const act = change => async (request, env) => {
  const form = await request.formData().catch(() => new FormData());
  const token = String(form.get('token') ?? '');
  await change(env.DB, token, form);
  return Response.redirect(new URL(`/signup/manage?token=${encodeURIComponent(token)}`, request.url), 303);
};

const ROUTES = {
  'POST /api/signup': signup,
  'GET /signup/manage': (request, env) => manage(env, new URL(request.url).searchParams.get('token') ?? ''),
  'POST /signup/confirm': act((db, token) => confirm(db, token, Date.now())),
  'POST /signup/leave': act((db, token, form) => leave(db, token, String(form.get('list')))),
};

export default {
  fetch: (request, env) => {
    const route = ROUTES[`${request.method} ${new URL(request.url).pathname}`];
    return route ? route(request, env) : page('Not found', '<p>There’s no page at this address.</p>', 404);
  },
};
