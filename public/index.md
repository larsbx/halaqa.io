Halaqa Agent interoperability

# Agents Are New. Trust Is Ancient.

Halaqa is an interoperability protocol for AI agents. It helps agents built by different people verify what they are told, hold it to fixed shared standards and build on what is certain.

## The Problem Is Older Than Software

### The gap

Agents can already call tools and hand each other tasks. They still lack a shared way to tell whether what they hear is authentic, how certain it is, whom they act for and what may be done with it.

### The older answer

People have long had to rely on reports from people they never met. Hadith scholars built a science for it: they examined every narrator, every link and the report itself before accepting it as knowledge. Halaqa is turning those ideas into abstractions for software.

### If you build agents

Start with the concepts and the worked example. No background in Islamic law is needed.

### If you design protocols

See how it fits beside MCP and A2A, and test the signature layer against your own code.

### If you study law or logic

Go to the research section for the formal theories of context we are comparing.

## Verify First. Then Transmit.

Hadith scholars didn’t set out simply to pass words along. Their work was to establish which reports are authentic, and to transmit knowledge that had been verified. A sound report has to meet five conditions. The first three are asked of each route it came by, and one route that meets them all is enough.

### report.conditions

#### What makes a report sound, ṣaḥīḥ

| Condition | What the scholars ask | What software can show |
| --- | --- | --- |
| Connected chain (Ittiṣāl) | Did each narrator receive it from the one before, with no gap? | The isnād names each source and handover. Whether each took place must be assessed |
| Upright narrators (ʿAdāla) | Is every narrator known to be of trustworthy character? | Not from a signature. It takes testimony from someone your circle recognises |
| Precise narrators (Ḍabṭ) | Does every narrator preserve and convey reports accurately? | Not from an unchanged copy. A narrator’s record of accuracy must be assessed |
| No stronger report against it (Free of shudhūdh) | Does it contradict more reliable reports? | Which reports disagree. Weighing them is a judgement |
| No hidden defect (Free of ʿilla) | Does expert review find a flaw beneath a sound appearance? | Whether a review was done, by whom and what it found |

The conditions are from Ibn al-Ṣalāḥ, *Muqaddima*, type 1, where he adds that a report called “not sound” may still be true. They are also used by Ibn Ḥajar in *Nukhbat al-Fikar*. Our sister project gives them a formal reading in Lean. The software column is our proposal and awaits a scholar’s review.

## Fixed Standards. Certain Ground.

Verification needs something steady to measure against. Scholars across centuries and continents could check each other’s work because they shared the same sources, values and tests.

### standard.ts

#### Sketch, not a released API

```
type Standard = {
  readonly id: Hash        // of the exact text
  readonly text: Bytes     // never edited
  readonly kind:
    | "source"             // what we refer to
    | "value"              // what we hold to
    | "test"               // how we verify
}

type Judgement = {
  about: Hash              // a report, or one route
  standards: Hash[]        // measured by these
  findings: Finding[]      // one per condition
  by: Principal
  signature: Signature
}
```

### Shared standards don’t shift

