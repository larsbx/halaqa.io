import { ACTS, EVENTS, after, resolve } from './message.js';
import { paintSky, paintSpheres } from './dither.js';

const $ = id => document.getElementById(id);
const repeat = (n, html) => Array.from({ length: n }, (_, i) => html(i)).join('');

// Message --------------------------------------------------------------------
const options = (type, items) => items.map(({ id, label }, i) =>
  `<li><label><input type="${type}" name="${type}" id="${id}"${type === 'radio' && !i ? ' checked' : ''}><span>${label}</span></label></li>`).join('');
const rows = entries => entries.map(([term, text]) => `<div><dt>${term}</dt><dd>${text}</dd></div>`).join('');
$('acts').innerHTML = options('radio', ACTS);
$('events').innerHTML = options('checkbox', EVENTS);
const picked = id => [...$(id).querySelectorAll('input:checked')].map(i => i.id);

const renderMessage = () => {
  const [act] = picked('acts');
  const events = new Set(picked('events'));
  const message = after(events);
  const { kind, stamp, why } = resolve(message, act);
  const claims = message.qualifiers.filter(q => q.act === act);

  $('content').textContent = message.content;
  $('trail').innerHTML = rows([
    ['Who', `Agent A (signature ${message.authentic ? 'matches' : 'does not match'})`],
    ['When', message.when],
    ['Where', message.where],
    ['How', [...message.hops.map(h => h.from + (h.signed ? '' : ' (unsigned)')), 'your agent'].join(' → ')],
  ]);
  $('stamp').dataset.kind = kind;
  $('stamp').textContent = stamp;
  $('explain').textContent = why;
  $('basis').innerHTML = rows(claims.length
    ? claims.map(q => [q.value, `says ${q.issuer}${q.recognised ? '' : ' (not recognised)'}${q.current ? '' : ' (expired)'}`])
    : [['Qualifiers', 'none for this act']]);
  $('reset').disabled = act === ACTS[0].id && events.size === 0;
};
for (const id of ['acts', 'events']) $(id).addEventListener('change', renderMessage);
$('reset').addEventListener('click', () => {
  for (const id of ['acts', 'events']) $(id).querySelectorAll('input').forEach(i => { i.checked = i.id === ACTS[0].id; });
  renderMessage();
});
renderMessage();

// Test cases -----------------------------------------------------------------
$('cases').innerHTML = repeat(74, i => `<i${i < 8 ? ' class="ok"' : ''}></i>`);

// Exact bytes ----------------------------------------------------------------
const sha256 = async text => {
  const bytes = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text));
  return [...new Uint8Array(bytes)].map(b => b.toString(16).padStart(2, '0')).join('');
};
const message = $('message');
const renderDigest = async () => {
  const text = message.value;
  const [original, current] = await Promise.all([message.defaultValue, text].map(sha256));
  if (text !== message.value) return; // a newer edit is already being hashed
  const changed = [...current].filter((c, i) => c !== original[i]).length;
  $('digest-state').textContent = changed ? `${changed} of 64 digits changed` : 'Fingerprint of the original';
  $('digest').innerHTML = [...current].map((c, i) => `<span${c === original[i] ? '' : ' class="changed"'}>${c}</span>`).join('');
};
if (globalThis.crypto?.subtle) {
  message.addEventListener('input', renderDigest);
  renderDigest();
} else {
  $('digest-state').textContent = 'Fingerprints need a secure (HTTPS) connection.';
}

// Signup ---------------------------------------------------------------------
$('signup').addEventListener('submit', async event => {
  event.preventDefault();
  const form = event.currentTarget;
  const button = form.querySelector('button');
  const show = (message, failed) => {
    $('signup-status').textContent = message;
    $('signup-status').toggleAttribute('data-failed', failed);
  };
  button.disabled = true;
  try {
    const response = await fetch(form.action, { method: 'POST', body: new FormData(form), headers: { accept: 'application/json' } });
    show((await response.json()).message, !response.ok);
    if (response.ok) form.reset();
  } catch {
    show('Something went wrong and you haven’t been signed up. Please try again.', true);
  } finally {
    button.disabled = false;
  }
});

// Circle: each round, every peer that has the message passes it to the next ----
$('members').innerHTML = repeat(8, i => {
  const angle = i * Math.PI / 4;
  return `<circle cx="${60 + 44 * Math.sin(angle)}" cy="${60 - 44 * Math.cos(angle)}" r="9"/>`;
});
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');
const HOLDERS = [1, 2, 4, 8];
const renderRound = round => [...$('members').children].forEach((c, i) => c.classList.toggle('holding', i < HOLDERS[round % HOLDERS.length]));
let round = 1;
renderRound(round);
setInterval(() => {
  if (!reducedMotion.matches && !document.hidden) renderRound(++round);
}, 900);

// Backdrops ------------------------------------------------------------------
const backdrops = new Map([
  [$('sky'), paintSky],
  [$('spheres'), canvas => paintSpheres(canvas, [[0.97, 0.38, 0.3], [0.02, 0.98, 0.34], [0.6, 1.08, 0.26]])],
]);
const observer = new ResizeObserver(entries => entries.forEach(({ target }) => backdrops.get(target)(target)));
backdrops.forEach((_, canvas) => observer.observe(canvas));
