---
name: c4-architecture
description: >
  Design, extend or review a system's target architecture documents: a set of C4-model Markdown
  files in the repository (inputs, then context, containers, components and code-level contracts),
  each with tables, Mermaid diagrams, flows with notes and one-line decisions, agreed with the human
  one level at a time and checked by independent reviewers. Use this skill whenever the user asks to
  design, define, document, extend or restructure the architecture of a system or of one of its
  parts, to write or change one level of such a set (a container's components, a module's
  contract), to review those documents or map gaps against them, or to continue architecture work
  in a repository that already has them, even when they never say "C4". Also use it for new work
  in a repository that has such documents: a feature, an integration or a changed behaviour that
  adds or changes anything they describe includes updating them. Not for a one-off diagram, a
  README overview of existing code, or a code review of a change.
---

# C4 architecture

Write a target architecture the way a careful engineer would explain a system to a colleague: what
it must do and why, then its parts from the outside in, one level at a time. The result is a small
set of Markdown documents the human has agreed and that an implementer, human or agent, can build
from without asking what was meant.

Three things make the method work, and most rules below follow from them:

- **The inputs decide.** Goals in priority order, constraints and a vocabulary are agreed first.
  Every later choice is justified by them, and a disagreement is settled by pointing at them.
- **One level at a time, agreed before the next.** A lower level builds on the one above. Writing
  three levels at once means rewriting three levels when the top one changes.
- **The human owns the design.** You draft, argue and check. They decide.

If the repository has its own instructions for architecture documents (in `AGENTS.md`, `CLAUDE.md`
or the architecture README), they win over this skill wherever they differ.

## What you produce

```
docs/architecture/
├── README.md                    index: one row per document with its status
├── 00-inputs.md                 purpose, boundary, actors, capabilities, goals, constraints, vocabulary
├── 01-context.md                C4 level 1: the system and what surrounds it
├── 02-containers.md             C4 level 2: what runs and what stores
├── 03-components-<container>.md C4 level 3: one file per container
├── 04-<module>.md               C4 level 4: only for crucial, unintuitive or tricky modules
├── backlog.md                   what is deliberately left for later
└── gaps.md                      temporary: differences from today's code, migration-only steps
```

Create a file when it has content: the README with the inputs, `gaps.md` with the first gap.
`references/levels.md` has the skeleton of every document; read it before you write or change one.

## The stance

- **Design from required behaviour, not from the code that exists.** The target is what the system
  should be. Read existing code and documents to learn what the system does and to propose inputs,
  but a difference between today's code and the target is a row in `gaps.md`, added when you
  notice it. It is never a reason to bend the design, and never text in a level document: a
  sentence that only makes sense to someone who knows the old code belongs in `gaps.md`.
- **Do not over-engineer.** Every component, check, field, state, command and rule must add
  protection or value that someone can name, weighed against the project's goals in their order.
  When the human asks "does this add anything?", answer honestly, including "no".
- **State trust as trust, and enforcement by naming who enforces.** "The maintainer signs
  releases" is an assumption about a trusted actor; write it that way. "Refuses to run in CI"
  words the same assumption as a prohibition and pushes an implementer to build a check nobody
  asked for. Where the design does rely on something being enforced, name the element that does it.
- **Write timeless statements.** A document says what the design is, not how the conversation got
  there. No "previously", "we changed", "as discussed". History is in git.
- **Each document describes its own level.** Its inputs and outputs, not the machinery of the
  level above or below.

## Order of work

1. **Read first.** The project's instructions, the architecture README, the inputs, every level
   above the one you are about to touch, in full, and the documents at the same level that use the
   same elements or libraries. Editing a level without the ones above in your head is how
   contradictions get in.
2. **Inputs**, with the human, until they agree them. Do not start level 1 before. In a repository
   that has code but no inputs, read its documents and entry points and propose a draft: where the
   system's boundary is, who uses it, what it must be able to do. Mark what you inferred, so they
   can check it. Goals, their order and the constraints are the human's to decide.
3. **Level 1, then level 2.** Each agreed before the next.
4. **Level 3, one container at a time**, starting with the containers that have the fewest
   dependencies, so later ones can refer to what they introduce.
