# C4 level 3: broker service components

- Status: agreed
- Date: 2026-12-03

Components of the broker service (`broker` in [02-containers.md](02-containers.md)): `gofin-broker`, the root service that holds secrets, signs, and carries out the intents the CLI sends it.

## Components

```mermaid
flowchart LR
  classDef container fill:#438dd5,stroke:#2e6295,color:#ffffff
  classDef component fill:#85bbf0,stroke:#5d82a8,color:#000000
  classDef external fill:#8a8a8a,stroke:#6b6b6b,color:#ffffff

  cli["<b>CLI</b>"]:::container
  installer["<b>Installer</b>"]:::container
  os["<b>Operating system</b>"]:::external

  subgraph broker["Broker service (gofin-broker)"]
    direction LR
    br_request_server["<b>Request server</b>"]:::component
    br_intent_manager["<b>Intent manager</b>"]:::component
    br_operation_manager["<b>Operation manager</b>"]:::component
    br_authorizer["<b>Authorizer</b>"]:::component
    br_adapters["<b>Adapters</b>"]:::component
    br_signer["<b>Signer</b><br/>one per connection"]:::component
    br_reader["<b>Reader</b>"]:::component
  end

  store[("<b>Protected store</b>")]:::container
  approval_helper["<b>Approval helper</b>"]:::container
  chains["<b>Blockchains</b>"]:::external
  exchanges["<b>Exchanges</b>"]:::external
  apis["<b>Non-blockchain APIs</b>"]:::external
  user_state[("<b>User-level state</b>")]:::container
  analytics["<b>Analytics service</b>"]:::external

  os -- "BR1 starts on<br/>connection" --> br_request_server
  cli -- "BR2 request / response<br/>(user socket)" --> br_request_server
  br_request_server -- "BR3 execution intents,<br/>listing open ones" --> br_intent_manager
  br_intent_manager -- "BR4 intents, operations,<br/>authorizations, Yolo state" --> store
  br_intent_manager -- "BR5 prepare, execute,<br/>observe an operation" --> br_operation_manager
  br_operation_manager -- "BR6 creates one for<br/>a connection" --> br_signer
  br_operation_manager -- "BR7 venue functions<br/>for each stage" --> br_adapters
  br_adapters -- "BR8 reads,<br/>transactions" --> chains
  br_adapters -- "BR8 reads, orders,<br/>transfers" --> exchanges
  br_adapters -- "BR8 quotes,<br/>state, data" --> apis
  br_adapters -- "BR9 sign,<br/>authenticate" --> br_signer
  br_signer -- "BR10 a connection's<br/>secret" --> store
  br_intent_manager -- "BR11 terms /<br/>authorization" --> br_authorizer
  br_authorizer -- "BR12 Yolo state" --> store
  br_authorizer -- "BR13 approval<br/>request" --> approval_helper
  br_operation_manager -- "BR14 attempts" --> store
  br_request_server -- "BR15 information intents,<br/>system reads" --> br_reader
  br_reader -- "BR16 venue and<br/>protocol reads" --> br_adapters
  br_reader -- "BR17 creates one for an<br/>authenticated read" --> br_signer
  br_reader -- "BR18 connections,<br/>Yolo state" --> store
  installer -- "BR19 readiness<br/>check" --> br_request_server
  br_request_server -- "BR20 analytics<br/>settings" --> user_state
  br_request_server -- "BR21 usage<br/>and errors" --> analytics
```

### Elements

