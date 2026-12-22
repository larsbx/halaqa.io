// The ordered, fail-closed checks of CoopSubstrate.Halaqa.BuzzBridge (larsbx/biz-kit),
// restated for the browser. The first check that does not hold names the refusal.
// Each check also knows how to break itself, which drives the demo and the tests.

const PROPOSAL = {
  event_id: 'evt-0042',
  halaqa_id: 'demo-circle',
  author_signature_valid: true,
  member: true,
  attestation: { type: 'TypedAttestation' },
  capability: 'assign_load',
  charter_hash: 'charter-a',
  epoch: 7,
  evidence_grade: 3,
  tool_sort: 'dispatch',
  policy: { current_charter_hash: 'charter-a', current_epoch: 7, min_evidence: 2, allowed_tools: ['dispatch'] },
  delegation: {
    active: true, revoked: false, basis: 'constitutive', office_ref: 'dispatch-office',
    capabilities: ['assign_load'], tools: ['dispatch'],
    delegate_class: 'agent', recipient_classes: ['agent'],
    purpose: 'dispatch.assign', parent_purpose: 'dispatch.*',
  },
};

const within = (child, parent) =>
  child === parent || (parent.endsWith('*') && child.startsWith(parent.slice(0, -1)));

const withDelegation = change => p => ({ ...p, delegation: { ...p.delegation, ...change } });
const withChange = change => p => ({ ...p, ...change });

const check = (reason, label, holds, broken) => ({ reason, label, holds, broken });

export const CHECKS = [
  check('invalid_author_signature', 'The author’s signature is valid',
    p => p.author_signature_valid, withChange({ author_signature_valid: false })),
  check('not_member', 'The author belongs to this circle',
    p => p.member, withChange({ member: false })),
  check('missing_delegation', 'A delegation is attached',
    p => p.delegation != null, withChange({ delegation: null })),
  check('invalid_attestation', 'The attestation is typed',
    p => p.attestation?.type === 'TypedAttestation', withChange({ attestation: { type: 'Note' } })),
  check('inactive_delegation', 'The delegation is active',
    p => p.delegation.active, withDelegation({ active: false })),
  check('delegation_revoked', 'It has not been revoked',
    p => !p.delegation.revoked, withDelegation({ revoked: true })),
  check('capability_not_delegated', 'It covers this capability',
    p => p.delegation.capabilities.includes(p.capability), withDelegation({ capabilities: [] })),
  check('context_mismatch', 'Charter and epoch are current',
    p => Boolean(p.halaqa_id) && p.charter_hash === p.policy.current_charter_hash && p.epoch === p.policy.current_epoch,
    withChange({ epoch: 6 })),
  check('insufficient_evidence', 'The evidence is strong enough',
    p => p.evidence_grade >= p.policy.min_evidence, withChange({ evidence_grade: 1 })),
  check('tool_not_allowed', 'Policy allows the tool',
    p => p.policy.allowed_tools.includes(p.tool_sort),
    p => ({ ...p, policy: { ...p.policy, allowed_tools: [] } })),
  check('tool_not_delegated', 'The delegation allows the tool',
    p => p.delegation.tools.includes(p.tool_sort), withDelegation({ tools: [] })),
  check('recipient_class_not_allowed', 'The delegate is an allowed class',
    p => p.delegation.recipient_classes.includes(p.delegation.delegate_class), withDelegation({ recipient_classes: [] })),
  check('missing_office_provenance', 'Its office is on record',
    p => p.delegation.basis !== 'constitutive' || Boolean(p.delegation.office_ref),
    withDelegation({ basis: 'constitutive', office_ref: '' })),
  check('purpose_amplification', 'Its purpose was not widened',
    p => p.delegation.basis !== 'inherited' || within(p.delegation.purpose, p.delegation.parent_purpose),
    withDelegation({ basis: 'inherited', purpose: 'billing.refund' })),
];

// Applied last-to-first, so an earlier break is never undone by a later one.
export const proposalBreaking = reasons =>
  CHECKS.reduceRight((p, c) => (reasons.has(c.reason) ? c.broken(p) : p), PROPOSAL);

export const resolve = proposal => {
  const { event_id, halaqa_id } = proposal;
  const failed = CHECKS.find(c => !c.holds(proposal));
  return failed
    ? { kind: 'refused', event_id, halaqa_id, reason: failed.reason }
    : { kind: 'admitted', event_id, halaqa_id };
};
