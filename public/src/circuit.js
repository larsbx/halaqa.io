// The decision circuit. Its laws are stated and proved in Lean (ContextAlgebra: circuit_correct, gate_open_with_defaults).
import { translator } from './i18n.js';

export const WIRES = [
  { id: 'scope', label: 'Scope' },
  { id: 'pro', label: 'For' },
  { id: 'con', label: 'Against' },
];
const yes = wire => ({ wire, want: true });
const no = wire => ({ wire, want: false });

// One AND gate per status. The drawing and the logic both read this table.
export const DECODER = [
  { kind: 'permit', label: 'Permit', taps: [yes('scope'), yes('pro'), no('con')] },
  { kind: 'deny', label: 'Deny', taps: [yes('scope'), no('pro'), yes('con')] },
  { kind: 'conflict', label: 'Conflict', taps: [yes('scope'), yes('pro'), yes('con')] },
  { kind: 'unresolved', label: 'Unresolved', taps: [yes('scope'), no('pro'), no('con')] },
  { kind: 'out_of_scope', label: 'Out of scope', taps: [no('scope')] },
];
export const labelOf = kind => DECODER.find(d => d.kind === kind).label;
export const decode = wires => DECODER.map(d => ({ ...d, on: d.taps.every(t => wires[t.wire] === t.want) }));
export const statusOf = wires => decode(wires).find(d => d.on).kind;

const WORST_FIRST = ['out_of_scope', 'deny', 'conflict', 'unresolved'];
export const resolve = statuses => statuses.length
  ? WORST_FIRST.find(s => statuses.includes(s)) ?? 'permit'
  : 'out_of_scope';

export const EVIDENCE = [
  { id: 'for', label: 'Shown', pro: true, con: false },
  { id: 'against', label: 'Ruled out', pro: false, con: true },
  { id: 'both', label: 'Disputed', pro: true, con: true },
  { id: 'none', label: 'Unknown', pro: false, con: false },
];
const need = label => ({ label, impediment: false });
const impediment = label => ({ label, impediment: true });
export const RULES = [
  { id: 'agent', label: 'Halaqa: may this agent act?', result: 'May act',
    inputs: [need('Signature matches'), need('Act is delegated'), impediment('Since revoked')],
    note: 'A sample of the checks Halaqa would make before an agent acts.' },
  { id: 'q8', label: 'Maxim 8: conditions and impediments', result: 'Rule applies',
    inputs: [need('Condition'), need('Pillar'), impediment('Impediment')],
    note: 'A ruling holds only when its conditions and pillars are present and its impediments absent.' },
  { id: 'q12', label: 'Maxim 12: mutual consent', result: 'Consent is met',
    inputs: [need('First agrees'), need('Second agrees')],
    note: 'Contracts of exchange need the consent of both sides.' },
  { id: 'q17', label: 'Maxim 17: acting too early', result: 'Claim stands',
    inputs: [need('Entitled'), impediment('Took it early')],
    note: 'Whoever hastens a thing before its time is punished by losing it.' },
];
// An impediment is a premise with its two evidence wires crossed. If nobody has
// reported one, maxim 11 presumes it absent: what was remains as it was.
export const presumed = (inputs, evidence) => inputs.map(({ impediment }, i) => impediment && evidence[i] === 'none');
const wiresOf = ({ impediment }, id) => {
  const { pro, con } = EVIDENCE.find(e => e.id === (impediment && id === 'none' ? 'against' : id));
  return impediment ? { scope: true, pro: con, con: pro } : { scope: true, pro, con };
};
export const openGate = (inputs, evidence) => resolve(inputs.map((input, i) => statusOf(wiresOf(input, evidence[i]))));

// Why a rule's gate is shut. Open means only that the rule applies, not that an act is permitted.
export const REASON = { deny: 'Not met', conflict: 'Disputed', unresolved: 'Unknown', out_of_scope: 'Out of scope' };

export const MEANING = {
  permit: 'There is support and nothing against. This premise holds.',
  deny: 'There is only evidence against. This premise fails.',
  conflict: 'There is evidence on both sides. Someone has to settle it.',
  unresolved: 'There is no evidence either way. Ask before you act.',
  out_of_scope: 'The question doesn’t apply here, whatever the evidence says.',
};