| ID | Type | Name | Responsibility |
| --- | --- | --- | --- |
| `br_request_server` | Component | Request server | The broker's entry point. Accepts a connection on the user socket, checks that the caller is the human's user, or root for the installer's readiness check, reads one request and checks it with the intents library, passes it to the component that carries it out, and writes the response. Execution intents and the intent that lists the open ones go to the Intent manager; everything else goes to the Reader. Reports usage and errors through the analytics reporter library, when the analytics settings of the human's user allow it. |
| `br_intent_manager` | Component | Intent manager | Runs an execution intent's lifecycle: prepares it, has it authorized, and carries out its operations in order. The lifecycle is written once. Each intent has one implementation here, which says only what differs between intents: which operations it takes and in which order, which of the intent's bounds apply to each, the check of bounds that span several, and how the intent's result is put together. Compares what each prepared payload does at most with the authorized terms. Keeps the intent's records and computes its outcome. Also dismisses an intent on `dismiss`, and serves the intent that lists the open ones. The only caller of the Operation manager. |
| `br_operation_manager` | Component | Operation manager | Runs one operation's lifecycle for the Intent manager. The order of the stages, storing the attempt before anything is sent and recording what is observed are written once. Each operation has one implementation here, which says what its stages do: which facts, which decision, which payload, and how it is simulated, sent and observed, using the functions of the adapters it is given. Creates the Signer for the connection the operation acts through and hands it to the adapter functions that sign or authenticate. Its preparation returns, with the payload, what the payload does at most: the amounts it moves, the least it gives back, the most it can cost and until when it can be sent. An operation several intents need, such as a token approval, is implemented once. Decides nothing about authorization. |
| `br_authorizer` | Component | Authorizer | Obtains an authorization for the terms the Intent manager gives it: from Yolo when it is on, from development approval in a development build, and otherwise from the human, by starting the approval helper with the intent's action and terms. |
| `br_adapters` | Component | Adapters | One adapter per venue or protocol: the functions for talking to it, such as reading state, getting a quote, encoding a payload, simulating it, sending it and fetching evidence. An adapter decides nothing: stages, bounds and decisions belong to the operations. It reads nothing from the store: the connection's public details, such as its address, and the Signer are handed to it. Operations and the Reader build on these functions, and one operation may use several adapters. Blockchains are reached through one abstraction over networks, exchanges through CCXT. |
| `br_signer` | Component | Signer | Holds one connection's secret, in memory only, and signs a payload or authenticates a request with it. The Operation manager creates one for the connection an operation acts through and hands it to the adapter functions that need it; the Reader does the same for a read that must be authenticated. Creating one is the only place the broker reads a secret from the store, and secrets never leave the broker. |
| `br_reader` | Component | Reader | Answers intents that change nothing: venue and protocol reads through the functions of the adapters, with a Signer where the venue wants the read authenticated, and system reads: connections and Yolo status from the protected store, version and readiness from the running broker itself. Stores nothing. |

### Libraries

Shared code built into the components above; not components themselves.

| ID | Library | Used by | For |
| --- | --- | --- | --- |
| `lib_intents` | Intents library | Request server, Intent manager, Operation manager, Reader | The catalog of intents and the shapes they share ([04-intents.md](04-intents.md)): decoding and checking a request, the typed bounds of each action, and the outcome each returns. |
| `lib_domain_types` | Domain types library | Every component | The value types bounds and outcomes are made of: exact quantities and explicit asset, network and account identities. |
| `lib_store` | Protected store library | Intent manager, Operation manager, Authorizer, Signer, Reader | Typed access to the protected store ([04-protected-store.md](04-protected-store.md)). |
| `lib_user_state` | User-level state library | Request server | Reading the analytics settings of the human's user in `~/.gofin/` ([04-user-level-state.md](04-user-level-state.md)). The broker writes nothing there. |
| `lib_reporter` | Analytics reporter library | Request server | Reporting usage and errors when the human allows it. Used by every binary. |

### Relationships

