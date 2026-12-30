// Puts a proved circuit on a page:
//   const scene = mount(element, 'verdict', { t });   draws it, with its switches
//   scene.play();                                     runs it from the first frame
// Options: t (translate), labels (rename the switches), say(x, lit) (the sentence below it).
import { SCENES } from './scenes.js';
import { draw, framesOf } from './draw.js';

export const EVIDENCE = [['Shown', '10'], ['Ruled out', '01'], ['Disputed', '11'], ['Unknown', '00']];
const BEAT = 450;
const still = globalThis.matchMedia?.('(prefers-reduced-motion: reduce)');
const plain = (key, values = {}) => key.replace(/^\w+\|/, '').replace(/\{(\w+)\}/g, (_, name) => values[name]);

const control = ({ kind, cells, names }, label, x, t) => {
  const now = cells.map(i => x[i]).join('');
  if (kind === 'toggle') return `<label><input type="checkbox"${now === '1' ? ' checked' : ''}><span>${t(label)}</span></label>`;
  const choices = kind === 'evidence' ? EVIDENCE : names.map((name, k) => [name, names.map((_, j) => +(j === k)).join('')]);
  return `<label><span>${t(label)}</span><select>${choices.map(([name, value]) =>
    `<option value="${value}"${value === now ? ' selected' : ''}>${t(name)}</option>`).join('')}</select></label>`;
};

export const mount = (host, id, { t = plain, labels, say } = {}) => {
  const scene = SCENES[id];
  if (!scene) throw Error(`No circuit called ${id}`);
  const names = labels ?? scene.groups.map(g => g.label);
  let x = scene.start, timer;
  host.innerHTML = `<div class="switches">${scene.groups.map((group, g) => control(group, names[g], x, t)).join('')}</div>`
    + `<svg viewBox="0 0 ${scene.size.join(' ')}" aria-hidden="true"></svg>`
    + `<button class="chip" type="button">${t('Play')}</button><p aria-live="polite"></p>`;
  const [switches, svg, button, line] = host.children;
  svg.innerHTML = draw(scene, framesOf(scene, x).at(-1), t, names);
  // Changing the drawing in place lets the stylesheet ease from frame to frame.
  const show = frame => {
    const next = svg.cloneNode();
    next.innerHTML = draw(scene, frame, t, names);
    const now = next.querySelectorAll('*');
    svg.querySelectorAll('*').forEach((old, i) => {
      if (now[i].hasAttribute('class')) old.setAttribute('class', now[i].getAttribute('class'));
      if (old.localName === 'text') old.textContent = now[i].textContent;
    });
  };
  const settle = () => {
    const last = framesOf(scene, x).at(-1);
    const lit = scene.lamps.flatMap(([name, i], k) => (last[i] === '1' ? [{ name, label: t(scene.lampLabels[k]) }] : []));
    line.textContent = say ? say(x, lit) : lit.map(l => l.label).join(', ') || t(scene.offLabels?.[0] ?? 'None');
  };
  const play = () => {
    clearTimeout(timer);
    const frames = framesOf(scene, x);
    const next = n => { show(frames[n]); if (n + 1 < frames.length) timer = setTimeout(next, BEAT, n + 1); };
    next(still?.matches ? frames.length - 1 : 0);
  };
  switches.addEventListener('change', () => {
    const controls = [...switches.querySelectorAll('input,select')];
    const set = [...x];
    scene.groups.forEach(({ kind, cells }, g) => {
      const value = kind === 'toggle' ? `${+controls[g].checked}` : controls[g].value;
      cells.forEach((i, k) => { set[i] = value[k]; });
    });
    x = set.join('');
    settle();
    play();
  });
  button.addEventListener('click', play);
  settle();
  return { play, get setting() { return x; } };
};
