import { ACTS, CONDITIONS, EVENTS, PEERS, after, resolve, taught, verify } from './report.js';
import { EVIDENCE, MEANING, RULES, REASON, WIRES, drawGate, drawPremise, labelOf, openGate, presumed, statusOf } from './circuit.js';
import { paintSky, paintSpheres } from './dither.js';
import { LANGUAGES, direction, known, translatePage, translator } from './i18n.js';

const $ = id => document.getElementById(id);
const repeat = (n, html) => Array.from({ length: n }, (_, i) => html(i)).join('');

// Language and theme ---------------------------------------------------------
const root = document.documentElement;
const wanted = known(root.dataset.want);
const catalogue = wanted === 'en' ? null : await import(`./i18n/${wanted}.js`).then(m => m.default, () => null);
const lang = catalogue ? wanted : 'en';
const t = translator(catalogue ?? {});
const save = (key, value) => { try { localStorage.setItem(key, value); } catch { /* storage is off: applies to this visit */ } };
Object.assign(root, { lang, dir: direction(lang) });
translatePage(document, t);
$('draft').hidden = lang === 'en';
$('signup-lang').value = lang;
delete root.dataset.translating;

$('language').innerHTML = Object.entries(LANGUAGES).map(([id, name]) =>
  `<option value="${id}" lang="${id}"${id === lang ? ' selected' : ''}>${name}</option>`).join('');
$('language').addEventListener('change', ({ target }) => {
  save('lang', target.value);
  const url = new URL(location.href);
  url.searchParams.set('lang', target.value);
  history.replaceState(null, '', url);
  location.reload();
});
$('theme').querySelectorAll('input').forEach(i => { i.checked = i.value === (root.dataset.theme ?? ''); });
$('theme').addEventListener('change', ({ target }) => {
  save('theme', target.value);
  root.dataset.theme = target.value;
});
$('open-settings').hidden = false;

// Circle: a verified report goes from each peer to the next, then rests -----------
$('members').innerHTML = repeat(PEERS, i => {
  const angle = i * 2 * Math.PI / PEERS;
  return `<circle cx="${60 + 44 * Math.sin(angle)}" cy="${60 - 44 * Math.cos(angle)}" r="9"/>`;
});
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');
let ring = { report: null, round: 0 };
const renderRing = next => {
  ring = next;
  const holders = taught(ring.report, ring.round);
  [...$('members').children].forEach((c, i) => c.classList.toggle('holding', i < holders));
  $('taught').textContent = holders ? t('{n} of {total} hold it', { n: holders, total: PEERS }) : t('Not verified, so not taught');
};
setInterval(() => {
  if (!document.hidden && ring.round < PEERS) renderRing({ ...ring, round: reducedMotion.matches ? PEERS : ring.round + 1 });
}, 900);

// Report ---------------------------------------------------------------------
const options = (type, items) => items.map(({ id, label }, i) =>
  `<li><label><input type="${type}" name="${type}" id="${id}"${type === 'radio' && !i ? ' checked' : ''}><span>${t(label)}</span></label></li>`).join('');
const rows = entries => entries.map(([term, text]) => `<div><dt>${term}</dt><dd>${text}</dd></div>`).join('');
$('acts').innerHTML = options('radio', ACTS);
$('events').innerHTML = options('checkbox', EVENTS);
const picked = id => [...$(id).querySelectorAll('input:checked')].map(i => i.id);

const FOUND = { established: t('yes'), refuted: t('no'), unresolved: t('not known') };
const ARROW = direction(lang) === 'rtl' ? ' ← ' : ' → ';
const flag = text => ` (${text})`;
const renderReport = () => {
  const [act] = picked('acts');
  const events = new Set(picked('events'));
  const report = after(events);
  const { kind, stamp, why } = resolve(report, act);
  const claims = report.qualifiers.filter(q => q.act === act);

  $('content').textContent = t(report.content);
  $('trail').innerHTML = rows([
    [t('Who'), report.intact ? t('Agent A (signature matches)') : t('Agent A (signature does not match)')],
    [t('When'), t(report.when)],
    [t('Where'), t(report.where)],
    [t('How'), report.route.map(step => t(step)).join(ARROW)],
  ]);
  $('findings').innerHTML = rows(CONDITIONS.map(c => [t(c.label), report.intact ? FOUND[report.findings[c.id]] : t('not examined')]));
  $('stamp').dataset.kind = kind;
  $('stamp').textContent = t(stamp);
  $('explain').textContent = t(why);
  $('basis').innerHTML = rows(verify(report) ? [[t('Qualifiers'), t('not considered')]] : claims.length
    ? claims.map(q => [t(q.value), t('says {issuer}', { issuer: t(q.issuer) }) + (q.recognised ? '' : flag(t('not recognised'))) + (q.current ? '' : flag(t('expired')))])
    : [[t('Qualifiers'), t('none for this act')], ...(kind === 'default' ? [[t('Source'), t('maxim 6')]] : [])]);
  $('reset').disabled = act === ACTS[0].id && events.size === 0;
};
const restart = () => {
  renderReport();
  renderRing({ report: after(new Set(picked('events'))), round: 0 });
};
$('acts').addEventListener('change', renderReport);
$('events').addEventListener('change', restart);
$('reset').addEventListener('click', () => {
  for (const id of ['acts', 'events']) $(id).querySelectorAll('input').forEach(i => { i.checked = i.id === ACTS[0].id; });
  restart();
});
restart();

