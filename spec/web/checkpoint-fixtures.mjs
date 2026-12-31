// Public deterministic fixtures only. No production key loading or signing API.
import { createHash, createPrivateKey, createPublicKey, sign } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { join } from 'node:path';

const hash = b => createHash('sha256').update(b).digest();
const digest = b => 'sha256:' + hash(b).toString('hex');
const json = o => Buffer.from(JSON.stringify(o, (_, v) => v && typeof v === 'object' && !Array.isArray(v)
  ? Object.fromEntries(Object.keys(v).sort().map(k => [k, v[k]])) : v));
const frame = b => {
  const n = Buffer.alloc(4);
  n.writeUInt32BE(b.length);
  return Buffer.concat([n,b]);
};
const domain = (name, ...parts) => Buffer.concat([Buffer.from('halaqa.web.' + name + '/offline-1\0'), ...parts.map(frame)]);
const keys = ['old', 'new', 'unknown'].map(label => {
  const key = createPrivateKey({format:'der', type:'pkcs8', key:Buffer.concat([
    Buffer.from('302e020100300506032b657004220420', 'hex'), hash('public offline W6 fixture ' + label)])});
  const pub = createPublicKey(key).export({format:'der', type:'spki'}).subarray(-32);
  return {key, pub};
});
const samples = JSON.parse(execFileSync(process.execPath, [join(import.meta.dirname,'w3/fixtures.mjs'),'--cases']));
const original = JSON.parse(Buffer.from(samples.copies.original, 'base64'));
const revision = JSON.parse(Buffer.from(samples.copies.revision, 'base64'));
const {author, site, halaqa_id, charter_hash, epoch} = original.body;
const scope = {kind:'individual', author, site, halaqa_id, charter_hash, epoch};
const release = {kind:'release', publisher:'https://halaqa.io/', epoch};
const manifest = readFileSync(join(import.meta.dirname,'../../public/halaqa.json'));
const row = {manifest:digest(manifest), w2:JSON.parse(manifest).reports[0].id};
const stream = s => digest(domain('checkpoint-stream', json(s)));
const anchor = digest('test anchor');
const a = original.report_id, b = revision.report_id;
const records = {};
function issue(label, parent, event, opts={}) {
  const prev = records[parent];
  const height = prev ? prev.body.height + 1 : 1;
  const issued = 1200 + (height - 1) * 10;
  const body = {stream:stream(scope), height, parent:prev?.tag ?? anchor,
    issued, expires:issued + 50, event, ...opts.body};
  const {key,pub} = keys[opts.key ?? 0];
  const tag = digest(domain('checkpoint-id', json(body)));
  const signature = sign(null, domain(opts.domain ?? 'checkpoint', pub, json(body)), key).toString('base64');
  const wire = json({body, public:pub.toString('base64'), signature}).toString('base64');
  records[label] = {body, tag, wire};
}
const pulse = {kind:'pulse'}, publish = {kind:'publish',id:a}, replace = {kind:'replace',id:a,next:b};
issue('start', null, publish);
issue('replace', 'start', replace);
issue('stop', 'replace', {kind:'withdraw', id:b}, {key:1});
issue('beat', 'stop', pulse, {key:1});
issue('revive', 'beat', publish);
issue('cycle', 'replace', {kind:'replace',id:b,next:a});
issue('other', 'start', {kind:'withdraw',id:a});
issue('wrongParent', 'start', pulse, {body:{parent:anchor}});
issue('backdate', 'start', pulse, {body:{issued:1199}});
issue('self', 'start', {...replace,next:a});
issue('alternative', null, publish, {key:1});
issue('stranger', 'start', pulse, {key:2});
issue('wrongDomain', null, publish, {domain:'report-signature'});
issue('foreign', null, publish, {body:{stream:stream({...scope,epoch:5})}});
issue('badHeight', null, publish, {body:{height:true}});
issue('release', null, {kind:'publish',id:row}, {body:{stream:stream(release)}});
issue('releaseStop', 'release', {kind:'withdraw',id:row}, {body:{stream:stream(release)}});
console.log(JSON.stringify({scope, release, anchor, a, b, keys:keys.map(k => k.pub.toString('base64')), records}));
