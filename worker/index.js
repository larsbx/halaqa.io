import { LISTS, allowRetry, confirm, find, leave, parseSignup, request as requestSignup } from './signups.js';
import { direction, known, translator } from '../public/src/i18n.js';
import MESSAGES from './messages.js';

const HEADERS = {
  'cache-control': 'no-store',
  'referrer-policy': 'no-referrer', // tokens travel in the manage URL
  'x-content-type-options': 'nosniff',
  'content-security-policy': "default-src 'none'; style-src 'self'; font-src 'self'; img-src 'self'; form-action 'self'; base-uri 'none'; frame-ancestors 'none'",
};
const escape = s => String(s).replace(/[&<>"']/g, c => `&#${c.charCodeAt(0)};`);
const names = (t, lists) => t(lists.map(list => LISTS[list]).join(' and '));

// What a reply needs to know about its reader. Anything unrecognised is English.
const reader = value => {
  const lang = known(String(value ?? 'en'));
  return { lang, t: translator(MESSAGES[lang]), query: lang === 'en' ? '' : `lang=${lang}` };
};
const queryOf = request => new URL(request.url).searchParams;

const page = ({ lang, t, query }, title, body, status = 200) => new Response(`<!DOCTYPE html>
<html lang="${lang}" dir="${direction(lang)}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>${title}</title><meta name="robots" content="noindex"><link rel="icon" href="/favicon.svg"><link rel="stylesheet" href="/styles.css"></head>
<body class="notice"><main><h1>${title}</h1>${body}<p><a href="/${query && `?${query}`}">${t('Back to halaqa.io')}</a></p></main></body></html>`,
{ status, headers: { ...HEADERS, 'content-type': 'text/html; charset=utf-8' } });

// The form works with and without JavaScript, so it answers in either format.
// Any site may read the JSON: copies of the page on other hosts sign up here too.
const answer = (request, to, status, message) => request.headers.get('accept')?.includes('application/json')
  ? Response.json({ message }, { status, headers: { ...HEADERS, 'access-control-allow-origin': '*' } })
  : page(to, status < 400 ? to.t('Thank you') : to.t('Not saved'), `<p>${escape(message)}</p>`, status);

const confirmationEmail = (env, t, to, lists, url) => ({
  from: { email: env.FROM, name: 'Halaqa' },
  to,
  subject: t('Confirm your Halaqa signup'),
  text: [
    t('Someone asked to add this address to the Halaqa {lists}.', { lists: names(t, lists) }),
    `${t('To confirm, open this link and press Confirm:')}\n${url}`,
    t('If it wasn’t you, ignore this email and you won’t be added.'),
  ].join('\n\n'),
});

const signup = async (request, env) => {
  const form = await request.formData().catch(() => new FormData());
  const to = reader(form.get('lang'));
  const { t, query } = to;
  const { success } = await env.LIMIT.limit({ key: request.headers.get('cf-connecting-ip') ?? 'unknown' });
  if (!success) return answer(request, to, 429, t('Too many attempts. Wait a minute and try again.'));

  const entry = parseSignup(form);
  if (entry.error) return answer(request, to, 400, t(entry.error));

  // The same reply whether or not the address is known, so the form can't be used to look people up.
  const reply = answer(request, to, 200, env.EMAIL
    ? t('Check your inbox for a link to confirm. Already confirmed? Then you’re all set.')
    : t('Saved. We’ll ask you to confirm by email before we send anything else.'));
  if (form.get('website')) return reply; // hidden field: only bots fill it in

  const token = crypto.randomUUID();
  const pending = await requestSignup(env.DB, entry, token, Date.now());
  if (!env.EMAIL || !pending.length) return reply;

  const url = new URL(`/signup/manage?token=${token}${query && `&${query}`}`, request.url).href;
  try {
    await env.EMAIL.send(confirmationEmail(env, t, entry.email, pending, url));
    return reply;
  } catch (error) {
    console.error('confirmation email failed', error.code ?? error.name);
    await allowRetry(env.DB, token);
    return answer(request, to, 502, t('We couldn’t send the confirmation email. Please try again.'));
  }
};

// Reading this page changes nothing: mail scanners open links, people press buttons.
const manage = async (env, to, token) => {
  const { lang, t } = to;
  const rows = await find(env.DB, token);
  if (!rows.length) return page(to, t('Nothing here'), `<p>${t('This link has been replaced by a newer one, or you have already left.')}</p>`, 404);

  const button = (action, label, list = '') => `<form method="post" action="/signup/${action}">
    <input type="hidden" name="token" value="${escape(token)}"><input type="hidden" name="list" value="${list}"><input type="hidden" name="lang" value="${lang}"><button>${label}</button></form>`;
  const pending = rows.filter(r => !r.confirmed_at).map(r => r.list);
  return page(to, pending.length ? t('Confirm your signup') : t('You’re on the list'), [
    pending.length ? `<p>${t('Join the {lists}?', { lists: names(t, pending) })}</p>${button('confirm', t('Confirm'))}`
      : `<p>${t('You’ve joined the {lists}.', { lists: names(t, rows.map(r => r.list)) })}</p>`,
    ...rows.map(r => button('leave', t('Leave the {lists}', { lists: names(t, [r.list]) }), r.list)),
  ].join(''));
};

const act = change => async (request, env) => {
  const form = await request.formData().catch(() => new FormData());
  const token = String(form.get('token') ?? '');
  await change(env.DB, token, form);
  const { query } = reader(form.get('lang'));
  return Response.redirect(new URL(`/signup/manage?token=${encodeURIComponent(token)}${query && `&${query}`}`, request.url), 303);
};

const notFound = to => page(to, to.t('Not found'), `<p>${to.t('There’s no page at this address.')}</p>`, 404);

const ROUTES = {
  'POST /api/signup': signup,
  'GET /signup/manage': (request, env) => manage(env, reader(queryOf(request).get('lang')), queryOf(request).get('token') ?? ''),
  'POST /signup/confirm': act((db, token) => confirm(db, token, Date.now())),
  'POST /signup/leave': act((db, token, form) => leave(db, token, String(form.get('list')))),
};

export default {
  fetch: (request, env) => {
    const route = ROUTES[`${request.method} ${new URL(request.url).pathname}`];
    return route ? route(request, env) : notFound(reader(queryOf(request).get('lang')));
  },
};