// Circuits -------------------------------------------------------------------
$('premise-switches').innerHTML = WIRES.map(({ id, label }) =>
  `<label><input type="checkbox" id="wire-${id}"${id === 'con' ? '' : ' checked'}><span>${t(label)}</span></label>`).join('');
const renderPremise = () => {
  const wires = Object.fromEntries(WIRES.map(({ id }) => [id, $(`wire-${id}`).checked]));
  const kind = statusOf(wires);
  $('premise').innerHTML = drawPremise(wires, t);
  $('premise-state').textContent = t('{status}. {meaning}', { status: t(labelOf(kind)), meaning: t(MEANING[kind]) });
};
$('premise-switches').addEventListener('change', renderPremise);
renderPremise();

const ruleNow = () => RULES.find(r => r.id === $('rule').value);
const renderGate = () => {
  const { inputs, result, note } = ruleNow();
  const evidence = [...$('gate-inputs').querySelectorAll('select')].map(s => s.value);
  const kind = openGate(inputs, evidence);
  $('gate').setAttribute('viewBox', `0 0 460 ${inputs.length * 92 + 12}`);
  $('gate').innerHTML = drawGate(inputs, evidence, t);
  const byDefault = kind === 'permit' && presumed(inputs, evidence).some(Boolean);
  const values = { result: t(result), reason: t(REASON[kind] ?? '').toLocaleLowerCase(lang) };
  const answer = byDefault ? t('{result}: yes, by default. No impediment is reported, so it is presumed absent (maxim 11).', values)
    : kind === 'permit' ? t('{result}: yes.', values)
    : kind === 'deny' ? t('{result}: no.', values)
    : t('{result}: {reason}.', values);
  $('gate-state').textContent = `${answer} ${t(note)}`;
};
const renderRule = () => {
  $('gate-inputs').innerHTML = ruleNow().inputs.map(({ label, impediment }) =>
    `<label><span>${t(label)}</span><select>${EVIDENCE.map(e =>
      `<option value="${e.id}"${e.id === (impediment ? 'none' : 'for') ? ' selected' : ''}>${t(e.label)}</option>`).join('')}</select></label>`).join('');
  renderGate();
};
$('rule').innerHTML = RULES.map(r => `<option value="${r.id}">${t(r.label)}</option>`).join('');
$('rule').addEventListener('change', renderRule);
$('gate-inputs').addEventListener('change', renderGate);
renderRule();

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
  $('digest-state').textContent = changed ? t('{n} of 64 digits changed', { n: changed }) : t('Fingerprint of the original');
  $('digest').innerHTML = [...current].map((c, i) => `<span${c === original[i] ? '' : ' class="changed"'}>${c}</span>`).join('');
};
if (globalThis.crypto?.subtle) {
  message.addEventListener('input', renderDigest);
  renderDigest();
} else {
  $('digest-state').textContent = t('Fingerprints need a secure (HTTPS) connection.');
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
    show(t('Something went wrong and you haven’t been signed up. Please try again.'), true);
  } finally {
    button.disabled = false;
  }
});

// Backdrops ------------------------------------------------------------------
const backdrops = new Map([
  [$('sky'), paintSky],
  [$('spheres'), canvas => paintSpheres(canvas, [[0.97, 0.38, 0.3], [0.02, 0.98, 0.34], [0.6, 1.08, 0.26]])],
]);
const observer = new ResizeObserver(entries => entries.forEach(({ target }) => backdrops.get(target)(target)));
backdrops.forEach((_, canvas) => observer.observe(canvas));