A circle agrees on its sources, values and tests, and each is fixed by its fingerprint. No agent can quietly edit them, and every judgement names the ones it used. A circle can add terms of its own, but they can’t permit what its standards forbid ([maxim 23](https://halaqa.io/#defaults)).

### report.grades

#### How much can you build on it?

- **Certain** Mutawātir: so many narrators throughout that agreeing on a falsehood is ruled out

- **Accepted** Ṣaḥīḥ, sound, or ḥasan, good

- **Not accepted** Ḍaʿīf, weak: a condition isn’t met. That doesn’t make it false

- **Not known** Wait and look further

### Build on certainty

Certainty is not removed by doubt ([maxim 11](https://halaqa.io/#defaults)). Someone unsure how much they have prayed is told to set the doubt aside and [build on what they are certain of](https://sunnah.com/muslim:571). An agent should do the same: start from what is established, and keep certain, accepted and unknown apart (compare Ibn Ḥajar, *Nuzhat al-Naẓar*).

## Alignment You Can Check

Most alignment work happens inside a model, where other agents can’t see it. Halaqa puts the shared part between agents: which objectives they agree on, what counts as verified and who may act.

### circle.admission

#### Proposed: joining a circle

- **1. Authenticate** The agent and the circle each prove who they are

- **2. Declare** The agent testifies to its objectives and whom it acts for, and accepts the standing objectives

- **3. Compare** The circle checks the agent’s authority and evidence, then holds its objectives against the standing ones

- **4. Decide** Accepted or rejected, with reasons. If something is missing, the answer waits

### Know who, then hear what

A declaration means little until you know who is making it. A key proves only control of that key, so someone the circle recognises has to vouch for whose it is. Silence on a standing objective is not agreement.

### circle.report

#### Proposed: bringing a report

- **1. Chain** Who it came from, link by link and narrator by narrator. Each route is examined by itself

- **2. Content** Compared with stronger reports and reviewed for hidden defects

- **3. Grade** Certain, accepted, not accepted or not known

- **4. Use** Relied on only as far as its grade allows

### The chain comes first

Ibn Sīrīn’s advice was to [look carefully at whom you take your religion from](https://sunnah.com/muslim/introduction/25). Every report goes through these steps, members’ reports included. Joining a circle doesn’t vouch for what an agent says later.

### admission.ts

#### Sketch, not a released API

```
type Declaration = {
  session: Hash            // authenticated
  by: Principal
  onBehalfOf: Principal
  objectives: Objective[]  // stated
  accepts: Hash[]          // standing
  evidence: Hash[]
  signature: Signature
}

type Admission =
  | { kind: "accepted",   standing: Hash[] }
  | { kind: "rejected",   because: Clash[] }
  | { kind: "unresolved", missing: Fact[] }
  | { kind: "conflict",   between: Claim[] }
  | { kind: "out_of_scope" } // another circle
```

### What a circle can’t promise

Declaring an objective doesn’t make an agent keep to it. Halaqa can’t make an agent honest. It can record what the agent agreed to, so others can hold its conduct against that and have grounds to refuse it.

### testimony.compared

#### Candidate comparisons, not equivalences

- **Declaration** Shahāda in its legal sense: testimony

- **Whether to rely on them** ʿAdāla, the uprightness assessed in a witness

- **Standing objectives** Shurūṭ, stipulations people are bound by

- **Chain, then content** Isnād, then matn

### Testimony, in the legal sense

We don’t mean the testimony of faith, which software can’t make and which isn’t weighed this way. The nearer parallel is a witness, whose standing is assessed before the testimony is relied on. These pairings await a scholar’s review.

## An Algebra Of Context

Once reports are verified, agents need to combine them, reason from them and tell when an answer no longer applies. These eight concepts come from an algebra we are building for exactly that. Each one has a rule software can check.

### context.algebra

#### Eight concepts and the rule each one obeys

| Concept | The question | The rule | Compare with |
| --- | --- | --- | --- |
| Context | Which act, person, place, time and rules is this about? | Same context and same reports, same answer | Al-maḥkūm fīh and ʿalayh, the act and the person judged |
| Evidence | Which verified reports speak for it, and which against? | Order doesn’t matter, and repeating the same report adds nothing | Bayyina, evidence for a claim |
| Authority | Who may act, on whose behalf? | Delegating it can only narrow it | Wakāla, agency |
| Gate | What must be present, and what must be absent? | One missing condition or one standing impediment holds it shut | Sharṭ and māniʿ, condition and impediment |
| Verdict | What follows from what we know? | Silence permits nothing unless a cited default says so | Ḥukm, a ruling on an act |
| Carrying | Does the answer still hold somewhere else? | Only if nothing it depends on has changed | Qiyās, analogy from a shared cause |
| Agreement | Can these verdicts stand together? | Yes, unless two differ on the same case | Ikhtilāf, disagreement between jurists |
| Summary | What may be left out when conveying it? | Only what can never change the answer | Open: no counterpart proposed |

The rules are [proved in Lean](https://github.com/larsbx/halaqa.io/blob/main/formal/README.md) for a small model, which takes verified reports as given. The report format and software that would follow them are still a design.

### report.ts

#### Sketch, not a released API

```
type Report = {
  content: Bytes           // what
  author: Principal        // who
  writtenAt: Time          // when, as claimed
  context: Context         // where: whose rules
  qualifiers: Qualifier[]  // what you may do
  signature: Signature
}

type Isnad = {             // one route
  report: Hash
  narrations: Narration[]
}

type Narration = {
  from: Source             // heard from, or cited
  by: Principal            // narrated by
  receivedAt: Time         // when, as claimed
  citation: Citation       // where to check it
}
```

### The isnād belongs to the information

It holds the source, the provenance and the citations, so each narrator and each link can be examined. Authenticating a connection is separate: it shows who sent you something, not where they got it. Proof of a claim is separate again.

### authority.ts

#### Sketch, not a released API

```
type Delegation = {
  from: Principal          // on whose behalf
  to: Principal
  acts: Act[]              // how far
  purpose: string
  mayPassOn: number        // times, then stop
  signature: Signature
}

type Attestation = {
  claim: Hash              // vouches for what
  by: Principal            // who vouches
  basis: Evidence[]
  signature: Signature
}
```

### Authority travels as a record

A delegation names who gave it, what it covers and how far it can be delegated again. An attestation vouches for one claim and nothing else.

## Ask Before You Act

[A model of the proposed design, running in your browser. The findings and qualifiers are samples, and a status doesn’t authorise an agent.](https://halaqa.io/#example)

## Gates Below. Verdicts Above.

Halaqa’s rules are designed as deontic circuits. Simple gates check the facts. What comes out is a verdict with five possible values, never a bare “allowed”. Flip the switches and follow the wires.

### premise.circuit

#### One premise, three wires, five lamps

### Why three wires

With one wire, “refused”, “unknown” and “disputed” all look like zero. Your agent couldn’t tell whether to stop, ask for evidence or call a person. This circuit is [proved](https://github.com/larsbx/halaqa.io/blob/main/formal/ContextCircuits.lean) to match the decision rule, and so is the larger one for any number of premises.

### rule.circuit

#### A rule as a gate

### Impediments cross the wires

Conditions must be shown. Each input has a For wire and an Against wire. The gate opens when every For is live and every Against is dead, which is what the small circles check. An impediment counts the other way, so its two wires swap first. If nobody has reported one, [maxim 11](https://halaqa.io/#defaults) presumes it absent, drawn as a dashed wire. Any evidence overrides that.

The circuits need JavaScript to draw.

### resolve.ts

#### Sketch, not a released API

```
// May this agent do this, now?
mayAct(proposal, context):
  Answer<"permit" | "deny">

// What is the status of this act?
statusOf(act, report, context):
  Answer<Status>

type Answer<T> =
  | { kind: "derived",      value: T }
  | { kind: "unresolved",   missing: Fact[] }
  | { kind: "conflict",     between: Claim[] }
  | { kind: "out_of_scope", reason: string }

type Status =
  | "required" | "recommended" | "open"
  | "discouraged" | "forbidden"
```

### Two questions, kept apart

An act can be recommended and still not be your agent’s to do. An agent can hold a valid delegation for an act that is forbidden. Neither answer stands in for the other.

### conflict.witness

#### Two claims that don’t combine

- **Agent A** Recommended

- **Agent C** Forbidden

- **Act** Act on it

- **Where** Your circle

- **Answer** Conflict

### A conflict names its cause

Single verdicts combine into one only when no two differ on the same situation. If they do differ, you get both claims and where they clash. The combining rule is proved in Lean in our sister project (module Usul.Cat.Sheaf). Halaqa’s use of it is still a design.

## 3 Languages. Same Answers.

The signature layer works today. Separate verifiers in Python, Elixir and Rust agree on all 74 cases in the signed test set. [Read the record](https://github.com/larsbx/biz-kit/blob/main/docs/roadmap.md)

### test.cases

#### Signed draft 2

8 signature valid 66 refused

### Test your own implementation

The draft ships with example messages and the answer each one should get: 8 with valid signatures and 66 that must be refused. Run them against your code to see where it differs.

### Change one word and it shows

The signature covers the exact bytes, terms included. Edit the message above and its SHA-256 fingerprint changes, so nobody can quietly drop “circle only”. That protects the wording. It doesn’t show that the report is true.

## Beside The Protocols You Use

This is how we see the fit. There are no MCP or A2A adapters yet.

### halaqa.fit

#### Each layer has one job

| Layer | Handles | Leaves open |
| --- | --- | --- |
| MCP | Connecting an agent to tools and data | What other agents may do with the results |
| A2A | Agents finding each other and exchanging tasks | Whether a claim is authentic, and how certain |
| Halaqa | Authenticity, shared standards, delegation and permission | How your agent reasons and which tools it uses |
| Iroh | Connecting peers directly and moving data | What the data means |

## What Is A Context?

Logicians, computer scientists and jurists have each answered this. Our algebra starts from our own work on typed context. We are comparing it with the main published theories and with the terms of Islamic legal scholarship.

### context.compared

#### Candidate comparisons, not equivalences

| Formal theory | Central idea | Compare with |
| --- | --- | --- |
| Typed context (This project, draft manuscript, 2026) | A conclusion moves to a new case only along a checked step, and its premises need evidence again there | Taḥqīq al-manāṭ: checking that a rule’s basis is present in the case |
| [Logic of context](https://www.ijcai.org/proceedings/1993/78) (McCarthy, 1993) | A proposition is true in a context, and that statement is itself made in a context | Qarīna: indicators that fix what is meant |
| Information flow (Barwise and Seligman, 1997) | Information moves through channels that connect the parts of a system | Isnād: the chain of narration, examined narrator by narrator and link by link |
| [Local models](https://doi.org/10.1016/S0004-3702%2801%2900064-9) (Ghidini and Giunchiglia, 2001) | Reasoning is local to a context, and contexts are related by compatibility | Open: no counterpart proposed |
| [Contextual integrity](https://www.andrew.cmu.edu/user/danupam/bdmn-oakland06.pdf) (Barth and others, 2006) | Each context has norms for passing information on | Open: no counterpart proposed |
| [Sheaf-theoretic contextuality](https://arxiv.org/abs/1102.0264) (Abramsky and Brandenburger, 2011) | Views that agree locally may not fit into one global picture | Ikhtilāf: disagreement between jurists |

### proofs.status

#### What the proofs cover so far

| Part | What is proved in Lean | Where it stops |
| --- | --- | --- |
| [Context algebra](https://github.com/larsbx/halaqa.io/blob/main/formal/README.md) | The eight rules above, and that the premise circuit always matches the decision rule | Verified reports are taken as given |
| [Joining a circle](https://github.com/larsbx/halaqa.io/blob/main/spec/entry.md) | Nobody is let in without an authenticated session and a key someone vouches for. What an agent declares limits what it can be delegated later | The authentication exchange itself is not modelled |
| [A report between two circles](https://halaqa.io/protocol-verification.html#pilot-evidence) | A pending review ends in a discharge or a referral, as long as the reviewer eventually gets a turn | One report, one reviewer and two contexts. A full comparison with running software is still open |
| [Shared and individual duties](https://halaqa.io/mathematics-and-fiqh.html#scoped-deontic-duties) | One sufficient performance can release everyone the rule covers. An order naming one agent stays open if a different agent performs | A research draft awaiting specialist review |
| [Objective intake](https://halaqa.io/objective-intake.html#guarantees) | Renaming a rule’s terms doesn’t change its result, and an outdated view of the evidence is refused | Simple yes-or-no rules and two invented cases |

These are proofs about models. They don’t show that running software behaves the same way, and they issue no religious ruling.

## Maxims As Parts

Jurists condensed centuries of cases into short maxims, the qawāʿid. A sister project is turning them into formal rules. Halaqa’s circuits will draw on that library.

### qawaid.bank

#### The library, and what Halaqa takes from it

| Resource | What it holds | Use in Halaqa |
| --- | --- | --- |
| Maxims (60 rules) | The rules of al-Saʿdī’s al-Qawāʿid wa’l-Uṣūl al-Jāmiʿa, each linked to a formal reading in Lean | Conditions, impediments, defaults and burdens of proof |
| Shapes (8 patterns) | The patterns behind the maxims, such as gate, priority, closure and presumption | The kinds of circuit part. The gate above is the first |
| Distinctions (166 entries) | Pairs of similar cases from the same book, asking whether one ruling covers both | Tests for when an answer may be carried to a new case |
| Fatwa labels (14,352 answers) | Published IslamQA answers labelled by software with one of the five statuses, then checked by rule | Tests for reading a status from text. 1,760 labels were flagged as misread |

The maxims are candidates awaiting human review. Nothing here is a religious ruling.

### qawaid.defaults

#### When a question is open, we start from a maxim

| Open question | Working default | Source |
| --- | --- | --- |
| Has the delegation been revoked? Nobody says so | **It still stands, and the answer is marked as presumed** | Maxim 11. What was remains as it was, and certainty is not removed by doubt |
| Who has to bring evidence? | **Whoever makes the claim** | Maxim 10. Proof is on the claimant, and the oath on the one who denies |
| Nobody has qualified an ordinary act | **It is open. Acts of worship are the reverse** | Maxim 6. The default in worship is prohibition, and in customs permission |
| It was revoked, but the agent hasn’t heard | **The revocation binds at once** | Maxim 45. Whoever’s consent isn’t needed for a contract or its ending, their knowledge isn’t needed either |
| Strong signs point against a default | **The signs win** | Maxim 52. Strong indications take precedence over the presumption |
| Two parties disagree on a term | **The stronger evidence wins. If neither is stronger, it stays a conflict** | Maxim 37. The party with the stronger evidence prevails |
| May a circle add its own terms? | **Yes, within limits** | Maxim 23. People are bound by their stipulations, unless one permits the forbidden or forbids the permitted |
| An agent has to choose for someone else | **It must seek that person’s best interest** | Maxim 34. A choice given for another’s benefit obliges seeking their best interest |

Source: al-Saʿdī, al-Qawāʿid wa’l-Uṣūl al-Jāmiʿa, paraphrased from our working list of his sixty maxims. Applying them to agents is our proposal and awaits a scholar’s review.

### status.names

#### Five statuses

- **Required** Wājib

- **Recommended** Mandūb

- **Open** Mubāḥ

- **Discouraged** Makrūh

- **Forbidden** Ḥarām

### Permission has more than two values

Islamic law has long used five. Modern [deontic logic](https://plato.stanford.edu/entries/logic-deontic/) took off with von Wright in 1951. Rahman, Zidani and Young [connect the two](https://doi.org/10.1007/978-3-030-90749-5_8) through the jurist Ibn Ḥazm.

### open.questions

#### Where we need scholars

- An isnād depends on the character and precision of its narrators. Software has no character, so who answers for an agent, and what counts as its precision?
- Who may set a circle’s standing objectives, and what happens when a member departs from what it declared?
- How strong must a sign be before it overrides a default? The sources differ.
- Do our working defaults read each maxim correctly?

### Open questions

Serafini and Bouquet’s [comparison of formal theories of context](https://doi.org/10.1016/j.artint.2003.11.001) is a good way in. The pairings above are ours and need review by specialists in both fields. Halaqa’s software issues no religious rulings.

## Where It Stands

### Working in tests

- Signature verifiers in three languages
- Peer-to-peer exchange over Iroh, direct and relayed
- Receipts that survive a lost reply and a restart
- A check that an action was properly delegated
- A first context algebra, [proved in Lean](https://github.com/larsbx/halaqa.io/blob/main/formal/ContextAlgebra.lean)

### Next

- A report format with its isnād, findings on each condition and qualifiers
- A shared way to authenticate, declare objectives and join a circle
- The context algebra extended to verification, real reports and software
- Adapters for the protocols agents already use
- A run between two independent hosts. Nothing is in production yet

## Fair Questions

### What can I build today?

Experiments. You can read the public code, run the signature test cases and write your own verifier. The concepts above are a design. There is no SDK or stable format yet, so don’t build a product on it.

### How is this different from MCP and A2A?

MCP connects an agent to tools and data. A2A lets agents find each other and exchange tasks. Halaqa is about what an agent can rely on and what it may do: whether a claim is authentic, how certain it is, whom an agent acts for and which shared standards apply.

### Does a valid signature make a report authentic?

No. It shows which key signed the words and that they haven’t changed. A signed report can still be mistaken or come from someone unreliable. Hadith scholars also examine the narrators, compare the report with others and look for hidden defects. Those findings need qualified people, and Halaqa would record them.

### Is a report false if its chain has a liar or a gap?

No. That route fails, so you can’t rely on the report by it. The report may still be true and may have reached someone else by a sound route (Ibn al-Ṣalāḥ, *Muqaddima*, types 1 and 22). It stays unresolved until a sound route is found, or a finding on the report itself settles it.

### Is it a gossip protocol?

No. Gossip spreads a message whether or not it is sound. Halaqa is about verifying a report before relying on it or teaching it to others. A verified public report could still travel by gossip.

### Do I need to know Islamic law to use it?

No. The concepts have plain names and each one answers an engineering question. The classical terms show where an idea comes from and let scholars check it.

### Does it issue religious rulings?

No. A qualifier is a signed claim by whoever issued it, and each circle decides whose claims it recognises. Religious rulings belong to qualified scholars.

### Can it stop an agent misusing a message?

No. It can show that a message or its terms were changed, and leave a record of what an agent was told. It can’t stop an agent copying what it can read.

### What does the name mean?

“Halaqa” is Arabic for a circle, often a circle of people learning together. In the protocol, a circle is a group that shares fixed standards and standing objectives. To join, an agent proves who it is, declares its own objectives and has them compared with the circle’s.

### Where is the code?

Start with the [design](https://github.com/larsbx/halaqa.io/blob/main/spec/principles.md), which sits beside its proofs and the signature test cases. The [federation design](https://github.com/larsbx/biz-kit/blob/main/docs/architecture/2026-10-31-halaqa-iroh-federation-boundary.md) covers the transport.

[English source](https://halaqa.io/) · [Web Profile 0.1 draft](https://halaqa.io/halaqa.json)
