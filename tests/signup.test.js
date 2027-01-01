import test from 'node:test';
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';
import { readFileSync } from 'node:fs';
import worker from '../worker/index.js';
import { RESEND_AFTER_MS, request as requestSignup } from '../worker/signups.js';

const schema = readFileSync(new URL('../migrations/0001_signups.sql', import.meta.url), 'utf8');

// The slice of the D1 API the Worker uses, over in-memory SQLite.
const d1 = () => {
  const db = new DatabaseSync(':memory:');
  db.exec(schema);
  const statement = (sql, args = []) => ({
    bind: (...next) => statement(sql, next),
    all: async () => ({ results: db.prepare(sql).all(...args) }),
    run: async () => ({ results: db.prepare(sql).all(...args) }),
  });
  return { prepare: sql => statement(sql), batch: list => Promise.all(list.map(s => s.all())), rows: () => db.prepare('SELECT * FROM signups ORDER BY email, list').all() };
};

const setup = ({ allowed = true, email = true, fails = false } = {}) => {
  const sent = [];
  const state = { fails };
  const env = {
    DB: d1(), FROM: 'hello@halaqa.io', LIMIT: { limit: async () => ({ success: allowed }) },
    ...(email && { EMAIL: { send: async m => { if (state.fails) throw new Error('down'); sent.push(m); } } }),
  };
  const post = (path, fields, headers = { accept: 'application/json' }) =>
    worker.fetch(new Request(`https://halaqa.io${path}`, { method: 'POST', headers, body: new URLSearchParams(fields) }), env);
  const join = (address, lists, extra = []) => post('/api/signup', [['email', address], ...lists.map(l => ['list', l]), ...extra]);
  const open = token => worker.fetch(new Request(`https://halaqa.io/signup/manage?token=${token}`), env);
  return { env, sent, state, post, join, open, token: () => sent.at(-1).text.match(/token=([\w-]+)/)[1] };
};

test('join → open link → confirm: only the button confirms', async () => {
  const { env, sent, join, open, post, token } = setup();
  assert.equal((await join(' Ada@Example.com ', ['waitlist', 'newsletter'])).status, 200);
  assert.equal(sent[0].to, 'ada@example.com');
  await open(token());
  assert.ok(env.DB.rows().every(r => r.confirmed_at === null));
  assert.equal((await post('/signup/confirm', { token: token() })).status, 303);
  assert.ok(env.DB.rows().every(r => r.confirmed_at > 0));
});

test('the lists are independent: leaving one keeps the other', async () => {
  const { env, join, post, token } = setup();
  await join('a@b.co', ['waitlist', 'newsletter']);
  await post('/signup/confirm', { token: token() });
  await post('/signup/leave', { token: token(), list: 'newsletter' });
  assert.deepEqual(env.DB.rows().map(r => r.list), ['waitlist']);
});

test('a confirmed choice is untouched by a new request, and the reply does not reveal it', async () => {
  const { env, sent, join, post, token } = setup();
  const first = await (await join('a@b.co', ['waitlist'])).json();
  await post('/signup/confirm', { token: token() });
  const before = env.DB.rows();
  assert.deepEqual(await (await join('a@b.co', ['waitlist'])).json(), first);
  assert.deepEqual(env.DB.rows(), before);
  assert.equal(sent.length, 1);
  await join('a@b.co', ['newsletter']);
  assert.match(sent[1].text, /the Halaqa newsletter\./);
});

test('one confirmation email per cooldown, then a fresh link', async () => {
  const db = d1();
  const entry = { email: 'a@b.co', lists: ['waitlist'] };
  const at = (now, token) => requestSignup(db, entry, token, now);
  assert.deepEqual(await at(0, 't1'), ['waitlist']);
  assert.deepEqual(await at(RESEND_AFTER_MS - 1, 't2'), []);
  assert.deepEqual(await at(RESEND_AFTER_MS, 't3'), ['waitlist']);
  assert.equal(db.rows()[0].token, 't3');
});

test('a failed send is reported and can be retried at once', async () => {
  const { sent, state, join } = setup({ fails: true });
  assert.equal((await join('a@b.co', ['waitlist'])).status, 502);
  state.fails = false;
  assert.equal((await join('a@b.co', ['waitlist'])).status, 200);
  assert.equal(sent.length, 1);
});

