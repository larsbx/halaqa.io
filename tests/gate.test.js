import test from 'node:test';
import assert from 'node:assert/strict';
import { CHECKS, proposalBreaking, resolve } from '../public/src/gate.js';

// Refusal reasons, in order, from BuzzBridge.validate/1 in larsbx/biz-kit.
const REASONS = [
  'invalid_author_signature', 'not_member', 'missing_delegation', 'invalid_attestation',
  'inactive_delegation', 'delegation_revoked', 'capability_not_delegated', 'context_mismatch',
  'insufficient_evidence', 'tool_not_allowed', 'tool_not_delegated',
  'recipient_class_not_allowed', 'missing_office_provenance', 'purpose_amplification',
];

test('checks mirror the bridge, in order', () => {
  assert.deepEqual(CHECKS.map(c => c.reason), REASONS);
});

test('∀ S ⊆ checks: admitted ⇔ S = ∅, otherwise refused for min(S)', () => {
  for (let mask = 0; mask < 2 ** REASONS.length; mask++) {
    const broken = REASONS.filter((_, i) => mask >> i & 1);
    const { kind, reason } = resolve(proposalBreaking(new Set(broken)));
    assert.equal(kind, broken.length ? 'refused' : 'admitted');
    assert.equal(reason, broken[0]);
  }
});

test('an inherited purpose may narrow but not widen', () => {
  const inherited = purpose => {
    const p = proposalBreaking(new Set());
    return resolve({ ...p, delegation: { ...p.delegation, basis: 'inherited', parent_purpose: 'dispatch.*', purpose } });
  };
  assert.equal(inherited('dispatch.assign').kind, 'admitted');
  assert.equal(inherited('billing.refund').reason, 'purpose_amplification');
});