5. **Level 4 only where a module is crucial, unintuitive or tricky**: a shared library several
   containers rely on, a format several containers read, a state machine. Most modules never get
   one, and a format only one container owns stays in that container's level 3. Write a level 4
   with the first level 3 document that needs it, and extend it as later containers add to it.
6. **Migration planning** only after the target is agreed.

When a lower level shows that a higher one is wrong, stop and deal with the higher one first. If
the human has agreed it, propose the change and wait; if it is still your draft, correct it and say
so. Do not carry on with the lower level on the old assumption, and never let two levels disagree
"for now".

## New work on a system that has an architecture

The documents describe the system as it is meant to be, so work that changes what they describe
is not done until they say so again. A feature, a new integration or a changed behaviour includes
its architecture change.

- **Find what it touches, from the top down.** A new capability, actor, external system or term
  changes the inputs. A new program or store, or a new path between two, changes level 2. A new
  job inside a container, or a changed flow, changes its level 3. A changed contract of a shared
  module changes its level 4. Start at the highest level affected and work down, as in the order
  above.
- **Change everything that states it**: the table rows, the diagrams that show them, the flows and
  their notes, the decisions, and the status line and README row.
- **Add a decision** where the work chose between alternatives, and rewrite one it overturns.
- **Keep the lists true.** An item taken from `backlog.md` leaves it. A gap the work closes leaves
  `gaps.md`.
- **Agreed text is still the human's.** Present the document changes as a proposal, marked as a
  draft in the status line until they agree.
- **Nothing to change is a valid result.** Work that stays inside one component and alters no
  element, relationship, flow, contract or decision needs no edit. Say that you checked.

## The inputs document

`00-inputs.md` is what everything else is measured against: purpose and scope, the boundary of the
system being designed, actors, external systems, capabilities, quality goals in priority order,
constraints and vocabulary (skeleton in `references/levels.md`). Three rules carry the weight:

- **Rows have IDs** (`Q3` for a goal, `K7` for a constraint), so a level document can cite the row
  a choice depends on. Cite it where a reader would otherwise ask "why?".
- **Vocabulary has one meaning per term**, and level documents use the terms exactly. Code and
  older notes may use other words: translate them before they reach a level document. A new term
  goes into the vocabulary before any level document uses it.
- **A change to the inputs is a real decision.** Propose it to the human; never adjust the inputs
  quietly to make a lower level fit.

## Rules for every level document

- **Header**: `# C4 level N: <subject>`, then `- Status:` and `- Date:`. The status says in words
  what is agreed and what is still a draft: "agreed", "draft, not yet reviewed by the human",
  "agreed for X; Y is a draft in review".
- **Tables are the source of truth; diagrams are views of them.** In a structure diagram every
  node has a row, in this document or at a level above, and every edge has a relationship row.
  One row may cover a request and its answer, or several edges that carry the same thing. When a
  diagram and a table differ, the table is right and the diagram is a bug.
- **IDs.** Every element has a short ID (`store`, `cli`, `in_downloader`). Diagram node IDs are
  the table IDs, and an element keeps its ID at every level. Components carry their container's
  prefix; libraries are `lib_*`.
- **Relationships are numbered in the order data moves through the main flow** (`C1`, `C2` at
  level 2; at level 3 a prefix per container that no other container uses, such as `IN1`), so a
  reader can follow a flow through the diagram by number. Where a diagram holds several flows,
  number one after another. Where it helps the reader, a relationship says which one of the level
  above it realizes (`L2 C5`).
- **When IDs change**: rows of the inputs, the backlog and the gaps are never renumbered; a removed
  row leaves a hole. Relationships may be renumbered to keep flow order. Whenever you rename,
  remove or renumber an ID, search the architecture documents for it and update every mention.
- **Several views of one level.** When one diagram gets crowded or covers separate modes (normal
  use, administration, release), draw several views over the same tables. The tables stay single
  and the numbering continues across views.
- **Elements defined at a higher level appear in a lower diagram without a row.** A level 3
  elements table lists that container's components and anything first introduced there.
- **Shared libraries are code built into components, not components**, so drawing them in a
  level 3 diagram shows boxes that do not run. List them in a "Libraries" table, each named
  "<job> library", and name the
  library in each relationship and flow step that goes through it. Every container lists the
  libraries it uses; a library's contract lives in its level 4 document, where it is the subject.
