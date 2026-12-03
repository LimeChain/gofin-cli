# Document skeletons

One skeleton per kind of document. Names in angle brackets are placeholders. The examples use an
invented system, a note-taking app with a sync service, only to show the shape.

Contents: [README](#readme) · [Inputs](#inputs) · [Level 1](#level-1-context) ·
[Level 2](#level-2-containers) · [Level 3](#level-3-components) · [Level 4](#level-4-a-module) ·
[Gaps and backlog](#gaps-and-backlog) · [Mermaid notes](#mermaid-notes)

## README

```markdown
# <System> architecture

What this directory is: the target architecture, designed from required behaviour and quality
goals, not from the current code. Which scope it covers.

## Documents

| Document | Content | Status |
| --- | --- | --- |
| [00-inputs.md](00-inputs.md) | Purpose, boundary, actors, capabilities, goals, constraints, vocabulary | Agreed |
| [01-context.md](01-context.md) | C4 level 1: system context | Agreed |
| [02-containers.md](02-containers.md) | C4 level 2: containers | Draft, in review |
```

## Inputs

Each table has its own letter for its rows, chosen once and never reused for something else, so a
citation such as `Q2` or `K1` is unambiguous. Level 2 relationships use `C`, so do not give that
letter to a table here.

```markdown
# Architecture inputs

- Status: draft, not yet agreed
- Date: <date>

## 1. Purpose and scope
What the system is for.
**The system being designed**: what is inside the boundary. Everything else is an external system.
What this version includes, and what it leaves for the backlog.

## 2. Actors
| # | Actor | What they do | What they are trusted with |
| --- | --- | --- | --- |
| A1 | Writer | Writes and reads their own notes | Everything in their own notes |

## 3. External systems
| # | System | What it is used for | What is assumed about it |
| --- | --- | --- | --- |
| E1 | Identity provider | Signing writers in | It may be unreachable; it never sees a note |

## 4. Capabilities
(grouped under headings when there are many)
| # | Capability |
| --- | --- |
| P1 | Write and read notes on any of the writer's devices |

## 5. Quality goals
In priority order. Where two conflict, the higher one wins.
| # | Goal | Meaning |
| --- | --- | --- |
| Q1 | Notes are never lost | No failure, crash or conflict discards text a person wrote. |
| Q2 | Works offline | Every capability except sharing works without a connection. |

## 6. Constraints
### Hard constraints
| # | Constraint |
| --- | --- |
| K1 | Notes are stored on the writer's device first. |
### Soft constraints
| # | Consideration |
| --- | --- |

## 7. Vocabulary
| Term | Meaning |
| --- | --- |
| Note | One document a person writes. Has an identity that never changes. |
| Revision | The content of a note at one point in time. |

## Notes for later levels
Things noticed while agreeing the inputs that belong to a lower level. Use them there, then remove them.
```

Give goals and constraints meanings that can settle an argument. "Secure" settles nothing; "no
response, log or error exposes a credential to the caller" does.

## Level 1: context

The system is one box. Around it: the people who use it and the systems it talks to.

````markdown
# C4 level 1: system context

- Status: …
- Date: …

One paragraph: what the system is and who it serves.

## Context

```mermaid
flowchart LR
  writer["<b>Writer</b>"]
  notes["<b>Notes</b>"]
  idp["<b>Identity provider</b>"]

  writer -- "X1 notes written and read" --> notes
  notes -- "X2 sign-in" --> idp
```

### Elements
| ID | Type | Name | Description | Inputs reference |
| --- | --- | --- | --- | --- |
| `writer` | Person | Writer | Writes and reads notes | A1 |
| `notes` | System | Notes | Stores a writer's notes and keeps their devices in step | — |
| `idp` | External system | Identity provider | Signs writers in | E1 |

### Relationships
| ID | From | To | What flows | Trust |
| --- | --- | --- | --- | --- |
| X1 | `writer` | `notes` | Notes written and read | The writer is who the device's sign-in says |
| X2 | `notes` | `idp` | Sign-in requests, identity assertions | An assertion is trusted only when its signature verifies |

## Decisions
| Decision |
| --- |
````

The "Trust" column says what each side of a relationship assumes about the other. Keep it wherever
a boundary protects something the goals name; drop it for a system with no such boundary.

## Level 2: containers

A container is something that runs on its own or stores data: a binary, a service, a database, a
directory of files with an owner. Not a library, not a module.

```markdown
# C4 level 2: containers

- Status: …
- Date: …

## Containers

(flowchart: the containers inside the system boundary as a subgraph, the level 1 actors and
external systems outside it, numbered relationships. Several views over the same tables when one
diagram gets crowded: for example "View 1: normal use", "View 2: administration".)

### Elements
| ID | Type | Name | Technology | Responsibility | Does not |
| --- | --- | --- | --- | --- | --- |
| `app` | Container | App | Native desktop app | Lets the writer edit notes; works offline | Decide how revisions merge |
| `sync` | Container | Sync service | Service, Rust | Keeps a writer's devices in step | Read a note's content |
| `local_store` | Container | Local store | SQLite file, owned by the user | The notes on one device | — |
| `cloud_store` | Container | Cloud store | Object storage, service account only | The merged notes of every writer | — |

### Relationships
| ID | From | To | What flows | Trust |
| --- | --- | --- | --- | --- |
| C1 | `writer` | `app` | Edits (L1 X1) | — |
| C2 | `app` | `local_store` | Notes and their revisions | Same user; the file is theirs |
| C3 | `app` | `sync` | Revisions not yet synced; revisions from other devices | The service checks the device's sign-in on every request |
| C4 | `sync` | `cloud_store` | Merged notes | Only the service can reach the store |

## Flows
(only flows that cross containers, such as an install or a first sync)

## Decisions
| Decision |
| --- |
| Every edit is stored locally before it is sent anywhere, so losing the connection loses nothing. |
```

"Does not" states a container's limits: what it must never hold, decide or reach. Together with
"Trust" it is most of the security design at this level, and it is what lets a reader see a
container taking on too much. Say for each store who owns it and with which rights.

## Level 3: components

One file per container. Components are the parts of that container with one job each.

````markdown
# C4 level 3: <container> components

- Status: …
- Date: …

Components of <container> (`<id>` in [02-containers.md](02-containers.md)): one paragraph on what
it is and what starts it.

## Components

```mermaid
flowchart LR
  app["<b>App</b>"]
  subgraph sync["Sync service"]
    direction LR
    sy_receiver["<b>Receiver</b>"]
    sy_merger["<b>Merger</b>"]
  end
  cloud_store[("<b>Cloud store</b>")]

  app -- "SY1 revisions" --> sy_receiver
  sy_receiver -- "SY2 revisions of one note" --> sy_merger
  sy_merger -- "SY3 merged note" --> cloud_store
```

### Elements
| ID | Type | Name | Responsibility |
| --- | --- | --- | --- |
| `sy_receiver` | Component | Receiver | Accepts revisions from a signed-in device and checks their form. |
| `sy_merger` | Component | Merger | Combines revisions of one note into one history. Decides nothing about access. |

### Libraries
Shared code built into the components above; not components themselves.
| ID | Library | Used by | For |
| --- | --- | --- | --- |
| `lib_notes` | Note format library | Receiver, Merger | Reading and writing a note and its revisions ([04-note-format.md](04-note-format.md)). Also used by the app. |

### Relationships
Numbered in the order a sync uses them.
| ID | From | To | What flows |
| --- | --- | --- | --- |
| SY1 | `app` | `sy_receiver` | Revisions not yet synced; back come the revisions the device is missing (L2 C3) |
| SY2 | `sy_receiver` | `sy_merger` | The revisions of one note, in the order they were written |
| SY3 | `sy_merger` | `cloud_store` | The merged note, through the note format library (L2 C4) |

## <Lifecycles, formats or rules this container owns>
Sections as the container needs them: a lifecycle as a table of stages (stage, goal, result), a
message format as an example plus a table of fields, a list of what always holds.

## Flows

### Sync one device

```mermaid
sequenceDiagram
  participant app as App
  participant sy_receiver as Receiver
  participant sy_merger as Merger
  participant cloud_store as Cloud store

  app->>sy_receiver: revisions not yet synced
  sy_receiver->>sy_merger: revisions of one note
  sy_merger->>cloud_store: merged note (note format library)
  sy_merger-->>sy_receiver: what the device is missing
  sy_receiver-->>app: revisions from other devices
```

1. A revision the service already has is accepted again and changes nothing, so the app can send
   the same batch twice after a lost response.
2. If merging fails, nothing is stored and the app keeps its revisions for the next sync.
3. Two edits of the same paragraph are both kept. The service never picks a winner.

## Decisions
| Decision |
| --- |
| The service merges and never rejects a revision for being old, because rejecting would lose what a person wrote offline. |
````

Every container lists each library it uses, in its own Libraries table; the "For" cell may say who
else uses it. The library's contract is written once, in its level 4 document.

What to check in a level 3 document: every component has one job you can say in a sentence; every
responsibility level 2 gave the container landed on some component; no component exists only to
pass things on.

## Level 4: a module

Only for a module whose contract several parts rely on, or that is easy to get wrong. It describes
that module's contract and nothing else: its inputs and outputs, never how callers get or keep them.

````markdown
# C4 level 4: <module>

- Status: …
- Date: …

Code-level view of <module> (its ID, such as `lib_notes` for a library): what it is and who
builds on it.

## Files
(when the module owns files: a tree with owner and mode, and what each file is. Other sections as
the module needs them, such as the tables it stores or its typestates.)

## Types
| Type | Purpose | Fields |
| --- | --- | --- |
| `Revision` | The content of a note at one point in time. Cannot be changed once built. | Note identity, parent revisions, content, written at |
| `NoteError` | Why a note cannot be read, so the caller can tell the person what to do. | `Corrupt`, `NewerFormat` (found, expected) |

## Functions
| Function | Purpose | Inputs | Output | Used in |
| --- | --- | --- | --- | --- |
| `Note::open()` | Reads a note and checks its format version. | Path | `Result<Note, NoteError>` | [Merge](#merge) |
| `Note::merge(self, …)` | Adds revisions and returns the combined history. | Revisions | `Note` | [Merge](#merge) |

## Flows

### Merge

```mermaid
sequenceDiagram
  participant caller as Merger
  participant lib as Note format library

  caller->>lib: Note::open(path)
  lib-->>caller: Note, or NoteError
  caller->>lib: note.merge(revisions)
  lib-->>caller: Note
```

1. `merge` never fails for well-formed revisions: there is no input it has to refuse.

## Decisions
| Decision |
| --- |
````

Here the module is the subject, so it is a participant in its own flows. A state machine or a set
of typestates gets a `stateDiagram-v2` next to the types.

Describe types and functions in the idiom of the project's language, and let the compiler carry
rules where it can: states as types so an illegal call does not compile, constructors that check
once so a value that exists is valid, a closed set as an enum so a missing case is a build error.
A rule the type system enforces needs no sentence asking implementers to remember it.

## Gaps and backlog

```markdown
# Gaps (temporary)
| # | Note | Source |
| --- | --- | --- |
| G1 | Today the app writes to the cloud first and to disk second; the target is the reverse. | Level 2 review, <date> |

# Architecture backlog
| # | Item | Notes |
| --- | --- | --- |
| B1 | Sharing a note with another writer | Needs access rules the current scope does not have. |
```

`gaps.md` is temporary and is removed when the migration is done. `backlog.md` gives "why is X
not here?" an answer.

## Mermaid notes

- Node IDs are the table IDs: `sy_merger["<b>Merger</b>"]`.
- Put the relationship ID first in the edge label: `-- "SY2 revisions of one note" -->`.
- In a `sequenceDiagram`, message text must not contain a semicolon; use a comma or two messages.
- Use `->>` for requests and `-->>` for answers. Use `alt`, `opt` and `Note over` sparingly: when
  a diagram needs many of them, the notes below it are the better place.
- If you style nodes by type (person, container, external), say in the tables what each is. The
  colour is a convenience, never the only carrier of meaning.
