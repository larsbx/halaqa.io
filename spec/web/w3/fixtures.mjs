// Offline only. Public, reproducible test material. No external signing inputs.
import { createHash, createPrivateKey, createPublicKey, sign } from 'node:crypto';

const bytes = s => Buffer.from(s);
const hash = b => createHash('sha256').update(b).digest('hex');
const digest = b => 'sha256:' + hash(b);
const b64 = b => b.toString('base64');
const raw = b => Buffer.from(b, 'base64');
function number(n, width) {
  const b = Buffer.alloc(width);
  if (width === 4) b.writeUInt32BE(n);
  else b.writeBigUInt64BE(BigInt(n));
  return b;
}
const block = b => Buffer.concat([number(b.length, 4), b]);
const json = obj => bytes(JSON.stringify(obj));
const canonical = obj => bytes(JSON.stringify(obj, (_, v) =>
  v && typeof v === 'object' && !Array.isArray(v)
    ? Object.fromEntries(Object.keys(v).sort().map(k => [k, v[k]])) : v));

function fixtureKey(label) {
  const seed = createHash('sha256').update('public W3 fixture only/' + label).digest();
  const key = createPrivateKey({ format: 'der', type: 'pkcs8',
    key: Buffer.concat([Buffer.from('302e020100300506032b657004220420', 'hex'), seed]) });
  const pub = createPublicKey(key).export({format: 'der', type: 'spki'}).subarray(-32);
  return { key, public_key: b64(pub), key_id: digest(pub) };
}
const first = fixtureKey('first'), second = fixtureKey('second'), relay = fixtureKey('relay');
const site = 'https://example.invalid/';
const context = { halaqa_id: 'test.circle', charter_hash: digest('test charter'), epoch: 4 };
const scope = { author: 'example.publisher', site, ...context };
const pin = { ...scope, public_key: first.public_key, pro: true, con: false, revoked: false,
  valid_from: 1000, valid_until: 2000, checked_at: 1200, review_by: 1500 };

function content(statement = 'Two plus two equals five. اختبار 🧪', sourceText = 'fiction') {
  const claim = { scope: 'Countermodel only', statement };
  const source = { url: site + '#claim-test', sha256: hash(sourceText), language: 'en' };
  const evidence = [{ kind: 'lean-model-source', declaration: 'fiction',
    url: 'https://github.com/example/fiction/blob/' + 'a'.repeat(40) + '/formal/Test.lean#L1',
    sha256: hash('no such proof') }];
  const record = { claimId: digest(json(claim)), claim, source, evidence };
  return { id: digest(json(record)), ...record };
}
const body = { ...scope, slot: 'issue.7', written_at: 1100, content: content(),
  qualifiers0: [b64(bytes('test:hold')), b64(bytes('test:review'))] };
function seal(b, k = first, domain = 'halaqa.web.report-signature/draft-1') {
  const framed = block(canonical(b));
  const report_id = digest(Buffer.concat([bytes('halaqa.web.report-id/draft-1\0'), framed]));
  const input = Buffer.concat([bytes(domain + '\0'), block(bytes(k.key_id)), block(bytes(report_id)), framed]);
  const env = { schema: 'halaqa-web-signed-report/draft-1', body: b, report_id,
    public_key: k.public_key, key_id: k.key_id, signature: b64(sign(null, input, k.key)) };
  return { env, input };
}
const {env, input} = seal(body);
const wire = canonical(env);
const change = { ...body, content: content(undefined, 'new edition') };
const copies = {
  original: wire,
  rotated: canonical(seal(body, second).env),
  fork: canonical(seal(change).env),
  revision: canonical(seal({...change, slot: 'issue.8'}).env),
  otherClaim: canonical(seal({...body, slot: 'issue.9', content: content('Two plus two equals four.')}).env),
  unqualified: canonical(seal({...body, slot: 'issue.10', qualifiers0: []}).env),
};
function deliver(payload, recipient, overrides = {}) {
  const sender = 'test.relay';
  const ctx = { ...context, ...overrides.context };
  const message_id = digest(Buffer.concat([bytes('halaqa.web.delivery-id/draft-1\0'),
    block(bytes(sender)), block(bytes(recipient)), block(bytes(digest(payload)))]));
  const candidate = json({ schema: 'halaqa-federation-candidate/draft-0',
    message_id, ...ctx, sender, recipient, kind: 'proposal', parents: [],
    payload: b64(payload), payload_hash: digest(payload), ...overrides.message });
  const issued_at = 1200, expires_at = 1400;
  const signed = Buffer.concat([bytes('halaqa.federation.signed-experiment/draft-2\0'),
    block(bytes(relay.key_id)), number(issued_at, 8), number(expires_at, 8), block(candidate)]);
  const envelope = json({ schema: 'halaqa-federation-signed-experiment/draft-2',
    candidate: b64(candidate), key_id: relay.key_id, issued_at, expires_at,
    signature: b64(sign(null, signed, relay.key)) });
  return { wire: b64(envelope), policy: { sender, recipient, ...ctx, key_id: relay.key_id,
    public_key: relay.public_key, now: 1250, revoked: false } };
}
const golden = { scope: 'synthetic-offline-only', now: 1250, pin, wire: b64(wire),
  transcript: b64(input), report_id: env.report_id, copy_id: digest(wire),
  ownership: 'holds', verdict: 'SIGNATURE_VALID_AUTHORITY_UNVERIFIED' };

if (process.argv[2] === '--sync') {
  // Same public test keys and W2 content in both pilots. Never reuse a pin.
  const { signReports } = await import('../publisher.mjs');
  const { readFileSync } = await import('node:fs');
  const manifest = readFileSync(new URL('../../../public/halaqa.json', import.meta.url));
  const { site, reports } = JSON.parse(manifest);
  const individual = seal({ ...body, site, content: reports[0] });
  const bundles = [first, second].map(({ key }) => b64(signReports(
    manifest, createPublicKey(key), 4, bytes => sign(null, bytes, key))));
  console.log(JSON.stringify({ individual: b64(canonical(individual.env)), bundles }));
} else if (process.argv[2] === '--cases') {
  const bad = {};
  // Recompute the ID so these mutations exercise actual signature verification.
  for (const [field, value] of Object.entries({ author: 'other', epoch: 5, halaqa_id: 'other',
    charter_hash: digest('other'), written_at: 1101, slot: 'issue.8', qualifiers0: [],
    content: change.content })) {
    bad[field] = b64(canonical({...seal({...body, [field]:value}).env, signature:env.signature}));
  }
  const wrong = seal(body, first, 'halaqa.federation.signed-experiment/draft-2');
  bad.domain = b64(canonical(wrong.env));
  bad.substitution = b64(canonical({...seal(body, second).env, signature:env.signature}));
  const damaged = raw(env.signature);
  damaged[6] ^= 1;
  const invalid = canonical({...env, signature:b64(damaged)});
  bad.signature = b64(invalid);
  console.log(JSON.stringify({golden, bad, copies:Object.fromEntries(
    Object.entries(copies).map(([name, value]) => [name, b64(value)])),
    deliveries: { a: deliver(wire, 'a'), b: deliver(wire, 'b'), invalid: deliver(invalid, 'b'),
      epoch: deliver(wire, 'a', {context:{epoch:5}}),
      parents: deliver(wire, 'a', {message:{parents:[digest('unexpected')]}}),
      id: deliver(wire, 'a', {message:{message_id:'wrong'}}),
      public: deliver(wire, 'a', {message:{kind:'public_activity'}}) }}));
} else {
  console.log(JSON.stringify(golden, null, 2));
}
