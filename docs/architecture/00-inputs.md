# Inputs: what GoFin must do and how well

- Status: agreed pending final review — sections 1–7 agreed; vocabulary grows as later levels introduce terms
- Date: 2026-11-06

This document is the design-independent basis for GoFin's architecture. Every later decision should trace back to it. It does not describe today's code.

## 1. Purpose and MVP boundary

### 1.1 Purpose

GoFin carries out a user's financial intents on centralized exchanges, blockchains and on-chain protocols. The intent can come directly from a human or from an agent acting for them. GoFin keeps secrets inside a protected boundary the agent can never reach, and enforces the human's authorization independently of whoever submitted the intent.

### 1.2 The system being designed

Everything GoFin ships and runs on the user's Mac. Everything else is an external system.

### 1.3 In the MVP

- Intents and operations as the fundamental building blocks.
- Reads (information intents).
- Writes: execution intents serviced by one operation or by several in order.
- Authorization: per-intent human approval, protected Yolo, development approval in the development environment.
- Observation of submitted intents to their outcomes.
- Discovery.
- Connections and human-only configuration.
- Installation, update and uninstall.
- The development environment.
- Analytics.
- The companion skill.

### 1.4 Backlog

Designed for, not designed now; added one at a time after the MVP foundation. See [backlog.md](backlog.md).

## 2. Actors

Humans and agents submit the same intents. They differ in authority: only a human can authorize execution intents (Touch ID or enabling Yolo) and submit system intents that need elevated privileges (sudo). The response format — human-readable or the stable machine contract (`--json`) — is a choice the caller makes, not a property of the actor.

| Actor | Who | What they do with GoFin | Primary use, for optimization |
| --- | --- | --- | --- |
| Agent | An AI agent acting for the human | Submits information and execution intents and system intents that need no elevated privileges; observes their outcomes and continues the task. Cannot authorize execution, cannot submit system intents that need elevated privileges, never sees secrets. | **Primary user** of information and execution intents. |
| Human user | The person who owns the accounts and funds | Can submit intents of every kind. Authorizes execution intents or enables Yolo. Submits system intents that need elevated privileges: connections, Yolo, install, update, human-only venue configuration. Acts at a venue when the venue requires it (e.g. confirming a withdrawal in an exchange app). | **Primary user** of system intents and authorization. Direct use of information and execution intents is supported but not optimized for. |
| Developer | A human or agent building and testing GoFin | Uses the development environment with disposable credentials and automatic development approval. Never touches the protected installation. | Development and verification. |
| Maintainer | A human who releases GoFin | Starts releases, which then run automatically; holds the root key and performs key ceremonies (generating keys, certifying release keys, revoking keys): once to set up release trust, and afterwards only to rotate or revoke a key; never per release. | Releases and release trust. |

## 3. External systems

| # | Group | Systems | What GoFin uses them for | Design note |
| --- | --- | --- | --- | --- |
| E1 | Blockchains (through RPC providers) | EVM chains (Ethereum, Base, Arbitrum, Optimism, Polygon, Avalanche, HyperEVM, …) and Solana | Reading state, submitting signed transactions, observing inclusion and effects | Blockchains are integrated through an abstraction that makes onboarding a new network quick and easy. |
| E2 | Exchanges | Binance, Coinbase (Advanced, Exchange, International), Kraken (Spot, Futures), Hyperliquid | Reads, orders, transfers, withdrawals and deposits, account configuration | Maximize use of CCXT. |
| E3 | Non-blockchain APIs | Quoting services (Jupiter, Uniswap API / UniswapX, bridge quote APIs); app and protocol APIs and MCPs (e.g. Aave MCP, bridge status and attestation APIs); market data (price sources, token lists and metadata) | Quotes and provider-built transactions or orders, protocol and bridge state, best-effort USD display, token identity and decimals | Like blockchain RPCs, these are building-block integrations for fulfilling an intent. |
| E4 | Analytics service | GoFin's analytics endpoint | Optional anonymous usage and error reporting | |
| E5a | Release site | The stable install URL (today GitHub Pages) | First install: the bootstrap install script, which carries the hash of each platform's archive. Update discovery: one "latest release" pointer per major version, and the revocation list | For first installs the bootstrap script is trusted only through HTTPS; for updates the pointer is a hint. |
| E5b | Release artifacts | Where release files are published (today GitHub Releases) | The signed manifest, its signature, the release-key certificate and the per-platform archives | Never trusted for content: everything is verified against the manifest signature. |
| E6 | Execution authentication provider | macOS biometric authentication (Touch ID) | The human authorizing execution intents | Other providers are a backlog item (B4). |
| E8 | Operating system (macOS) | sudo, terminal and SSH session identity, launchd service management, file-system permissions | Elevated human authentication and human-presence checks for system intents; running the protected service; protecting GoFin's root-only state, including secrets | Secrets are stored by GoFin itself in its root-only store; external secrets storage providers (e.g. Keychain, 1Password) are a backlog item (B5). |
| E9 | GitHub | Source repository and CI (GitHub Actions) | Holds the code and the public release-trust files (root public keys, release-key certificates, revocation lists); builds releases; holds the release key as a CI secret | Also hosts the release site and release artifacts today; those are listed separately by role. |
| E10 | Secret manager | The maintainer's secret manager, with a command-line tool | Holds the root and release private keys; receives a new key through a pipe; injects a key as an environment variable into one signing tool command; the maintainer loads the CI secret from it | Only the maintainer has access; it is never made available to CI. |