// Drawing --------------------------------------------------------------------
const wire = (on, d, presumed = false) => `<path class="wire${on ? ' on' : ''}${presumed ? ' presumed' : ''}" d="${d}"/>`;
const dot = (on, x, y) => `<circle class="dot${on ? ' on' : ''}" cx="${x}" cy="${y}" r="5"/>`;
const text = (x, y, label, extra = '') => `<text x="${x}" y="${y}"${extra}>${label}</text>`;
const and = (on, x, y, h) => `<path class="gate${on ? ' on' : ''}" d="M${x} ${y - h / 2}h22a${h / 2} ${h / 2} 0 0 1 0 ${h}h-22z"/>`;
const lamp = (on, x, y) => `<circle class="lamp${on ? ' on' : ''}" cx="${x}" cy="${y}" r="11"/>`;
const english = translator(); // until a page passes its own
const liveLast = parts => [...parts].sort((a, b) => a.includes(' on') - b.includes(' on')).join('');

export const drawPremise = (wires, translate = english) => {
  const RAIL = { scope: 24, pro: 100, con: 176 }, GATE = 234, TOP = 128, STEP = 62;
  const railX = t => RAIL[t.wire] + (t.want ? 0 : 38);
  const level = t => wires[t.wire] === t.want;
  const rowY = i => TOP + i * STEP;
  const taps = DECODER.flatMap(({ taps }, i) => taps.map((t, j) => ({ ...t, y: rowY(i) + (j - (taps.length - 1) / 2) * 14 })));
  const rails = WIRES.flatMap(({ id }) => [true, false].map(want => {
    const t = { wire: id, want }, x = railX(t);
    const end = Math.max(...taps.filter(u => u.wire === id && u.want === want).map(u => u.y));
    return wire(level(t), want ? `M${x} 34V${end}` : `M${x} 82V${end}`);
  }));
  const inverters = WIRES.map(({ id }) => {
    const x = RAIL[id];
    return wire(wires[id], `M${x} 46H${x + 38}V56`) + dot(wires[id], x, 46)
      + `<path class="gate" d="M${x + 27} 56h22l-11 18z"/><circle class="gate" cx="${x + 38}" cy="78" r="4"/>`;
  });
  return liveLast([...rails, ...taps.map(t => wire(level(t), `M${railX(t)} ${t.y}H${GATE}`))])
    + inverters.join('')
    + taps.map(t => dot(level(t), railX(t), t.y)).join('')
    + WIRES.map(w => text(RAIL[w.id] - 10, 24, translate(w.label))).join('')
    + decode(wires).map(({ label, on }, i) => {
      const y = rowY(i);
      return and(on, GATE, y, 42) + wire(on, `M${GATE + 43} ${y}H${GATE + 62}`) + lamp(on, GATE + 73, y) + text(GATE + 92, y + 6, translate(label));
    }).join('');
};

// Each input needs its For wire live and its Against wire dead, so every Against
// wire enters the AND gate through an inverting bubble.
export const drawGate = (inputs, evidence, t = english) => {
  const STEP = 92, GATE = 244, GAP = 9, BUBBLE = 4, height = inputs.length * STEP, mid = height / 2 + 6;
  const lane = (i, k) => i * STEP + 52 + k * GAP;
  const port = (i, k) => mid + (i - (inputs.length - 1) / 2) * 36 + (k - 0.5) * GAP;
  const kind = openGate(inputs, evidence), on = kind === 'permit';
  const byDefault = presumed(inputs, evidence);
  const wires = inputs.flatMap((input, i) => {
    const { pro, con } = EVIDENCE.find(e => e.id === evidence[i]);
    return [pro, con || byDefault[i]].map((live, k) => {
      const out = input.impediment ? 1 - k : k, bend = 204 - i * 18 + (inputs.length > 2 && i === 2 ? 36 : 0) - out * GAP;
      return wire(live, `M12 ${lane(i, k)}H112L140 ${lane(i, out)}H${bend}V${port(i, out)}H${GATE - out * 2 * BUBBLE}`, live && byDefault[i]);
    });
  });
  return liveLast(wires)
    + inputs.map(({ label, impediment }, i) => text(12, lane(i, 0) - 14, t(label))
      + (byDefault[i] ? text(12, lane(i, 1) + 24, t('by maxim 11')) : '')
      + (impediment ? `<rect class="cross" x="104" y="${lane(i, 0) - 8}" width="44" height="${GAP + 16}"/>` : '')).join('')
    + inputs.map((_, i) => `<circle class="gate" cx="${GATE - BUBBLE}" cy="${port(i, 1)}" r="${BUBBLE}"/>`).join('')
    + and(on, GATE, mid, inputs.length * 36 + 8)
    + wire(on, `M${GATE + 22 + (inputs.length * 36 + 8) / 2} ${mid}H390`)
    + lamp(on, 401, mid)
    + [on ? t('gate|Open') : t('gate|Shut'), ...(on ? [] : [t(REASON[kind])])].map((line, i) => text(456, mid + 38 + i * 20, line, ' text-anchor="end"')).join('');
};
