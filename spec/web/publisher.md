# W3 · Signed reports and recognised publisher keys

**Offline research profile.** This experiment leaves the [web manifest](profile.md)
unchanged. The operator supplies an external signer and the reader supplies
independent recognition data. The public site ships no signing key, trust list
or simulated publisher endorsement. [Q14 and Q17](../../docs/decisions.md#open)
remain open, including who may vouch for a key.

## Signing a release

Start from a reviewed checkout. Install dependencies with `npm ci`, run
`npm run profile`, check the diff and run `npm test`. Use the key holder's
own executable. It reads one message from stdin and writes exactly 64 raw
Ed25519 signature bytes to stdout. It runs once per report. Keep private keys
outside the repository, working directories, command arguments and model input.
Use an absolute executable path controlled by the operator.

~~~sh
node spec/web/publisher-cli.mjs id "$PUBLIC_DER"
node spec/web/publisher-cli.mjs sign "$PUBLIC_DER" "$EPOCH" "$SIGNER" > "$STAGING/signatures.json"
node spec/web/publisher-cli.mjs verify public/halaqa.json "$STAGING/signatures.json" "$READER_POLICY"
~~~

The public file contains DER SubjectPublicKeyInfo (SPKI). The signer checks
the manifest against a fresh build, then checks each signature against that
key before emitting the detached bundle. Keep staging outside the served
directory. Never publish failed output. The demonstration does not upload
anything or replace a previously signed release.

## Independent reader input

Acquire the recognised fingerprint, scope, epoch, validity window and known
withdrawals through the reader's trusted channel. Never derive the reader
policy from a downloaded candidate or let the publisher choose the signer
program on the reader's machine. The following shape uses a deliberately
invalid placeholder. Times are Unix milliseconds with an exclusive end.

~~~json
{
  "publisher": "https://halaqa.io/",
  "epoch": 4,
  "keys": [
    {
      "keyId": "sha256:<64 lowercase hex digits from the independent pin>",
      "from": 1798761600000,
      "until": 1801440000000,
      "revoked": false
    }
  ]
}
~~~

The reader supplies explicit revocation state for each pin. Update its
trusted snapshot separately, for example by marking an old key revoked and
adding a replacement. Changing the epoch invalidates the previous scope.
An offline reader cannot detect an unseen withdrawal or an older signed
release in the same epoch. W6 freshness and rollback protection remain open.

## Encoding and results

The [reference implementation](publisher.mjs) accepts UTF-8 JSON in the
generator's exact two-space format with a final LF, including for the reader
policy. It checks both W2 identities. The key ID and manifest digest use
`sha256:` followed by lowercase hex over SPKI DER and the original manifest
bytes respectively. Each signed message is compact UTF-8 JSON in W2 order,
without a trailing LF, for the array below.

~~~text
["halaqa.web/report-signature/0.1", "https://halaqa.io/", epoch, keyId, manifestDigest, report]
~~~

The last element is the complete W2 report object. Signatures and SPKI use
unpadded base64url. The verifier requires one signature per report, in order.
A bundle is separate from the manifest so there is no circular digest.

| Exit | Reader result |
|---|---|
| 0 | All signatures valid and the key recognised for the reader's current publisher, epoch and time |
| 2 | Signatures valid but recognition is unknown, out of scope, revoked, premature or expired |
| 1 | Input, identity, signing or signature verification failed. Discard the whole result. |

The result grants no authority and supplies no judgment about the report.
[Lean](../../formal/WebPublisher.lean) models recognition with signature
validity as an input. It separates recognition from relay authority and
checks expiry, known revocation and epoch mismatch. The
[tests](../../tests/publisher.test.js) exercise the Node implementation with
ephemeral keys. Correspondence with the model, full E8 and V2, live governance
and verification of a source chain remain [open](../../docs/obligations.md).
