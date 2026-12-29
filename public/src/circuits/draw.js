// Runs and draws a proved circuit. A frame is a string with one mark per cell:
// '1' on, '0' off, '.' nothing has reached it yet (ContextCircuits.lean: frame, frameText).

// Every part reads the frame before, and waits until all its inputs show.
const step = (net, x, before) => net.map(([kind, ...from]) => {
  if (kind === 'in') return x[from[0]];
  const read = from.map(i => before[i]);
  if (read.includes('.')) return '.';
  return +(kind === 'not' ? read[0] === '0' : kind === 'and' ? !read.includes('0') : read.includes('1'));
}).join('');
export const framesOf = ({ net, steps }, x) =>
  Array.from({ length: steps }).reduce(frames => [...frames, step(net, x, frames.at(-1))], ['.'.repeat(net.length)]);

// Parts ------------------------------------------------------------------------
const PITCH = 14, LAMP = 11;
const WIDTH = { in: 0, not: 26, and: 42, or: 44 };
const SHAPE = {
  not: (x, y) => `<path class="gate" d="M${x} ${y - 10}l18 10l-18 10z"/><circle class="gate" cx="${x + 22}" cy="${y}" r="4"/>`,
  and: (x, y, h, on) => `<path class="gate${on}" d="M${x} ${y - h / 2}h20a22 ${h / 2} 0 0 1 0 ${h}h-20z"/>`,
  or: (x, y, h, on) => `<path class="gate${on}" d="M${x} ${y - h / 2}q12 ${h / 2} 0 ${h}q30 0 44 ${-h / 2}q-14 ${-h / 2} -44 ${-h / 2}z"/>`,
};
const sources = ([kind, ...from]) => (kind === 'in' ? [] : from.map(Number));

// Wires ------------------------------------------------------------------------
// A wire leaves its source level, turns once in the gap before each column it feeds,
// and shares no line with another wire. So wires only ever meet at a crossing.
const route = ({ net, at, columns, lamps, lampX, lampY, clear, ports = {}, shift = {} }) => {
  const depth = [];
  net.forEach((cell, i) => { depth[i] = shift[i] ?? Math.max(-1, ...sources(cell).map(j => depth[j])) + 1; });
  const parts = net.map(([kind], i) => ({ kind, x: columns[depth[i]], y: at[i], inputs: ports[i] ?? sources(net[i]) }));
  const pins = parts.flatMap(({ kind, x, y, inputs }, i) => inputs.map((from, k) =>
    ({ from, column: depth[i], x: kind === 'or' ? x + 6 : x, y: y + (k - (inputs.length - 1) / 2) * PITCH })));
  pins.push(...lamps.map(([, from], k) => ({ from, column: columns.length, x: lampX - LAMP, y: lampY[k] })));

  const turns = {}; // turns[column][from] = x of the wire's turn there
  for (let c = 1; c <= columns.length; c++) {
    const turning = [...new Set(pins.filter(p => p.column === c && p.y !== at[p.from]).map(p => p.from))];
    const span = i => { const ys = pins.filter(p => p.column === c && p.from === i).map(p => p.y); return [Math.min(at[i], ...ys), Math.max(at[i], ...ys)]; };
    // How often two wires cross if a turns to the left of b.
    const crossings = (a, b) => (within(at[b], span(a)) ? 1 : 0)
      + pins.filter(p => p.column === c && p.from === a && within(p.y, span(b))).length;
    const within = (y, [low, high]) => y > low && y < high;
    for (let pass = 0; pass < turning.length; pass++) for (let i = 1; i < turning.length; i++) {
      const [a, b] = [turning[i - 1], turning[i]];
      if (crossings(b, a) < crossings(a, b)) [turning[i - 1], turning[i]] = [b, a];
    }
    const left = c === 1 ? clear : Math.max(...parts.filter((_, i) => depth[i] === c - 1).map(p => p.x + WIDTH[p.kind]));
    const right = c < columns.length ? columns[c] : lampX - LAMP;
    turns[c] = Object.fromEntries(turning.map((from, i) => [from, left + (right - left) * (i + 1) / (turning.length + 1)]));
  }
  const round = n => Math.round(n * 10) / 10;
  const wires = parts.map(({ kind, x, y }, i) => {
    const own = pins.filter(p => p.from === i);
    const ends = own.map(p => (p.y === y ? p.x : turns[p.column][i]));
    const d = [`M${x + WIDTH[kind]} ${y}H${round(Math.max(...ends))}`];
    const dots = [];
    for (const c of new Set(own.filter(p => p.y !== y).map(p => p.column))) {
      const turn = round(turns[c][i]), here = own.filter(p => p.column === c && p.y !== y);
      const [up, down] = [here.filter(p => p.y < y), here.filter(p => p.y > y)];
      for (const side of [up, down]) if (side.length) d.push(`M${turn} ${y}V${side.reduce((far, p) => (Math.abs(p.y - y) > Math.abs(far - y) ? p.y : far), y)}`);
      d.push(...here.map(p => `M${turn} ${p.y}H${p.x}`));
      const far = side => Math.max(...side.map(p => Math.abs(p.y - y)));
      if ((up.length && down.length) || turn < round(Math.max(...ends))) dots.push([turn, y]);
      for (const side of [up, down]) dots.push(...side.filter(p => Math.abs(p.y - y) < far(side)).map(p => [turn, p.y]));
    }
    return { d: d.join(''), dots };
  });
  return { parts, wires };
};
const routes = new Map();
const routed = scene => routes.get(scene.id) ?? routes.set(scene.id, route(scene)).get(scene.id);