## 4. Capabilities

Grouped by intent kind. Each intent also declares the privilege it needs (section 7); kind and privilege are separate attributes.

### Information intents

| # | Capability |
| --- | --- |
| I1 | Discovery: list available actions; explain and show the schema of each, including its contract (required and optional bounds, what is checked before authorization, how outcomes are observed). |
| I2 | Reads: account and venue state (balances, positions, open orders); market data and quotes; protocol state; a portfolio snapshot across accounts with explicit coverage and incomplete results. |
| I3 | Observation: a submitted intent's current outcome by its identity, bounded waiting for a change, optional verification of a caller-supplied external venue reference hint, both sides of a transfer, and listing the open intents: those with something sent that has not reached a final outcome, or with one operation executed and a later one not. An intent that sent nothing is not listed. |

### Execution intents

| # | Capability |
| --- | --- |
| X1 | Writes, each serviced by one operation or by several in order, across the action families: withdraw, deposit, transfers between own accounts, swaps, spot orders, perpetual orders, lending (supply, withdraw, borrow, repay), vaults and yield, liquidity positions, claims, token approvals, cancels and edits, account settings. Families are examined in detail at the container and lower levels. |
| X2 | Execution authorization: human approval through the execution authentication provider (Touch ID), Yolo (standing authorization granted beforehand by the human through a system intent, bounded by each action's terms), or development approval (automatic, present only in development builds, never in release binaries). |
| X3 | Continuing a submitted intent: the caller names an intent submitted earlier by its identity; the system decides between observing it and trying again. |
| X4 | Dismissing an open intent that is not in progress: changes how it is listed, never a financial fact. |
| X5 | Preview: an execution intent carried through every check before authorization and then stopped. Nothing is authorized or executed; the outcome states what would be authorized, with its fees and timing. Needs no privilege. |

### System intents

| # | Capability |
| --- | --- |
| S1 | System authorization: elevated human authentication (sudo through the operating system) for system intents that change protected state. |
| S2 | Connections and credentials: enroll, rotate and remove exchange, wallet and pricing connections; generate wallets. |
| S3 | Human-only venue account configuration: e.g. portfolios and profiles, subaccounts, margin settings, address books (saved withdrawal addresses), builder fees, sessions, abstraction modes, referrals, vault creation, exports and reports. |
| S4 | Modes: enable, disable and inspect Yolo. |
| S5 | Service lifecycle: install, readiness check, update, repair, uninstall. |
| S6 | Analytics: control and inspect whether reporting happens; report when allowed. |
| S7 | Companion skill: install, refresh, remove and inspect. |
| S8 | Development environment: start, stop and reset; import disposable credentials; owned forks and fixtures. |
| S9 | System reads: connection lists and status, mode status, readiness and configuration status. |

### Maintainer capabilities

Not intents: performed by the maintainer with GoFin's release tooling, outside any installation.

| # | Capability |
| --- | --- |
| M1 | Release: build, describe, sign and publish a release. |
| M2 | Rotate the release key. |
| M3 | Revoke a release key; the revocation is published with the next release, signed by a new release key. |
| M4 | Rotate the root key. |

## 5. Quality goals

### 5.1 Underlying themes

| # | Theme | Goals that follow from it |
| --- | --- | --- |
| T1 | Access to secrets requires human verification. Secrets must be secure, and the human must understand and trust an authorization prompt that comes from GoFin, not from the agent. | Secrets never leave the protected boundary; independent enforcement of the human's intent; clear authorization prompts |
| T2 | GoFin saves time; it never prolongs it. Delegating a task to an agent must not take significantly longer than doing it manually. | Never brick; one authorization per intent; fast end to end; responsiveness. Multi-operation intents and plans also come from this theme. |
| T3 | We optimize for the agent. Letting the agent learn and act quickly lets it do a better job for its human, which supports T2. | Predictable machine contract; current agent guidance |
| T4 | Checks and results are done as well as possible without majorly sacrificing T1–T3. | Best-effort bounds after authorization; honest results |

### 5.2 Goals in priority order

Where two goals conflict, the higher one wins unless a decision record says otherwise.

| # | Goal | Meaning |
| --- | --- | --- |
| Q1 | Secrets never leave the protected boundary | No intent, response, log or failure path exposes a secret to the agent or the CLI. A design may add friction to protect secrets; it never trades secret safety for convenience. |
| Q2 | Never brick | No operation, record or observation failure makes GoFin unusable in a way that requires uninstalling it or a developer fixing it, and none blocks unrelated work. Every operation reaches a known outcome or an honest, non-blocking "unconfirmed". Recovery is observation, never a developer task. A safety check may refuse the operation it protects but never blocks unrelated work. |
| Q3 | Independent enforcement of the human's intent | GoFin, not the agent, checks each intent and its operations against its bounds up to and including authorization. After authorization GoFin executes exactly what was authorized; no other party, including the agent, can change it. |
| Q4 | One authorization per intent | Ideally exactly one. A second authorization is acceptable only where Q1 or Q2 is at stake. Checks before authorization never justify an extra authorization: they are what makes one sufficient. |
| Q5 | Clear authorization prompts | The human understands what they are approving. Together with Q1 and Q3 this forms the secure human contract: secrets are safe, and GoFin, not the agent, describes what is being approved. Without understanding, the other two are wasted. |
| Q6 | Fast end to end | The whole intent — before and after authorization — completes in about the time a human would take manually, or less. Operations are efficient with the right trade-offs: no over-engineered or over-secured paths, and no excessive external calls (hundreds of RPC requests for one intent cause rate limiting and waiting). |
| Q7 | Predictable machine contract | Stable schemas, structured outcomes and an explicit next action, so an agent can always tell what happened and what to do next. |
| Q8 | Responsiveness | Reads and observations return quickly with bounded external calls. |
| Q9 | Best-effort bounds after authorization | Between authorization and execution, external conditions may change. A payload prepared before authorization is sent as it is, without checking its bounds against changed conditions again. One built after authorization is prepared on fresh facts and sent only if it is within the authorized terms. GoFin reports where the result differs from what was assessed. |
| Q10 | Honest results | Outcomes and discovery state what is known and what is not: incomplete observations, uncapped fees, estimates versus enforced bounds. |
| Q11 | Current agent guidance | The companion skill stays up to date and, together with discovery, lets the agent find what it needs and do its job efficiently. |
| Q12 | Focused testability | Every flow can be exercised against controlled fixtures and owned forks through its real boundaries. Tests target what matters; an exhaustive suite that stalls development is a failure of this goal, not a success. |
| Q13 | Modern CLI experience for humans | Humans using the CLI directly get a standard, modern command-line experience: timely progress and status indicators, color, clear messages. |

## 6. Constraints

### 6.1 Hard constraints

Not revisited during the design unless a decision record changes them.

| # | Constraint |
| --- | --- |
| K1 | Platform: macOS only for now. Linux support is a backlog item. |
| K2 | Implementation: Rust for GoFin itself; native macOS code (Swift) only where the operating system requires it, such as the approval prompt. |
| K3 | Local, single-user installation: a protected service on the user's Mac is the only holder of secrets and the only signer. The user-facing CLI runs without elevated privileges. |
| K4 | OS-provided authentication only: execution authorization uses the operating system's biometric prompt; system authorization uses fresh sudo and exact terminal confirmation. Disabling Yolo needs no confirmation. No custom approval or credential dialogs. |
| K5 | CLI contract: terminal-driven; `--json` is a stable, non-interactive contract with no prompts, animation or color. |
| K6 | The agent orchestrates. GoFin runs no scheduler and no background workflow runner, and does no work outside a command. It never sends again a payload that may have reached the external system. Within a command it may retry an operation under the intent's authorization: when the earlier attempt provably cannot execute, or, where the external system allows it, with a payload that takes the earlier one's place, such as a transaction with the same nonce. An intent serviced by several operations is a predefined sequence, not open-ended orchestration, and does not violate this. |
| K7 | Bounds are checked up to authorization. A payload prepared before authorization is sent as it is. One built after it is prepared on fresh facts and sent only if it is within the authorized terms. Differences are reported. |
| K8 | No personal USD limits, balance reservations or accounting gates spanning intents in the MVP. Personal limits are a backlog item. |
| K9 | Yolo is enabled and disabled only by the human through the protected path, and is bounded only by each intent's own terms. |
| K10 | Automatic development approval exists only in development builds, never in release binaries. |
| K11 | Exchanges are integrated through CCXT-supported behavior; custom exchange code only for missing behavior or demonstrated incompatibility with GoFin's exactness requirements. |
| K12 | Durable upgrades: upgrades preserve credentials, history, pending operations and historical authorizations through versioned migrations that survive interruption. |

### 6.2 Soft constraints and considerations

Followed by default, but weighed against the quality goals. Applying them must never cause bricking, slowness or poor experience; where they would, the quality goals win and a decision record states the trade-off.

| # | Consideration |
| --- | --- |
| C1 | Exactness: exact quantities and explicit asset, network and account identities. |
| C2 | No replay: the submission identity is durable before dispatch, and a payload whose outcome is uncertain is observed, never submitted again. An operation is retried only as K6 says. |

## 7. Vocabulary

| Term | Meaning |
| --- | --- |
| Intent | The input model of the system: what a user asks GoFin to do. Every intent has an `action` that identifies what is requested, a set of **required bounds** (the minimum the action needs) and optional **additional bounds**. All user requests are described as intents where possible. For design purposes intents fall into three kinds: **information** (reads, discovery), **execution** (withdraw, swap, …) and **system** (connections, Yolo, analytics, install, update, uninstall). The kinds are design vocabulary only and do not appear in the CLI interface. |
| Action (`action`, action ID) | The identifier of what an intent requests, e.g. `uniswap.swap` or `binance.withdraw`. Used informally to mean an intent, never an operation. |
| Intent definition | The one description of an intent GoFin supports: its `action`, its required and optional bounds, the commands it accepts, the privilege it needs and the shape of its outcome. The intent definitions together are the intents catalog. It does not say how the intent is carried out, or by which container. |
| Responsible container | The container that carries out an intent and produces its outcome. Every intent has exactly one. The CLI knows which and gets the intent there; the responsible container alone knows which operations service the intent. |
| Command | What the caller asks GoFin to do with an intent: `read` (answer an intent that changes nothing), `preview` (carry an execution intent through every check before authorization and stop), `execute` (carry out a new intent), `continue` (go on with an execution intent submitted earlier), `observe` (report the current outcome of one) or `dismiss` (stop listing an open one that is not in progress). `continue`, `observe` and `dismiss` name the intent by its `action` and its identity and carry no bounds. For reads and execution intents the caller writes the command first, before the `action`. Discovery and system intents each have exactly one command, so it is implied and not written. The command travels with the intent to the responsible container, which decides what it means for that intent. Each intent definition states the commands it accepts. |
| Bounds | Constraints an intent places on how it may be serviced. Required bounds must be present; additional bounds are optional. |
| Privilege | What an intent requires to be executed: none, execution authorization, or system authorization. Declared per intent and independent of its kind. `execute` and `continue` need the intent's privilege; `read`, `preview`, `observe` and `dismiss` need none. |
| Operation | What the system actually executes to service an intent: a transaction, an order, a transfer. An intent is serviced by one operation or by several, carried out in order. In plans (backlog) some bounds may be set later, and creating a plan is itself an intent. |
| Attempt | One pass of an operation through its lifecycle: its preparation and its execution. An attempt that reaches execution has its own submission identity, stored before anything is sent. Preparation sends nothing and can be repeated freely; a new attempt of an operation is a retry: after the earlier one failed, or, while it may still execute, with a payload that takes its place. |
| Preparation | The part of an operation's lifecycle that sends nothing: collecting facts, deciding, building the payload and simulating it. |
| Terms | What an authorization covers: the intent's bounds and the limits derived for them when the intent is prepared, such as the maximum fee. |
| Authorization | The record that an execution intent was authorized: by whom (the human, Yolo or development approval), for which terms, and until when. It belongs to the intent and covers every operation and attempt the intent needs, as long as each conforms to those terms. |
| Execute | Carrying out an intent. `execute` always starts a new intent, with its bounds. `continue` goes on with an intent submitted earlier: the system decides whether to observe it (a previous attempt may have reached the external system) or retry it (the previous attempt cannot execute, or the operation can take its place). Each attempt keeps an internal durable record so a submitted payload is never sent twice. |

## Notes for later levels

Collected while defining the inputs; to be used at the container, component and flow levels.

- The CLI handles intents in three ways: (a) answers directly (e.g. discovery and help); (b) dispatches to the broker and relays the result; (c) replaces itself with an elevated-privilege process (`exec`) for anything requiring sudo.
