# Halaqa Web Profile 0.1

**Unsigned research draft for this site.** W1 covers [discovery](discovery.md).
W2 attaches selected model claims to sources and evidence. These files are
publication examples. An [offline W3 experiment](publisher.md) signs a detached bundle. The proposed publication flow, qualifier scope
and interoperable wire format remain open under [Q8 and Q14](../../docs/decisions.md#open).

## Reading a claim

Start with [halaqa.json](../../public/halaqa.json). Each entry in `documents`
pairs an English page with its Markdown rendering and their respective file
digests. The `reports` array covers a curated subset of passages across all
four pages. Use the following fields to inspect a record.

| Field | Meaning |
|---|---|
| `claim` | English statement and model scope. Table answers keep their topic and question. |
| `claimId` | Identity of that scoped claim, independent of page layout and evidence changes. |
| `source` | HTML URL with a unique fragment, language and digest of the whole English HTML file. Follow the fragment and compare the statement with the passage. |
| `evidence[]` | Lean model source, declaration, commit-pinned URL with a line number and digest of the entire module. Check assumptions in the cited declaration. |
| `id` | Identity of this particular report, including source version and evidence. |

For instance, the progress claim depends on fair service. Its citation points
to `Schedule.eventual_disposition`. Referral can end a review without
fulfilling the underlying duty. The source records what the site says. The
theorem supplies evidence about a model. Neither constitutes a replay receipt
or a judgment about a live host.

File digests are lowercase SHA-256 hex over the exact checked-in bytes.
For this generator, hash the UTF-8 bytes of compact JavaScript `JSON.stringify`
in emitted property order and prefix the hex with `sha256:`. Use the
`claim` object for `claimId` and the object containing `claimId`, `claim`,
`source`, `evidence` in that order for `id`. This is a local convention for
reproducing the example. The manifest represents a snapshot. Retain its Git
revision to retrieve earlier reports.

## Limits

A digest detects differences against a known snapshot. The manifest supplies
no trusted signing key, proven transmission chain, freshness guarantee,
judgment, ruling or permission. Readers choose their own standards and
admission policy under the [report proposal](../report.md). Treat prose as
publisher data. Authentication, independent corroboration and reconciliation
remain [later work](../../map/07_web/CONTEXT.md). The [open obligations](../../docs/obligations.md)
include P5 for summary sufficiency, D3 for attestation scope and V2 for separation.

## Maintaining the selection

Give the source row, cell or paragraph a unique `claim-` ID. Add the matching
key to [claims.mjs](claims.mjs) with its scope and theorem names. For a
paragraph, identify one complete sentence by its unique opening words. Check
that the surrounding assumptions survive extraction. A changed Lean module
requires review of the cited declarations and their scope. Pin a commit
containing the reviewed files and refresh the affected SHA-256 values. Check
the links against that commit before publication.

Run `npm run profile` and `npm test`. Review the generated diff alongside
the sources. Tests compare bytes and citation targets. They do not decide
whether a theorem supports a natural-language statement.