// Drawing ----------------------------------------------------------------------
const MARK = { 1: ' on', 0: '', '.': ' wait' };
const text = (x, y, label, extra = '') => `<text x="${x}" y="${y}"${extra}>${label}</text>`;

// `labels` renames the groups of switches, so one circuit can serve several rules.
// The elements are the same in every frame; only classes and words change.
export const draw = (scene, frame, t = key => key.replace(/^\w+\|/, ''), labels = scene.groups.map(g => g.label)) => {
  const { parts, wires } = routed(scene);
  const mark = i => MARK[frame[i]];
  // Each wire clears a gap in the wires it passes over. Only a dot joins.
  return wires.map(({ d }, i) => `<path class="casing" d="${d}"/><path class="wire${mark(i)}${i === scene.presumed ? ' presumed' : ''}" d="${d}"/>`).join('')
    + wires.flatMap(({ dots }, i) => dots.map(([x, y]) => `<circle class="dot${mark(i)}" cx="${x}" cy="${y}" r="5"/>`)).join('')
    + parts.map(({ kind, x, y, inputs }, i) => SHAPE[kind]?.(x, y, Math.max(36, (inputs.length - 1) * PITCH + 18), mark(i)) ?? '').join('')
    + scene.groups.map(({ cells, names, below }, g) => (names.length
      ? text(12, Math.min(...cells.map(i => scene.at[i])) - 24, t(labels[g])) + cells.map((i, k) => text(12, scene.at[i] - 5, t(names[k]), ' class="small"')).join('')
      : text(12, scene.at[cells[0]] + (below ? 20 : -7), t(labels[g])))).join('')
    + (scene.presumed ? text(parts[scene.presumed].x, scene.at[scene.presumed] + 36, t('by maxim 11'), ' class="small"') : '')
    + scene.lamps.map(([, i], k) => {
      const y = scene.lampY[k], label = scene.offLabels && frame[i] !== '1' ? (frame[i] === '0' ? scene.offLabels[k] : '') : scene.lampLabels[k];
      return `<circle class="lamp${mark(i)}" cx="${scene.lampX}" cy="${y}" r="${LAMP}"/>`
        + (scene.offLabels ? text(scene.lampX, y + 36, label && t(label), ' text-anchor="middle"') : text(scene.lampX + 19, y + 6, t(label)));
    }).join('');
};
