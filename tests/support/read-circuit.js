// Reads a circuit back from its picture alone. It knows what a gate, a wire, a crossing and a
// dot look like, and nothing about how the picture was made or what it is meant to say.
const attributes = tag => Object.fromEntries([...tag.matchAll(/([\w-]+)="([^"]*)"/g)].map(m => [m[1], m[2]]));
const near = (a, b) => Math.abs(a - b) < 0.05;
const between = (v, a, b) => v > Math.min(a, b) - 0.05 && v < Math.max(a, b) + 0.05;

// Only M, H and V: every wire is made of level and upright strokes.
const strokes = d => {
  if (!/^(?:M[\d.]+ [\d.]+(?:[HV][\d.]+)+)+$/.test(d)) throw Error(`Not a wire: ${d}`);
  let x, y;
  return [...d.matchAll(/([MHV])([\d.]+)(?: ([\d.]+))?/g)].flatMap(([, op, a, b]) => {
    if (op === 'M') { [x, y] = [+a, +b]; return []; }
    const from = [x, y];
    if (op === 'H') x = +a; else y = +a;
    return [[...from, x, y]];
  });
};
const GATES = [
  ['not', /^M([\d.]+) ([\d.]+)l18 10l-18 10z$/, m => ({ x: +m[1], y: +m[2] + 10, h: 20, out: +m[1] + 26 })],
  ['and', /^M([\d.]+) ([\d.]+)h20a22 [\d.]+ 0 0 1 0 ([\d.]+)h-20z$/, m => ({ x: +m[1], y: +m[2] + m[3] / 2, h: +m[3], out: +m[1] + 42 })],
  ['or', /^M([\d.]+) ([\d.]+)q12 [\d.]+ 0 ([\d.]+)q30 0 44 -[\d.]+q-14 -[\d.]+ -44 -[\d.]+z$/, m => ({ x: +m[1], y: +m[2] + m[3] / 2, h: +m[3], out: +m[1] + 44 })],
];
const LEVEL = c => (/ on\b/.test(c) ? '1' : / wait\b/.test(c) ? '.' : '0');

export const readCircuit = svg => {
  const tags = [...svg.matchAll(/<(path|circle)\b[^>]*>/g)].map(m => ({ tag: m[1], ...attributes(m[0]) }));
  const of = name => tags.filter(t => t.class.split(' ')[0] === name);
  const lines = of('wire').flatMap((w, wire) => strokes(w.d).map(s => ({ s, wire, level: LEVEL(w.class) })));
  const dots = of('dot').map(d => ({ x: +d.cx, y: +d.cy, level: LEVEL(d.class) }));
  const bubbles = of('gate').filter(t => t.tag === 'circle');
  const gates = of('gate').filter(t => t.tag === 'path').map(t => {
    for (const [kind, shape, read] of GATES) { const m = t.d.match(shape); if (m) return { kind, level: LEVEL(t.class), ...read(m) }; }
    throw Error(`Not a gate: ${t.d}`);
  });
  const lamps = of('lamp').map(l => ({ x: l.cx - l.r, y: +l.cy, level: LEVEL(l.class) }));

  // Two strokes join where an end of one lies on the other, or where a dot covers both.
  const on = ([a, b, c, d], x, y) => between(x, a, c) && between(y, b, d);
  const joined = (p, q) => [[p, q], [q, p]].some(([[a, b, c, d], other]) => on(other, a, b) || on(other, c, d))
    || dots.some(({ x, y }) => on(p, x, y) && on(q, x, y));
  const group = lines.map((_, i) => i);
  const root = i => (group[i] === i ? i : root(group[i]));
  lines.forEach(({ s }, i) => lines.slice(0, i).forEach((l, j) => { if (joined(s, l.s)) group[root(i)] = root(j); }));

  const nets = [...new Set(lines.map((_, i) => root(i)))].map(r => {
    const own = lines.filter((_, i) => root(i) === r);
    if (new Set(own.map(l => l.wire)).size > 1) throw Error('Two wires touch');
    // Strokes this close but not joined would look joined.
    for (const { s: [a, b, c, d] } of own) for (const { s: [e, f, g, h] } of lines.filter((_, i) => root(i) !== r)) {
      const level = near(b, d) && near(f, h) && Math.abs(b - f) < 4 && Math.max(Math.min(a, c), Math.min(e, g)) < Math.min(Math.max(a, c), Math.max(e, g));
      const upright = near(a, c) && near(e, g) && Math.abs(a - e) < 4 && Math.max(Math.min(b, d), Math.min(f, h)) < Math.min(Math.max(b, d), Math.max(f, h));
      if (level || upright) throw Error('Two wires run too close to tell apart');
    }
    // Three strokes meeting need a dot, so that no join has to be guessed.
    const points = own.flatMap(({ s: [a, b, c, d] }) => [[a, b], [c, d]]);
    for (const [x, y] of points) {
      const ways = new Set(own.flatMap(({ s: [a, b, c, d] }) => (!on([a, b, c, d], x, y) ? [] : near(b, d)
        ? [Math.min(a, c) < x - 0.05 && 'W', Math.max(a, c) > x + 0.05 && 'E'] : [Math.min(b, d) < y - 0.05 && 'N', Math.max(b, d) > y + 0.05 && 'S'])).filter(Boolean));
      if (ways.size > 2 && !dots.some(p => near(p.x, x) && near(p.y, y))) throw Error('A join has no dot');
    }
    for (const p of dots) if (own.some(l => on(l.s, p.x, p.y)) && p.level !== own[0].level) throw Error('A dot disagrees with its wire');
    return { level: own[0].level, points, lines: own.map(l => l.s) };
  });

  for (const net of nets) for (const [a, b, c, d] of net.lines) for (const g of gates) {
    if (Math.max(a, c) > g.x + 7 && Math.min(a, c) < g.out - 1 && Math.max(b, d) > g.y - g.h / 2 && Math.min(b, d) < g.y + g.h / 2) throw Error('A wire runs through a gate');
  }
  gates.forEach((g, i) => gates.slice(0, i).forEach(o => {
    if (g.x < o.out && o.x < g.out && Math.abs(g.y - o.y) < (g.h + o.h) / 2) throw Error('Two gates overlap');
  }));

  const driver = net => {
    const from = gates.filter(g => net.points.some(([x, y]) => near(x, g.out) && near(y, g.y)));
    if (from.length > 1) throw Error('Two gates drive one wire');
    return from[0];
  };
  const inputsOf = g => nets.filter(net => net.points.some(([x, y]) => between(x, g.x, g.x + 7) && Math.abs(y - g.y) < g.h / 2));
  if (bubbles.length !== gates.filter(g => g.kind === 'not').length) throw Error('A bubble without its inverter');

  // What each net computes, written out from the switches (named by height) up.
  const formula = net => {
    const gate = driver(net);
    if (!gate) return `y${Math.min(...net.points.filter(p => near(p[0], 12)).map(p => p[1]))}`;
    if (gate.level !== net.level && gate.kind !== 'not') throw Error('A gate disagrees with its wire');
    return `${gate.kind}(${inputsOf(gate).map(formula).sort()})`;
  };
  return {
    lamps: lamps.map(l => {
      const [net, ...more] = nets.filter(n => n.points.some(([x, y]) => near(x, l.x) && near(y, l.y)));
      if (!net || more.length) throw Error('A lamp needs one wire');
      if (net.level !== l.level) throw Error('A lamp disagrees with its wire');
      return formula(net);
    }),
    levels: Object.fromEntries(nets.map(n => [formula(n), n.level])),
    gates: gates.length,
  };
};
