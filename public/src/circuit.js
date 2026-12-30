// The rules shown as circuits, and the words for their answers. The circuits themselves,
// with their proofs, come from formal/ContextCircuits.lean through circuits/.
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
export const sceneOf = ({ inputs }) => {
  const impediments = inputs.filter(i => i.impediment).length;
  return `gate-${inputs.length - impediments}-${impediments}`;
};

// The gate's one lamp can't say why it is shut, so the full answer is worked out here from
// the same switches. The tests hold it to Lean's `gate` in every setting.
const CONDITION = { '10': 'permit', '01': 'deny', '11': 'conflict', '00': 'unresolved' };
const IMPEDIMENT = { '10': 'deny', '01': 'permit', '11': 'conflict', '00': 'permit' }; // unreported: maxim 11
const pairs = x => x.match(/../g);
export const answerOf = (inputs, x) => {
  const found = pairs(x).map((pair, i) => (inputs[i].impediment ? IMPEDIMENT : CONDITION)[pair]);
  return ['deny', 'conflict', 'unresolved'].find(kind => found.includes(kind)) ?? 'permit';
};
export const isPresumed = (inputs, x) => pairs(x).some((pair, i) => inputs[i].impediment && pair === '00');

// Why a rule's gate is shut. Open means only that the rule applies, not that an act is permitted.
export const REASON = { deny: 'Not met', conflict: 'Disputed', unresolved: 'Unknown' };

export const MEANING = {
  permit: 'There is support and nothing against. This premise holds.',
  deny: 'There is only evidence against. This premise fails.',
  conflict: 'There is evidence on both sides. Someone has to settle it.',
  unresolved: 'There is no evidence either way. Ask before you act.',
  out_of_scope: 'The question doesn’t apply here, whatever the evidence says.',
};
