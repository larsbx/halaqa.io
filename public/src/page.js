import { CHECKS, proposalBreaking, resolve } from './gate.js';
import { paintSky, paintSpheres } from './dither.js';

const $ = id => document.getElementById(id);
const repeat = (n, html) => Array.from({ length: n }, (_, i) => html(i)).join('');

// Gate -----------------------------------------------------------------------
$('checks').innerHTML = CHECKS.map(({ reason, label }) =>
  `<li><label><input type="checkbox" id="${reason}" checked><span>${label}</span><span></span></label></li>`).join('');
const inputs = [...$('checks').querySelectorAll('input')];
const STATE_LABEL = { held: 'ok', refused: 'refused', skipped: 'skipped' };

const renderGate = () => {
  const broken = new Set(inputs.filter(i => !i.checked).map(i => i.id));
  const card = resolve(proposalBreaking(broken));
  const failedAt = CHECKS.findIndex(c => c.reason === card.reason);

  inputs.forEach(({ parentElement: row }, i) => {
    row.dataset.state = failedAt < 0 || i < failedAt ? 'held' : i === failedAt ? 'refused' : 'skipped';
    row.lastElementChild.textContent = STATE_LABEL[row.dataset.state];
  });
  $('stamp').dataset.kind = card.kind;
  $('stamp').textContent = card.kind === 'admitted' ? 'Admitted' : 'Refused';
  $('explain').textContent = failedAt < 0
    ? `All ${CHECKS.length} facts hold. A certificate can be issued.`
    : `Fact ${failedAt + 1} of ${CHECKS.length} does not hold, so no certificate is issued.`;
  $('card').textContent = JSON.stringify(card, null, 2);
  $('reset').disabled = broken.size === 0;
};
$('checks').addEventListener('change', renderGate);
$('reset').addEventListener('click', () => {
  inputs.forEach(i => { i.checked = true; });
  renderGate();
});
renderGate();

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

// Circle ---------------------------------------------------------------------
$('members').innerHTML = repeat(8, i => {
  const angle = i * Math.PI / 4;
  return `<circle cx="${60 + 44 * Math.sin(angle)}" cy="${60 - 44 * Math.cos(angle)}" r="9"${i ? '' : ' class="speaking"'}/>`;
});
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');
let speaker = 0;
setInterval(() => {
  if (reducedMotion.matches || document.hidden) return;
  speaker = (speaker + 1) % 8;
  [...$('members').children].forEach((c, i) => c.classList.toggle('speaking', i === speaker));
}, 900);

// Backdrops ------------------------------------------------------------------
const backdrops = new Map([
  [$('sky'), paintSky],
  [$('spheres'), canvas => paintSpheres(canvas, [[0.97, 0.38, 0.3], [0.02, 0.98, 0.34], [0.6, 1.08, 0.26]])],
]);
const observer = new ResizeObserver(entries => entries.forEach(({ target }) => backdrops.get(target)(target)));
backdrops.forEach((_, canvas) => observer.observe(canvas));
