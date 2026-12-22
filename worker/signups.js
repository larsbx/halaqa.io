// Signup rules over a D1 database. No HTTP and no email in here.

export const LISTS = { waitlist: 'wait list', newsletter: 'newsletter' };
export const RESEND_AFTER_MS = 10 * 60 * 1000;

export const parseSignup = form => {
  const email = String(form.get('email') ?? '').trim().toLowerCase();
  const lists = Object.keys(LISTS).filter(list => form.getAll('list').includes(list));
  if (email.length > 254 || !/^[^\s@<>",;]+@[^\s@<>",;]+\.[^\s@<>",;]+$/.test(email)) return { error: 'Enter a valid email address.' };
  if (!lists.length) return { error: 'Choose the wait list, the newsletter or both.' };
  return { email, lists };
};

// Returns the lists that now await confirmation under `token`. Lists already
// confirmed, or requested within RESEND_AFTER_MS, are left alone: nobody can
// use the form to flood an inbox or alter a confirmed choice.
export const request = async (db, { email, lists }, token, now) => {
  const insert = db.prepare(`
    INSERT INTO signups (email, list, token, requested_at) VALUES (?1, ?2, ?3, ?4)
    ON CONFLICT (email, list) DO UPDATE SET token = ?3, requested_at = ?4
      WHERE confirmed_at IS NULL AND requested_at <= ?5
    RETURNING list`);
  const results = await db.batch(lists.map(list => insert.bind(email, list, token, now, now - RESEND_AFTER_MS)));
  return results.flatMap(r => r.results.map(row => row.list));
};

// After a failed send, let the person try again straight away.
export const allowRetry = (db, token) =>
  db.prepare('UPDATE signups SET requested_at = 0 WHERE token = ? AND confirmed_at IS NULL').bind(token).run();

export const confirm = (db, token, now) =>
  db.prepare('UPDATE signups SET confirmed_at = COALESCE(confirmed_at, ?2) WHERE token = ?1').bind(token, now).run();

export const leave = (db, token, list) =>
  db.prepare('DELETE FROM signups WHERE token = ? AND list = ?').bind(token, list).run();

export const find = async (db, token) =>
  (await db.prepare('SELECT list, confirmed_at FROM signups WHERE token = ? ORDER BY list DESC').bind(token).all()).results;