test('nothing is stored for invalid, throttled or bot submissions', async () => {
  const { env, sent, join } = setup();
  assert.equal((await join('nope', ['waitlist'])).status, 400);
  assert.equal((await join('a@b.co', [])).status, 400);
  assert.equal((await join('a@b.co', ['other'])).status, 400);
  assert.equal((await join('a@b.co', ['waitlist'], [['website', 'spam']])).status, 200);
  const throttled = setup({ allowed: false });
  assert.equal((await throttled.join('a@b.co', ['waitlist'])).status, 429);
  assert.deepEqual([env.DB.rows(), sent, throttled.env.DB.rows()], [[], [], []]);
});

test('before email is enabled, signups are kept unconfirmed and the reply says so', async () => {
  const { env, join } = setup({ email: false });
  assert.match((await (await join('a@b.co', ['newsletter'])).json()).message, /^Saved/);
  assert.equal(env.DB.rows()[0].confirmed_at, null);
});

test('works without JavaScript; bad tokens are escaped and unknown paths are 404', async () => {
  const { post, open, env } = setup();
  const html = await post('/api/signup', { email: 'a@b.co', list: 'waitlist' }, {});
  assert.match(html.headers.get('content-type'), /text\/html/);
  assert.equal((await open('%22%3E%3Cscript%3E')).status, 404);
  assert.equal((await worker.fetch(new Request('https://halaqa.io/x'), env)).status, 404);
});

test('the chosen language follows a signup from the form to the email, the page and back', async () => {
  const { sent, join, open, post, token } = setup();
  const lang = ['lang', 'ar'];
  const arabic = /\p{sc=Arab}/u;
  assert.match((await (await join('a@b.co', ['waitlist'], [lang])).json()).message, arabic);
  assert.match((await (await join('nope', ['waitlist'], [lang])).json()).message, arabic);
  assert.match(sent[0].subject, arabic);
  assert.match(sent[0].text, /token=[\w-]+&lang=ar\n/);
  const html = await (await open(`${token()}&lang=ar`)).text();
  assert.match(html, /<html lang="ar" dir="rtl">/);
  assert.match(html, /name="lang" value="ar"/);
  assert.match(html, /href="\/\?lang=ar"/);
  const after = await post('/signup/confirm', { token: token(), lang: 'ar' });
  assert.match(after.headers.get('location'), /&lang=ar$/);
});

test('an unknown language is English, and is never echoed', async () => {
  const { sent, join, open, token } = setup();
  await join('a@b.co', ['waitlist'], [['lang', '"><script>']]);
  assert.match(sent[0].subject, /^Confirm/);
  const html = await (await open(`${token()}&lang=%22%3E%3Cscript%3E`)).text();
  assert.match(html, /<html lang="en" dir="ltr">/);
  assert.doesNotMatch(html, /<script/);
});

test('a copy of the site on any host signs up through the one Worker', async () => {
  const read = path => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');
  const action = new URL(read('public/index.html').match(/id="signup"[^>]*action="([^"]+)"/)[1]);
  assert.equal(action.protocol, 'https:');
  assert.equal(action.pathname, '/api/signup');
  for (const directive of ['connect-src', 'form-action']) {
    const sources = read('public/_headers').match(new RegExp(`${directive} ([^;\\n]+)`))[1].split(' ');
    assert.ok(sources.includes(action.origin), directive);
  }
  assert.match(read('wrangler.jsonc'), /"workers_dev": true/);

  const { env, post } = setup({ email: false });
  const headers = { accept: 'application/json', origin: 'https://elsewhere.example' };
  const lists = [['list', 'waitlist'], ['list', 'newsletter']];
  const saved = await post('/api/signup', [['email', 'a@b.co'], ...lists], headers);
  const refused = await post('/api/signup', [['email', 'nope'], ...lists], headers);
  assert.deepEqual([saved.status, refused.status], [200, 400]);
  for (const reply of [saved, refused]) assert.equal(reply.headers.get('access-control-allow-origin'), '*');
  assert.deepEqual(env.DB.rows().map(r => r.list), ['newsletter', 'waitlist']);
});