- **Name components after the job they do**, as an agent noun: "Downloader", "Service manager",
  "Session verifier". A topic ("Service registration") or a layer ("Utils") does not tell a reader
  what the component is responsible for.
- **Never carry meaning only by colour, line style, grouping or position.** Diagrams are read as
  text by agents and in plain renderers; if a dashed line means something, a sentence says what.
- **Mermaid in Markdown**: `flowchart` for structure, `sequenceDiagram` for flows,
  `stateDiagram-v2` for states.
- **Keep it short.** A reader should get through a level document in one sitting. Cut what the
  tables already say.

## Flows and notes

Every document that describes behaviour has a "Flows" section: level 3 and level 4 always, level 2
where a flow crosses containers, level 1 rarely.

- One sequence diagram per **main use**, showing the path where things go right. Its participants
  are elements from the tables, of this level or above, under their IDs. Split one element into
  two participants only when the flow needs it, such as the installed and the new version of the
  same program. Messages need no numbers; they must agree with the relationships they travel on.
- Under each diagram, **numbered notes** carry what a diagram cannot: what happens when a step
  fails, what is safe to run again, what is never done, why a step sits where it does. One note
  such as "anything that fails before the last step stores nothing" replaces a diagram per failure.
- No diagram per failure path, and no flow for a use that is another flow with one step changed:
  say so in a note.
- At level 4 a flow is the sequence of the module's **functions a caller triggers**, in order.
  What each function is for stays in the functions table.

## Decisions

Every level document has a "Decisions" table: one column, one row per decision. There are no
separate decision records.

- A row is **a timeless sentence or two that carries its reason**: "The service merges and never
  rejects a revision for being old, because rejecting would lose what a person wrote offline."
- A row earns its place only if **there was a real alternative**. Restating what a component does
  is not a decision.
- A decision the human reversed is **rewritten to the outcome**, not kept beside its replacement.
- Risks the human accepted, and mitigations they declined, are decisions too: write them down so
  the next agent does not propose them again.

## Working with the human

There are two ways to work, and the human chooses. When they have not said, work together.

- **Together, in small chunks.** Agree the goal of a step, draft one section, present it, and wait
  for their review before the next. Use this for the inputs, levels 1 and 2, and anything central
  or contested: a whole document delivered at once gets skimmed, and the mistakes in its first
  table are by then built into its last.
- **A whole document, when they ask for one.** Draft it, have it reviewed independently (below),
  adjust it, and then present it with the status "draft, reviewed and adjusted; not yet reviewed
  by the human". This suits a bounded document whose levels above are agreed.

In both:

- **Collaborate; do not apply comments blindly.** For each comment say whether you agree and why,
  what follows from it, and what else would work. Push back when a suggestion has a cost. They are
  relying on you to notice what they did not.
- **A direct instruction settles the change it names.** "Remove the Verifier" is applied, with one
  line on what the Verifier was for and what now does its job, if anything must. If removing it
  gives up something the goals name, or changes text they agreed elsewhere, say that first and
  let them confirm.
- **Agreed text is theirs.** For any other change to a document the human has agreed, propose it
  and wait. Your own draft you may correct directly; say what you changed.
- **Answer numbered replies point by point**, in their numbering.
- **List separately anything you added that was not asked for**, so it can be checked.
- **Refer to decisions, gaps and backlog items by name**; people do not remember IDs.
- **Commit and push only when asked.**

## Independent review

A reviewer who did not write a document reads it without your assumptions. Run a review when the
human asks for one, and before you present a whole document you drafted on your own. Do not run
one per section while working together. `references/review.md` has the brief and how to handle
what comes back.

## Before you report

- **Render every Mermaid diagram you changed** and look at it. `scripts/render-mermaid.sh` in this
  skill's folder takes a document and prints where it wrote the images: an ignored folder of the
  repository when there is one, otherwise a temporary one. A diagram that does not render, or
  renders unreadably, is not done. Never commit the images.
- **Diagram against table**: nodes and edges have their rows, same IDs, same numbers.
- **Coverage**: every responsibility the level above gave this element landed somewhere in it.
- **Vocabulary**: no term a level document uses is missing from the inputs.
- **Levels agree**: what you changed does not contradict the level above or a sibling, and every
  ID mentioned elsewhere still exists.
- **Links and status**: links resolve; the status line and the README row say what is now true.

Then report what changed, what you checked, what you added unasked, and what is still open.
