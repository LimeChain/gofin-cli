# C4 level 3: admin components

- Status: draft in review by the human
- Date: 2026-12-01

Components of the admin binary (`admin` in [02-containers.md](02-containers.md)): `gofin-admin`, a root one-shot process that carries out the system intents that need elevated privileges, other than install, update and uninstall: connections and their secrets, venue subaccounts, and Yolo. The CLI starts it through `exec sudo` ([CLI flow](03-components-cli.md#system-intent-that-needs-elevated-privileges)); from then on it talks to the human itself. It works without the broker.

## Components

```mermaid
flowchart LR
  classDef container fill:#438dd5,stroke:#2e6295,color:#ffffff
  classDef component fill:#85bbf0,stroke:#5d82a8,color:#000000
  classDef external fill:#8a8a8a,stroke:#6b6b6b,color:#ffffff
  classDef person fill:#08427b,stroke:#052e56,color:#ffffff

  cli["<b>CLI</b>"]:::container
  human["<b>Human user</b>"]:::person

  subgraph admin["Admin (gofin-admin)"]
    direction LR
    ad_orchestrator["<b>Orchestrator</b>"]:::component
    ad_session_verifier["<b>Session verifier</b>"]:::component
    ad_connection_manager["<b>Connection manager</b>"]:::component
    ad_secret_collector["<b>Secret collector</b>"]:::component
    ad_venue_client["<b>Venue client</b>"]:::component
    ad_yolo_manager["<b>Yolo manager</b>"]:::component
  end

  os["<b>Operating system</b>"]:::external
  exchanges["<b>Exchanges</b>"]:::external
  store[("<b>Protected store</b>")]:::container
  user_state[("<b>User-level state</b>")]:::container
  analytics["<b>Analytics service</b>"]:::external

  cli -- "AD1 exec sudo:<br/>a system intent" --> ad_orchestrator
  ad_orchestrator -- "AD2 is the human<br/>at this terminal?" --> ad_session_verifier
  ad_session_verifier -- "AD3 terminal and<br/>its processes" --> os
  ad_orchestrator -- "AD4 can the store<br/>be used?" --> store
  ad_orchestrator -- "AD5 connection<br/>and subaccount intents" --> ad_connection_manager
  ad_connection_manager -- "AD6 connections,<br/>secrets" --> store
  ad_connection_manager -- "AD7 obtain<br/>the secret" --> ad_secret_collector
  ad_secret_collector -- "AD8 hidden<br/>input" --> human
  ad_secret_collector -- "AD9 randomness" --> os
  ad_connection_manager -- "AD10 check a credential,<br/>subaccounts" --> ad_venue_client
  ad_venue_client -- "AD11 read-only checks,<br/>subaccounts" --> exchanges
  ad_connection_manager -- "AD12 review,<br/>confirmation" --> human
  ad_orchestrator -- "AD13 enable or<br/>disable Yolo" --> ad_yolo_manager
  ad_yolo_manager -- "AD14 warning,<br/>confirmation" --> human
  ad_yolo_manager -- "AD15 Yolo state" --> store
  ad_orchestrator -- "AD16 progress,<br/>result" --> human
  ad_orchestrator -- "AD17 analytics<br/>settings" --> user_state
  ad_orchestrator -- "AD18 usage<br/>and errors" --> analytics
```

### Elements

| ID | Type | Name | Responsibility |
| --- | --- | --- | --- |
| `ad_orchestrator` | Component | Orchestrator | The binary's entry point. Refuses to run without root. Decodes the command line the CLI passed on, with the intents library, and refuses anything that is not one of its intents. Refuses to work under `--json` or without a terminal, with a structured error that names the command the human has to run. Has the Session verifier establish that the human is at the terminal before anything is shown or read. Checks that the protected store can be used, so that a store that needs a repair or an update is reported before the human is asked anything. Calls the component that carries out the intent, shows progress and the result, and reports usage and errors. |
| `ad_session_verifier` | Component | Session verifier | Establishes that the human is at the terminal this process runs in and that nothing else shares it, so that no other process can read what they type or answer for them ([04-session-verifier.md](04-session-verifier.md)). |
| `ad_connection_manager` | Component | Connection manager | Carries out the connection intents: add a connection, replace its secret, remove it, generate a wallet, and create or remove a venue subaccount. Takes the connection's public details from the intent's bounds, obtains a new secret from the Secret collector when the intent needs one, checks it, shows the human what will be saved or removed, collects their confirmation, and changes the protected store in one step. |
| `ad_secret_collector` | Component | Secret collector | Obtains the secret for a connection: reads it from the terminal with echo off, or generates a new wallet key from the operating system's randomness. Holds it in memory only until it is stored, never prints it, and never returns a generated key to the human ([04-secret-collector.md](04-secret-collector.md)). |
| `ad_venue_client` | Component | Venue client | The admin binary's only venue code. Checks a new exchange credential with read-only calls: that it authenticates, and, where the exchange reports them, which account it belongs to and which permissions it has. Creates and removes subaccounts at an exchange. It sends no order, transfer or withdrawal. It returns typed facts and a reason from a fixed list when something fails, never text from a request or a response, so nothing from an exchange can carry a secret into output or analytics. Exchanges are reached through CCXT. |
| `ad_yolo_manager` | Component | Yolo manager | Enables and disables Yolo. Enabling shows the full warning and collects a confirmation; disabling asks nothing. Writes the Yolo state to the protected store. |

### Libraries

Shared code built into the components above; not components themselves.

| ID | Library | Used by | For |
| --- | --- | --- | --- |
| `lib_intents` | Intents library | Orchestrator | Decoding the command line into a system intent with the same definitions the CLI uses ([04-intents.md](04-intents.md)). |
| `lib_domain_types` | Domain types library | Connection manager, Venue client | Account, network and asset identities. |
| `lib_presenter` | Terminal presenter library | Orchestrator | Color, the activity indicator and the layout of messages, so the admin binary looks like the CLI and the installer. |
| `lib_confirmer` | Terminal confirmer library | Connection manager, Yolo manager | Showing what will change and collecting the human's exact confirmation. |
| `lib_store` | Protected store library | Orchestrator, Connection manager, Secret collector, Venue client, Yolo manager | The shared maintenance lock, and typed access to connections, their secrets and the Yolo state. The Secret collector hands it the bytes a `Secret` is built from, and the Venue client is the only component that uses one, through `Secret::expose`. For a removal's review it also reads the intents that used the connection ([04-protected-store.md](04-protected-store.md)). |
| `lib_user_state` | User-level state library | Orchestrator | Reading the analytics settings of the user who ran sudo ([04-user-level-state.md](04-user-level-state.md)). |
| `lib_reporter` | Analytics reporter library | Orchestrator | Reporting usage and errors when the human allows it. Used by every binary. |

### Relationships

Numbered in the order adding a connection uses them; Yolo and the remaining relationships follow.

| ID | From | To | What flows |
| --- | --- | --- | --- |
| AD1 | `cli` | `ad_orchestrator` | `exec sudo` with the command line of a system intent, unchanged (L2 C11, CLI CL9). The CLI starts sudo so that it ignores a remembered password and asks again. |
| AD2 | `ad_orchestrator` | `ad_session_verifier` | Establish that the human is at this terminal; back comes yes, or why not |
| AD3 | `ad_session_verifier` | `os` | Which program opened the terminal, and which processes run in it (L2 C19) |
| AD4 | `ad_orchestrator` | `store` | Takes the shared maintenance lock and opens the store once, to learn before the human is asked anything whether it can be used, then lets go of both, through the protected store library (L2 C12) |
| AD5 | `ad_orchestrator` | `ad_connection_manager` | A connection or subaccount intent with its bounds; back comes its outcome |
| AD6 | `ad_connection_manager` | `store` | Reads the existing connections, the main account's secret for a subaccount change, and, for a removal's review, the open intents that used the connection or one that acts through its secret. Writes a connection with its secret, a replaced secret or a removal, each in one step, through the protected store library (L2 C12) |
| AD7 | `ad_connection_manager` | `ad_secret_collector` | Which secret is needed; back comes the secret |
| AD8 | `ad_secret_collector` | `human` | A prompt for one secret, typed with echo off |
| AD9 | `ad_secret_collector` | `os` | Random bytes for a generated wallet key (L2 C19) |
| AD10 | `ad_connection_manager` | `ad_venue_client` | A credential to check, with its new `Secret`; or a subaccount to look up, create or remove, with the main account's `Secret`. Back come typed facts or a reason from a fixed list |
| AD11 | `ad_venue_client` | `exchanges` | Read-only authenticated calls; subaccount lookup, creation and removal (L2 C13) |
| AD12 | `ad_connection_manager` | `human` | What will be saved, replaced or removed, and one exact confirmation, through the terminal confirmer library |
| AD13 | `ad_orchestrator` | `ad_yolo_manager` | Enable or disable Yolo; back comes the state |
| AD14 | `ad_yolo_manager` | `human` | The warning and the confirmation for enabling, through the terminal confirmer library |
| AD15 | `ad_yolo_manager` | `store` | The Yolo state, through the protected store library (L2 C12) |
| AD16 | `ad_orchestrator` | `human` | Progress and the result, through the terminal presenter library |
| AD17 | `ad_orchestrator` | `user_state` | Reads the analytics settings of the user who ran sudo, through the user-level state library (L2 C9) |
| AD18 | `ad_orchestrator` | `analytics` | Usage and errors, through the analytics reporter library, when the settings allow it (L2 C10) |

The development environment has no admin binary: it imports disposable credentials itself and nothing in it needs sudo.

## What the admin binary carries out

Each is a system intent: system authorization, one implied command, and public details as bounds. A secret is never a bound, a flag, an environment variable or a file. It enters only through the Secret collector.

| Intent | What happens | Asks the human for |
| --- | --- | --- |
| Add a connection (exchange, wallet, service key) | Collects the secret, checks it, stores the connection | The secret, then one confirmation |
| Replace a connection's secret | Collects the new secret and checks that it belongs to the same account or address. The old one stays in use until the new one is stored. | The secret, then one confirmation |
| Remove a connection | Removes it and its secret, and with a main account the connections of the subaccounts that act through its secret. Nothing changes at the exchange. | One confirmation, naming what is lost |
| Generate a wallet | Generates the key, stores the connection, shows only its address | One confirmation |
| Create or remove a venue subaccount | Does it at the exchange with the main account's connection, then stores or removes the subaccount's connection, which acts through the main account's secret. Where the exchange requires a credential GoFin does not hold, it is collected first. | One confirmation, and the credential where one is required |
| Enable Yolo | Stores Yolo as on | One confirmation, after the full warning |
| Disable Yolo | Stores Yolo as off | Nothing |

How a new secret is checked:

| Secret | Check |
| --- | --- |
| Exchange credential | Read-only authenticated calls: that it works and, where the exchange reports them, its account and permissions. The connection is bound to that account. What the exchange does not report is shown as unknown. |
| Wallet key | The address derived from the key equals the one the human gave, when they gave one. Nothing is sent to a chain. |
| Service key | None. A wrong key shows at its first use and moves no funds. |

A failed check stores nothing and says what failed. Where an exchange names no account, a replacement cannot be compared with the old secret, and the review says so before the human confirms.

A subaccount change sometimes needs a credential GoFin does not hold: the subaccount's own, or one of the main account that may manage subaccounts. It is asked for through the Secret collector like any other secret. A subaccount's own credential is checked and stored with its connection, which then acts through its own secret; a credential used only to make the change is not stored. Reading connections and the Yolo state needs no privilege: the [broker](03-components-broker.md) answers those.

## How the human's presence is established

sudo's password keeps the agent out. The Session verifier adds one thing: the terminal the human types in is theirs alone. It was opened by Apple Terminal or the system SSH server, nothing else runs in it, and this process is in its foreground. The checks run before anything is shown or read; when one fails, nothing is changed and the human is told to use a new Terminal window.

The checks, and what they do not cover, are in [04-session-verifier.md](04-session-verifier.md).

## Flows

Participants are the components above and what they reach; a library a step uses is named in the step. Every flow starts the same way and it is drawn once, in the first flow: the Orchestrator refuses to run without root or without a terminal, has the Session verifier establish the human's presence, and checks that the protected store can be used. The shared maintenance lock is taken for each read and each write of the store and let go again: it is never held while the admin binary waits for the human or for an exchange, so a waiting command does not hold up an update. A store that was updated in between makes the next read or write fail, and nothing is changed. Analytics reporting (AD17, AD18) happens at the end of every flow and is omitted.

### Add an exchange connection

```mermaid
sequenceDiagram
  actor human as Human user
  participant cli as CLI
  participant ad_orchestrator as Orchestrator
  participant ad_session_verifier as Session verifier
  participant ad_connection_manager as Connection manager
  participant ad_secret_collector as Secret collector
  participant ad_venue_client as Venue client
  participant exchanges as Exchanges
  participant store as Protected store

  human->>cli: a connection intent with its public details
  cli->>ad_orchestrator: exec sudo, the command line unchanged
  Note over human,ad_orchestrator: sudo asks the human for their password
  ad_orchestrator->>ad_orchestrator: decode the command line (intents library)
  ad_orchestrator->>ad_session_verifier: is the human at this terminal?
  ad_session_verifier-->>ad_orchestrator: yes
  ad_orchestrator->>store: can the store be used? (protected store library)
  ad_orchestrator->>ad_connection_manager: add the connection
  ad_connection_manager->>store: read the existing connections
  ad_connection_manager->>ad_secret_collector: the secret this credential type needs
  ad_secret_collector->>human: prompt, echo off
  human-->>ad_secret_collector: the secret
  ad_secret_collector-->>ad_connection_manager: the secret
  ad_connection_manager->>ad_venue_client: check the credential
  ad_venue_client->>exchanges: read-only authenticated calls
  exchanges-->>ad_venue_client: the account and its permissions, where reported
  ad_venue_client-->>ad_connection_manager: typed facts, or why the check failed
  ad_connection_manager->>human: what will be saved (terminal confirmer library)
  human-->>ad_connection_manager: confirmation
  ad_connection_manager->>store: the new connection with its secret, in one step
  ad_connection_manager-->>ad_orchestrator: outcome
  ad_orchestrator-->>human: result (terminal presenter library)
```

1. A name already in use is refused before the secret is asked for. The store refuses it again when the connection is written, so two runs at the same time cannot both add it.
2. Anything that fails or is cancelled before the last step stores nothing: there is no half-added connection.
3. The review shows the name, the venue, the account the exchange named and the permissions it reported. It never shows the secret.
4. The broker reads connections from the protected store when it needs them, so the new connection is usable by the next command without telling the broker anything.
5. Replacing a secret is the same flow. The one write replaces the old secret only if the connection is still the one the human reviewed, so a failure at any point leaves the old one in use.
6. A wallet takes the same flow without the Venue client: the key is typed or generated, and its address is derived from it. The review of a generated wallet says that the key exists only in GoFin and cannot be exported.

### Create a subaccount

```mermaid
sequenceDiagram
  actor human as Human user
  participant ad_orchestrator as Orchestrator
  participant ad_connection_manager as Connection manager
  participant ad_secret_collector as Secret collector
  participant ad_venue_client as Venue client
  participant exchanges as Exchanges
  participant store as Protected store

  ad_orchestrator->>ad_connection_manager: create the subaccount
  ad_connection_manager->>store: read the connections, and the main account's with its secret
  ad_connection_manager->>ad_venue_client: look the subaccount up
  ad_venue_client->>exchanges: read the main account's subaccounts
  ad_venue_client-->>ad_connection_manager: it exists, or it does not
  opt the exchange requires a credential GoFin does not hold
    ad_connection_manager->>ad_secret_collector: which credential is needed
    ad_secret_collector->>human: prompt, echo off
    ad_secret_collector-->>ad_connection_manager: the secret
  end
  ad_connection_manager->>human: what will be created and saved (terminal confirmer library)
  human-->>ad_connection_manager: confirmation
  opt it does not exist yet
    ad_connection_manager->>ad_venue_client: create it
    ad_venue_client->>exchanges: create the subaccount
  end
  ad_connection_manager->>store: the subaccount's connection, naming the main account's
  ad_connection_manager-->>ad_orchestrator: outcome
  ad_orchestrator-->>human: result
```

1. A connection name already in use is refused before anything is asked of the exchange, so a subaccount is never created that cannot then be stored.
2. The lookup comes before the creation, so the command can simply be run again after a failure: a subaccount that was created at the exchange but not stored is found and only stored. Nothing about a half-finished change is kept between runs.
3. An exchange that answers a creation with "already exists", or a removal with "not found", has done what was asked. Both count as done, so a lookup that missed the subaccount cannot lead to a second one.
4. Removing is the mirror image: remove it at the exchange unless it is already gone, then remove its connection.
5. Which exchanges require a credential for a subaccount change, and which one, is the Venue client's knowledge. A subaccount's own credential is checked like any new credential and stored with its connection. One used only to make the change is not stored, so a later removal asks for it again.

### Remove a connection

```mermaid
sequenceDiagram
  actor human as Human user
  participant ad_orchestrator as Orchestrator
  participant ad_connection_manager as Connection manager
  participant store as Protected store

  ad_orchestrator->>ad_connection_manager: remove the connection
  ad_connection_manager->>store: read the connection, those that act through its secret, and their open intents
  ad_connection_manager->>human: what is removed and what is lost (terminal confirmer library)
  human-->>ad_connection_manager: confirmation
  ad_connection_manager->>store: remove the connection and its secret, in one step
  ad_connection_manager-->>ad_orchestrator: outcome
  ad_orchestrator-->>human: result
```

1. Open intents never block a removal. What was already sent stays stored and observable where observing needs no secret, such as a transaction on a chain. Where it needs the secret, such as an order at an exchange, the intent can no longer be observed and becomes unconfirmed; the review names those intents before the human confirms.
2. For a wallet that signs, the review shows the address and says that GoFin's copy of the key is deleted: without another copy, funds at that address can no longer be moved.
3. Removing a main account's connection also removes the connections of the subaccounts that act through its secret, in the same step: without that secret they could do nothing. The review names them and their open intents.
4. The removal is refused if the connection, or the set of connections that act through it, is no longer what the human reviewed.

### Enable Yolo

```mermaid
sequenceDiagram
  actor human as Human user
  participant ad_orchestrator as Orchestrator
  participant ad_yolo_manager as Yolo manager
  participant store as Protected store

  ad_orchestrator->>ad_yolo_manager: enable Yolo
  ad_yolo_manager->>human: the full warning, then the confirmation (terminal confirmer library)
  human-->>ad_yolo_manager: confirmation
  ad_yolo_manager->>store: Yolo is on, since now
  ad_yolo_manager-->>ad_orchestrator: the state
  ad_orchestrator-->>human: result
```

1. The warning says what Yolo gives up: execution intents the agent submits are authorized without asking, each bounded only by its own terms, with no spending limit across them.
2. Anything but the confirmation leaves Yolo off, and so does a confirmation that does not arrive in time.
3. Disabling is the same flow without the warning and the confirmation. It takes effect for everything whose submission identity the broker has not yet stored: the store checks the Yolo state in the step that stores it ([Send an attempt](04-protected-store.md#send-an-attempt)). A payload whose identity was stored before the change finishes.
4. Turning Yolo on again makes an authorization Yolo gave earlier usable again, until that one expires. Yolo has no identity and nothing else is remembered about earlier times it was on.

## Decisions

| Decision |
| --- |
| The admin binary changes the protected store itself and never hands work to the broker, so connections can be repaired and Yolo disabled when the broker is broken. The broker reads connections and the Yolo state from the store when it needs them, so there is nothing to notify. |
| A secret enters GoFin in one place only: the Secret collector, from the human's terminal with echo off, or from the operating system's randomness for a generated wallet. It is never accepted as an argument, in the environment, from a file or from the CLI, and never shown, logged or returned. A subaccount created through its main account has no secret of its own, unless the exchange gives it one, which then enters the same way. |
| sudo's password keeps the agent out. The session checks add one thing: the terminal the human types in is theirs alone, opened by Apple Terminal or the system SSH server, with nothing else running in it. They are made from what the operating system reports, before anything is shown or read. What they do not cover is stated, not papered over. |
| The admin binary does not work under `--json` or without a terminal, and says so with a structured error when it is started that way. A system intent that needs elevated privileges has no non-interactive form. |
| Every change to a connection is one database transaction that also checks its own condition: a new name is not in use, and a replaced or removed connection is still the one the human reviewed. A failed or cancelled change leaves the store as it was. |
| An exchange credential is checked with read-only calls before it is stored, and the connection is bound to the account the exchange names where it names one. The admin binary never sends an order, a transfer or a withdrawal, not even to test a permission. What comes back from an exchange reaches the human and analytics only as typed facts and fixed reasons. |
| A change that touches an exchange and the store, such as a subaccount, looks at the exchange first and does only what is missing, so running it again finishes it. Nothing is stored about a change in progress. |
| Open intents never block a connection change. Removing a connection may leave an intent unconfirmed; it never leaves GoFin unable to work. |
| Enabling Yolo needs its own warning and confirmation; disabling needs none, so turning it off is always the shorter path. The Yolo state is one value: on or off, and since when. If it cannot be read, Yolo is off. |
| A generated wallet key is never shown and cannot be exported in the MVP. The reviews for generating and for removing a wallet say that GoFin holds the only copy. |