Numbered in the order an `execute` uses them; the reads and the remaining relationships follow. The stages they mention are described under [Execution lifecycle](#execution-lifecycle).

| ID | From | To | What flows |
| --- | --- | --- | --- |
| BR1 | `os` | `br_request_server` | launchd starts the broker when a connection arrives on the user socket (L2 C3) |
| BR2 | `cli` | `br_request_server` | One request and its response over the user socket, each one line in the intents library's encoding (L2 C2, CLI CL3) |
| BR3 | `br_request_server` | `br_intent_manager` | An execution intent with its command (`preview`, `execute`, `continue`, `observe` or `dismiss`), or the intent that lists the open ones; back comes its outcome |
| BR4 | `br_intent_manager` | `store` | The intent with the connections it names, its operations, its authorizations and why it last stopped; reads whether Yolo is on. Through the protected store library (L2 C4) |
| BR5 | `br_intent_manager` | `br_operation_manager` | Prepare, execute or observe one operation, with the bounds that apply to it, the public details of the connections it acts through and, to execute, the authorization the attempt is sent under; to observe, how long to wait for evidence. Back come the prepared payload with its expected result and what it does at most, that there is nothing to do, that it cannot be retried while the earlier attempt may still execute, a refusal, or the observed facts |
| BR6 | `br_operation_manager` | `br_signer` | Creates a Signer for the connection an operation acts through |
| BR7 | `br_operation_manager` | `br_adapters` | The adapter functions an operation's stages use: reads and quotes, encoding, simulation, sending, fetching evidence. With them go the connection's public details and, where a function signs or authenticates, the Signer |
| BR8 | `br_adapters` | `chains`, `exchanges`, `apis` | Reads, simulations, signed transactions, orders and transfers, quotes and data (L2 C8) |
| BR9 | `br_adapters` | `br_signer` | A payload to sign or a request to authenticate, with the Signer the adapter was handed |
| BR10 | `br_signer` | `store` | One connection's secret, read when the Signer is created, through the protected store library (L2 C4) |
| BR11 | `br_intent_manager` | `br_authorizer` | The terms to authorize; back comes the authorization, or why there is none: the human declined, no answer came in time, or this Mac cannot ask |
| BR12 | `br_authorizer` | `store` | Reads whether Yolo is on, through the protected store library (L2 C4) |
| BR13 | `br_authorizer` | `approval_helper` | Approval request with the intent's action and terms; the human's decision (L2 C5) |
| BR14 | `br_operation_manager` | `store` | The attempt: its submission identity and the authorization it is sent under, before anything is sent; then the observed facts. Through the protected store library (L2 C4) |
| BR15 | `br_request_server` | `br_reader` | An information intent or a system read; back comes its outcome |
| BR16 | `br_reader` | `br_adapters` | Venue and protocol reads, with the connection's public details and, for an authenticated read, the Signer |
| BR17 | `br_reader` | `br_signer` | Creates a Signer for the connection of a read the venue wants authenticated |
| BR18 | `br_reader` | `store` | Connections without their secrets, Yolo status, configuration status, through the protected store library (L2 C4) |
| BR19 | `installer` | `br_request_server` | Readiness check after a start: asks for the version, as root (installer IN16) |
| BR20 | `br_request_server` | `user_state` | Reads the analytics settings of the human's user, through the user-level state library (L2 C9) |
| BR21 | `br_request_server` | `analytics` | Usage and errors of each request, through the analytics reporter library, when the settings allow it (L2 C10) |

## Execution lifecycle

An execution intent is carried out by one or more **operations**, in order: a transaction, an order, a transfer. A swap may be one operation; a deposit that needs a token approval is two. Three layers build on each other: an intent's implementation in the Intent manager names its operations, an operation's implementation in the Operation manager says what its stages do, and the stages use the functions of the adapters.

The intent and the operation each have a lifecycle. The intent's lifecycle runs its operations' lifecycles.

### Intent lifecycle

| # | Stage | Goal | Result |
| --- | --- | --- | --- |
| 1 | Prepare | Know exactly what would be done, and that it is within the bounds, before anyone is asked. Takes the intent's operations, gives each the bounds that apply to it, runs the preparation of each and checks the bounds that span several. An operation whose payload depends on what an earlier one produces, such as a proof, is prepared as far as it can be: its checks and its limits, such as the most it can cost. Its payload is built when its turn comes. | The terms to authorize: the intent's bounds and the limits derived for it, such as the maximum fee |
| 2 | Authorize | Get consent for those terms, once: from the human, or from Yolo or development approval without asking anyone. | The authorization, stored on the intent |
| 3 | Execute | Carry out the operations in order, so that everything sent is within the authorization and nothing is sent twice. | The outcome |

### Operation lifecycle

| # | Stage | Goal | Result |
| --- | --- | --- | --- |
| 1 | Collect | Have the current facts the decision depends on: balances, quotes, positions, protocol and venue state. | Facts |
| 2 | Evaluate | Decide from the facts and the operation's bounds alone whether to act, and exactly how. | A decision: how to act, or that there is nothing to do. Or a refusal |
| 3 | Build | Turn the decision into the exact payload that would be signed. | An unsigned payload |
| 4 | Simulate | Learn before sending whether the payload would do what was decided and what it costs, by the best means the venue offers: a simulation on a chain, local validation for an exchange. | The expected result and its limits, such as the fee |
| 5 | Execute | Send the payload exactly once: sign it, store its submission identity, then send. Fetches no facts and repeats no check. | A sent payload with a stored submission identity |
| 6 | Observe | Learn what actually happened to what was sent. | Facts, each with its time and source |

Stages 1 to 4 are the operation's **preparation**: they send nothing, and can be repeated freely. One pass through the lifecycle is an **attempt**. A new attempt of an operation is a **retry**. The Intent manager decides when to retry. The operation decides whether it can be retried and what is sent: when the earlier attempt may still execute, a payload that takes its place, or nothing. How it takes the place is the operation's concern as well. A transaction is replaced in one send, with the same nonce and a higher fee. An order is cancelled and then placed anew for what remains: one retry for the Intent manager, two calls to the adapter for the operation. Such a retry stores the new attempt before the cancel is sent, and places no more than was prepared.

The **submission identity** is what an attempt is looked up by afterwards. On a chain it is the transaction's hash, which exists once the payload is signed. At a venue that accepts a reference from the client, it is a reference GoFin chooses. Where a venue offers neither, the attempt is found again by its details, and can end unconfirmed.

An operation whose evaluation finds nothing to do, such as an approval that is already in place, is **not needed**: it ends there, and the intent goes on with the next one.

### How the intent's execute stage works

For each operation, in order:

1. **Prepare it, where needed.** The Intent manager decides whether the preparation it holds can still be sent, or the operation is prepared again on fresh facts. A retry is always prepared again.
2. **Check the payload against the authorization.** The Intent manager compares what the preparation says the payload does at most with the terms. All of these must hold:
   - The authorization has not expired. One from Yolo holds only while Yolo is on.
   - The payload conforms to the authorized terms. Within them anything may differ from what was prepared before, or from an earlier attempt: a quote, a price, a fee, a nonce.
   - The terms still cover it after what earlier attempts and operations used: fees already paid count against the maximum fee, and amounts already executed count against the amounts. A fee that is not known counts as nothing.
3. **Execute it and observe it.**
4. **Go on from what was observed.** Done, or not needed in step 1: the next operation. Failed, with evidence that it cannot execute any more: retry, from step 1. Cancelled, or waiting for the human at the venue: stop. Not final yet: observe again. Still not final when the time evidence was expected within has passed: retry, from step 1. The retry goes through the same steps as any attempt, so what it costs is checked against the authorization before it is sent. When the operation answers that it cannot be retried, nothing is sent and it is observed again.

When the check in step 2 fails, the intent needs a new authorization. Its prepare stage runs again for what remains, and its authorize stage asks for the new terms: the intent's bounds, with the limits derived again. What was already used still counts against the bounds. Earlier authorizations are kept, and each attempt records the one it was sent under. An intent that has no authorization at all, because it was not given or the command ended first, is the same case with everything remaining.

The stage stops, and the command returns the outcome, when:

- every operation is done or not needed;
- a preparation refuses;
- an operation was cancelled, or needs the human at the venue;
- a new authorization is needed and is not given, or the command already obtained one: a command obtains at most one new authorization, from the human or from Yolo, and `continue` decides about the next;
- it has made a fixed number of attempts of one operation. A later `continue` can make more;
- it has waited for evidence for a bounded time. `continue` then goes on from where the intent stands.

What always holds:

- Nothing is sent before its submission identity is stored.
- A payload that may have reached the external system is observed, never sent again. While an attempt may still execute, its operation is retried only with a payload that takes that attempt's place, and only the operation knows whether there is one.
- A prepared payload is not kept after the command that prepared it.
- The human is asked only by the authorize stage. An attempt that failed does not by itself end the authorization.
- While Yolo is off, nothing is sent under an authorization Yolo gave. A payload whose submission identity is already stored finishes and stays observable. Turning Yolo on again makes an authorization it gave usable again until that one expires.
- A connection that is no longer the one the intent was submitted with counts as removed: nothing is sent or observed through it.
- GoFin does no work outside a command.

### What each command does

| Command | What the broker does | What it stores |
| --- | --- | --- |
| `read` | Answers an information intent, through the Reader. It has no stages and needs no authorization. | Nothing |
| `preview` | The intent's prepare stage. The outcome states the terms that would be authorized. | Nothing |
| `execute` | Stores the intent under its identity, refusing an identity already in use, then runs the intent's three stages. | The intent, its operations, its authorizations, each attempt that reaches execute, and why it stopped when it stops without sending |
| `continue` | Loads the intent by its identity and resumes its execute stage: it observes what was sent and goes on from there. An intent that has no authorization yet is prepared and authorized first. | The same, as it goes on |
| `observe` | Observes what was sent and returns the outcome. When the caller gives a `wait`, keeps observing until the outcome changes or the wait is over, up to a fixed maximum. When the caller gives an external `reference` hint, fetches it from the external system, verifies that it matches the stored intent's account, asset, direction, amount and time window, and appends an observation only if verified. Sends nothing. | New facts |
| `dismiss` | Marks an open intent that is not in progress as dismissed, so it is no longer listed, and returns the outcome. It changes no fact about what was sent, and refuses any other intent. | That it was dismissed |

The intent is stored before its prepare stage. So every `execute` leaves an intent the caller can observe, including one that stopped before authorization and sent nothing.

`continue`, `observe` and `dismiss` are refused with an error when the broker knows no intent with that identity, or when the action in the request is not the one the intent was submitted with. After an `execute` whose response was lost, "no intent with that identity" tells the caller it never arrived and can be sent again.

### What the broker stores for an intent

Kept in the protected store. Their tables and types belong to the [protected store library](04-protected-store.md).

| Record | Belongs to | Holds |
| --- | --- | --- |
| Intent | — | Identity, action, bounds and the connections it names; why it last stopped without sending, when it did; whether the caller dismissed it |
| Authorization | One intent | Who authorized, which terms, when and until when. An intent can have several; one is added, never replaced |
| Operation | One intent | Which operation it is and its place in the intent; that it was not needed, when it was not |
| Attempt | One operation | Stored when it reaches execute: its submission identity, the authorization it is sent under, the facts observed about it, each with its time and source, and when another observation is useful ([Outcome](#outcome)) |

The outcome is not stored. It is computed from these records each time it is read.

## Outcome

The caller always gets the outcome of the intent, never of an operation alone: a summary for the whole intent, the intent's own result, and one entry per operation with its attempts. Its type, `ExecutionOutcome`, and the meaning of every value in it are defined in the [intents library](04-intents.md#the-execution-outcome). This section says where each part comes from and which rules the broker keeps.

| Part | Where it comes from |
| --- | --- |
| The facts about an attempt: its state, its reference, what executed and what it cost, attention | The operation establishes them from the evidence its adapters fetch from the external system, when it is executed and each time it is observed. The Operation manager stores them. |
| When another observation is useful | The operation, from the venue's pace or its retry hints. Stored with the attempt. |
| The terms | The intent's prepare stage. Stored with the authorization, so an outcome carries them when its command prepared them, or once the intent is authorized. |
| The refusal | The Intent manager, when a preparation or the check across operations refuses, or no authorization is obtained. Stored with the intent; the next refusal, or the next attempt, replaces it. |
| The intent's own result | The intent's implementation, from what the preparation of its operations expects and, once something is sent, from what was observed. |
| The phases and the next action | The Intent manager computes them each time the outcome is read. They are not stored, because they change without a new observation: an authorization expires, or the time an operation expects evidence within runs out. |

### Rules

- Nothing in an outcome blocks another intent. An open intent has one consequence only, for its own operation: while an attempt may still execute, it is retried only where the operation can take that attempt's place.
- An intent is open, and listed, while something it sent is not final (`in_progress`, `needs_you` or `unconfirmed`), or while one of its operations executed and a later one did not, whatever its phase. Dismissing it ends the listing. An intent that sent nothing is never listed. A `failed` intent can be continued whether it is listed or not.
- A confirmed execution stays executed when its fees or USD estimates are not known. A value that is not known is written as `unknown` in the intent's result, never left out.
- An execution that differs from the authorized terms stays executed and is reported as a discrepancy. It is never relabelled, rewritten or turned into `unknown`.
- A later observation that fails erases no established fact. Observations that conflict are both kept, and the attempt's state is `unknown` until evidence settles it.
- An operation whose far side happens without GoFin sending anything, such as a withdrawal, is executed when the funds are credited there, and failed when they come back to the source. Until then its attempt is pending and is followed. Where GoFin cannot read the destination network, it is executed when the source venue reports completion with a reference, `destination_reference` stays `unknown`, and `Terms` carries `DestinationNotObservable` before authorization. How far the funds have got is part of that intent's own result.
- An operation whose latest attempt was cancelled at the external system is `cancelled`, and so is the intent: nothing more is sent for it, and what executed before the cancellation stays in the result. An attempt its own operation cancelled in a retry is followed by the attempt that takes its place, so this does not apply to it.

## Flows

These flows show the two lifecycles at work. They draw the Intent manager, the Operation manager and, where the human is asked, the Authorizer. The Request server, the Adapters, the Signer, the approval helper and the store take part as the relationships above say.

### Two operations: approve, then deposit

A deposit that first needs a token approval, where everything succeeds.

```mermaid
sequenceDiagram
  actor human as Human
  participant cli as CLI
  participant br_intent_manager as Intent manager
  participant br_operation_manager as Operation manager
  participant br_authorizer as Authorizer
  participant chains as Blockchains

  cli->>br_intent_manager: `execute`, the action, its bounds and the identity
  br_intent_manager->>br_intent_manager: store the intent
  Note over br_intent_manager,chains: Prepare
  br_intent_manager->>br_operation_manager: prepare the approval
  br_operation_manager->>chains: collect, evaluate, build, simulate
  br_operation_manager-->>br_intent_manager: payload, expected result and fee
  br_intent_manager->>br_operation_manager: prepare the deposit, as it would be after the approval
  br_operation_manager->>chains: collect, evaluate, build, simulate where the chain allows
  br_operation_manager-->>br_intent_manager: expected result and fee, or an estimate
  br_intent_manager->>br_intent_manager: check the bounds that span both, derive the terms
  Note over human,chains: Authorize
  br_intent_manager->>br_authorizer: the terms: the deposit, the approval, one maximum fee
  br_authorizer->>human: the terms, which the approval helper shows as a summary
  human-->>br_authorizer: approved
  br_authorizer-->>br_intent_manager: the authorization
  br_intent_manager->>br_intent_manager: store the authorization
  Note over br_intent_manager,chains: Execute
  br_intent_manager->>br_intent_manager: check the approval against the authorization
  br_intent_manager->>br_operation_manager: execute the approval
  br_operation_manager->>br_operation_manager: sign, then store the submission identity
  br_operation_manager->>chains: send, through its adapters
  br_intent_manager->>br_operation_manager: observe the approval
  br_operation_manager->>chains: fetch evidence, for a bounded time
  br_operation_manager-->>br_intent_manager: confirmed
  br_intent_manager->>br_operation_manager: prepare the deposit again
  br_operation_manager->>chains: collect, evaluate, build, simulate
  br_operation_manager-->>br_intent_manager: payload, expected result and fee
  br_intent_manager->>br_intent_manager: check the deposit against the authorization
  br_intent_manager->>br_operation_manager: execute the deposit
  br_operation_manager->>br_operation_manager: sign, then store the submission identity
  br_operation_manager->>chains: send, through its adapters
  br_intent_manager->>br_operation_manager: observe the deposit
  br_operation_manager->>chains: fetch evidence, for a bounded time
  br_operation_manager-->>br_intent_manager: facts
  br_intent_manager-->>cli: outcome
```

1. The human authorizes once, for both operations.
2. The Intent manager sends the approval as the prepare stage prepared it, because nothing changed since. It prepares the deposit again, because the approval changed the state the deposit was prepared on.
3. The check of the deposit counts the fee the approval used against the one maximum fee.
4. If the approval is not confirmed within the bounded time, the command returns an outcome that says so, and `continue` goes on from there. The authorization has to last until the deposit is sent, or the human is asked again.
5. If the second preparation of the deposit refuses, the intent stops: it is `failed` with the refusal, the approval is done and the deposit not started. It stays listed, because one operation executed and the next did not, until it is continued to the end or dismissed.
6. Had the allowance already covered the deposit, the approval's evaluation would find nothing to do: the terms would name only the deposit, and only the deposit would be sent.
7. An intent with one operation follows the same flow without the second operation.

### An attempt failed and the caller continues

A swap was sent earlier and its transaction reverted. The caller runs `continue`.

```mermaid
sequenceDiagram
  participant cli as CLI
  participant br_intent_manager as Intent manager
  participant br_operation_manager as Operation manager
  participant chains as Blockchains

  cli->>br_intent_manager: `continue`, the action and the identity
  br_intent_manager->>br_intent_manager: load the intent, resume the execute stage
  br_intent_manager->>br_operation_manager: observe the first attempt
  br_operation_manager->>chains: fetch evidence
  br_operation_manager-->>br_intent_manager: reverted, it cannot execute any more
  br_intent_manager->>br_operation_manager: prepare a new attempt
  br_operation_manager->>chains: collect, evaluate, build, simulate
  br_operation_manager-->>br_intent_manager: payload, expected result and fee
  br_intent_manager->>br_intent_manager: check the payload against the authorization
  alt the authorization covers it
    br_intent_manager->>br_operation_manager: execute
    br_operation_manager->>br_operation_manager: sign, then store the submission identity
    br_operation_manager->>chains: send, through its adapters
    br_intent_manager->>br_operation_manager: observe
    br_operation_manager->>chains: fetch evidence, for a bounded time
    br_operation_manager-->>br_intent_manager: facts
    br_intent_manager-->>cli: outcome
  else it does not
    br_intent_manager->>br_intent_manager: authorize stage, for the new terms
    Note over br_intent_manager,chains: authorized: continues as above. Not authorized: nothing is sent
    br_intent_manager-->>cli: outcome
  end
```

1. Nobody is asked while the authorization covers the new payload. Here that means: it has not expired, the fresh quote still meets the minimum output, and the fee fits what is left of the maximum fee after the gas the reverted transaction used.
2. Had the first attempt still been able to execute, the Intent manager would observe it and, once the time evidence was expected within had passed, retry it. For a transaction the operation then prepares one that takes the first one's place, at a higher fee, and that fee has to fit what is left of the maximum fee. For an operation that cannot be retried that way, such as an order at an exchange, nothing is sent.
3. If the preparation refuses (the price moved out of the bounds), nothing is sent and the outcome says why.
4. The new terms come from preparing again what remains. The first authorization is kept, so the reverted attempt can still be judged against the terms it was sent under.

## Decisions

| Decision |
| --- |
| Execution runs through one shared Intent manager and one shared 6-stage Operation manager (Collect, Evaluate, Build, Simulate, Execute, Observe) rather than per-intent runners, so safety invariants—storing submission identity before send, checking terms across retries, never re-sending uncertain attempts—are enforced once. |
| Adapters are stateless and read nothing from the store: they receive only public connection details and a `Signer`, and make no lifecycle or policy decisions. This keeps integrations small and isolates secret access to creating a `Signer`. |
| The broker creates a `Signer` on demand per connection rather than caching secrets globally; each `Signer` loads `ConnectionWithSecret` for its call and wipes it on drop, so rotations and removals take effect immediately. |
| A payload prepared before authorization is sent as prepared without re-checking external conditions (Q9, K7); only payloads built after authorization (later operations of a multi-operation intent, or retries) are prepared on fresh facts and checked against remaining terms. Re-checking pre-built payloads adds latency and failure modes without preventing execution-time changes. |
| Prepared unsigned payloads are never persisted across commands. Keeping them would add stale-quote and stale-nonce state; `continue` prepares fresh on current facts under the existing authorization. |
| A command obtains at most one new authorization (from the human or from Yolo) and returns the outcome if another is needed later, so one invocation never prompts the human twice (Q4); `continue` decides about the next. |
| `ExecutionOutcome` (`Phase` and `NextAction`) is computed on read from stored facts rather than persisted as status columns, because validity depends on the current clock (authorization expiry, observation deadlines) and live Yolo state. |
| The intent record is stored before its Prepare stage, so every `execute` leaves an observable `IntentId`—even when preparation refuses or authorization is declined—and a lost response can distinguish "never arrived" from "stopped early". |
| Concurrency on one operation is enforced atomically by `OperationRecord::start_attempt` in SQLite; there are no cross-intent locks, balance reservations, or background tasks outside commands (Q2, K6, K8). |
| Intents store each connection's immutable `ConnectionId` alongside its name, so removing a connection and reusing its name for a different account never lets an older intent act on or observe the wrong account. |
| Omitted additional protections follow the same preparation rules under Touch ID and Yolo so `preview` predicts `execute` accurately: conservative derived defaults for slippage/output floors, fees, Solana rent and execution defaults; explicit `Terms.disclosures` for venue-uncapped fees or proceeds; and unenforced lending risk bounds with projected health factor disclosed when omitted. |
| Authorization expiry is chosen by intent class—15 minutes for ordinary execution intents, 24 hours for medium-latency multi-operation intents (`papertrade.withdraw`, CCTP `bridge.execute`), and 14 days for canonical L2-to-L1 bridge withdrawals—so long-running multi-stage intents do not force extra prompts while short-lived intents stay tightly bounded. |
| Withdrawals to networks GoFin cannot read are allowed rather than refused, completing when the source venue reports finality with a reference, leaving `destination_reference` as `unknown` and disclosing `DestinationNotObservable` before authorization (Q10). |
| `observe` accepts an optional external `reference` hint treated as untrusted input: the broker verifies it against the external system and stored intent details before recording an observation, preserving recovery (Q2) without a separate command or blind trust. |
