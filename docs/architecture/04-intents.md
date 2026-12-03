# C4 level 4: intents library

- Status: agreed — first version, extended by the broker and the admin binary; the execution outcome is a draft with the changes agreed in review applied, not yet reviewed by the human as text; `Terms` is not designed yet
- Date: 2026-12-01

Code-level view of the intents library (`lib_intents`): the intents catalog and the shapes every intent shares. It is built into the CLI, the broker and the admin binary, so parsing, help, schemas and validation all come from the same definitions. This version covers what the [CLI](03-components-cli.md#libraries) needs; the broker and the admin binary add to it when their level 3 documents are written.

The library defines what an intent is and what comes back. It does not say how any intent is carried out or which container does it: it contains no venue code, reaches no external system and holds no secrets.

The catalog is compiled into the library. There is no catalog file to install, load or verify, and every binary of a release carries the same catalog.

## One intent

An intent definition is one Rust type that names two others: the type of the intent's bounds and the type of its outcome. Everything else in the definition is a constant.

```rust
/// The bounds of a swap. Shared by every intent that swaps this way.
pub struct SwapBounds {
    pub input_account: Account,            // required bound
    pub input_asset: Asset,                // required bound
    pub input_amount: Amount,              // required bound
    pub output_asset: Asset,               // required bound
    pub output_account: Account,           // required bound
    pub min_output_amount: Option<Amount>, // additional bound
}

/// Swap one asset for another on Uniswap.
pub struct UniswapSwap;

impl IntentDefinition for UniswapSwap {
    type Bounds = SwapBounds;
    type Outcome = ExecutionOutcome<SwapResult>;

    const ACTION: &'static str = "uniswap.swap";
    const COMMANDS: Commands =
        Commands::Written(&[
            Command::Preview,
            Command::Execute,
            Command::Continue,
            Command::Observe,
            Command::Dismiss,
        ]);
    const PRIVILEGE: Privilege = Privilege::ExecutionAuthorization;
    const SUMMARY: &'static str = "Swap one asset for another on Uniswap.";
    const CHECKS: &'static [&'static str] = &[
        "The input account holds the input amount.",
        "The quoted output is at least the minimum output amount.",
    ];
}
```

The bounds and checks shown are an illustration; each intent's bounds and checks are agreed when the intent is defined.

## The catalog

The catalog is one list of definitions, given to `intents!`, a declarative macro (`macro_rules!`) defined in the library.

```rust
intents! {
    UniswapSwap,
    SushiSwap,
    BinanceWithdraw,
    // one line per intent
}
```

The macro repeats each name once per enum, so the list above expands to:

```rust
pub enum Action {
    UniswapSwap,
    SushiSwap,
    BinanceWithdraw,
}

pub enum Intent {
    UniswapSwap(<UniswapSwap as IntentDefinition>::Bounds),         // SwapBounds
    SushiSwap(<SushiSwap as IntentDefinition>::Bounds),             // SwapBounds
    BinanceWithdraw(<BinanceWithdraw as IntentDefinition>::Bounds), // WithdrawBounds
}

pub enum Outcome {
    UniswapSwap(<UniswapSwap as IntentDefinition>::Outcome),
    SushiSwap(<SushiSwap as IntentDefinition>::Outcome),
    BinanceWithdraw(<BinanceWithdraw as IntentDefinition>::Outcome),
}
```

It also writes the few functions that need one arm per intent: finding the `Action` for a text such as `uniswap.swap` and printing it back (both from each definition's `ACTION`), decoding the bounds for an action into the right `Intent` variant, and building an action's `Description`. An intent is therefore added by writing its definition and adding one line; nothing else in the library changes. A test in the library checks that no two definitions share an `ACTION`.

## Types

| Type | Purpose | Fields |
| --- | --- | --- |
| `IntentDefinition` (trait) | Implemented once per intent, by a type with no fields such as `UniswapSwap`. The implementation is the intent definition. Its facts are constants of the definition, not fields of a value, so no code can build a swap that claims another privilege. | Types `Bounds` and `Outcome`; constants `ACTION` (the action as text), `COMMANDS`, `PRIVILEGE`, `SUMMARY` (one sentence saying what the intent does) and `CHECKS` (one sentence for each thing GoFin verifies before it asks for authorization). `SUMMARY` and `CHECKS` are text for discovery only; no code acts on them. |
| Bounds types, for example `SwapBounds` | A plain struct holding the bounds of an intent. A required bound is a plain field; an additional bound is an `Option`. Intents with the same bounds share one type. | The bounds, as public fields |
| `Action` | The identifier of an intent, written `<venue>.<verb>`, for example `uniswap.swap`. An enum without fields, generated from the catalog list. | One variant per intent |
| `Intent` | Any one intent: its action together with its bounds. This enum is the catalog as a type: a container that carries out intents matches on it without a catch-all arm, and the compiler then refuses to build until every intent is handled. | One variant per intent, holding that definition's `Bounds` |
| `Outcome` | Any one intent's outcome. | One variant per intent, holding that definition's `Outcome` |
| `Command` | What the caller asks GoFin to do with the intent. | `Read`, `Preview`, `Execute`, `Continue`, `Observe`, `Dismiss` |
| `Commands` | The commands an intent accepts, and whether the caller writes one. | `Written(commands)`: the command line names one of them. `Implied(command)`: the intent has one command and the command line names none. |
| `Privilege` | What an intent requires to be executed. | `None`, `ExecutionAuthorization`, `SystemAuthorization` |
| `Description` | An intent definition as data, for discovery and help. Built from the definition's constants and from the schemas of its bounds and outcome types. Those types derive their schema (`schemars::JsonSchema`), with each field's doc comment as its meaning, so a description cannot disagree with the types. | Action, summary, commands, privilege, bounds (name, type, required or additional, meaning), outcome schema, checks |
| `IntentId` | The identity of one submitted intent. The caller may choose it; otherwise the library creates a random one. | — |
| `Request` | What the CLI sends to the responsible container. | `IntentId`, `Command`, and the `Intent`. A `continue`, `observe` or `dismiss` request carries only the `Action` in place of the intent. An `observe` request may also carry a wait: how long, in seconds, the caller is willing to wait for the outcome to change. |
| `Response` | What comes back. | `IntentId`, `Action`, and `Result<Outcome, IntentError>` |
| `ExecutionOutcome<R>` | The outcome shape execution intents share, so a caller reads every execution the same way, plus the result `R` of the particular intent (for a swap: the amounts in and out and the fees). | `Phase`, `NextAction`, whether the caller dismissed it, the `Terms` once they are known, a `Refusal` when it last stopped without sending, the result `R`, and one `OperationOutcome` per operation, in the order they are carried out. See [The execution outcome](#the-execution-outcome). |
| `IntentError` | Why there is no outcome to return: the command line could not be decoded, the request was refused (an identity already in use, an identity the container does not know, or an action that is not the one the intent was submitted with), or no response arrived. An execution intent whose preparation refuses is not an error: its outcome says so. | Code, message, next action |

Value types such as `Account`, `Asset`, `Network` and `Amount` are not defined here. They come from the domain types library (`lib_domain_types`), which the broker and its integrations use as well.

How the commands apply:

- An information intent accepts only `read`. Its outcome is its own type, for example a list of balances.
- An execution intent accepts `preview`, `execute`, `continue`, `observe` and `dismiss`.
- `execute` always starts a new intent and always carries its bounds. An identity already in use is refused by the responsible container.
- `continue` goes on with an intent submitted earlier, `observe` returns its current outcome, and `dismiss` stops listing an open one that is not in progress. All three requests carry that intent's action and identity and no bounds. Because the caller names the action, the outcome type is known from the definition: it is the type `execute` returns. An outcome that is not final says so, with what is known so far.
- Listing the open intents is an intent of its own in the catalog, with its own outcome type.
- Discovery and system intents have exactly one command, which is implied.
- A system intent the admin binary carries out, such as adding a connection or enabling Yolo, is defined like any other: its privilege is `SystemAuthorization` and its outcome is its own type, for example the stored connection's public details. Its bounds are public details only. No bounds type has a field for a secret, so a secret cannot be written on a command line or carried in a request.

## The execution outcome

Every command on an execution intent returns its `ExecutionOutcome<R>`: `preview`, `execute`, `continue`, `observe` and `dismiss`. It holds a summary of the whole intent, the intent's own result, and one entry per operation with the attempts made of it. Operation and attempt are defined in the [inputs](00-inputs.md#7-vocabulary).

| Type | Purpose | Fields |
| --- | --- | --- |
| `Phase` | Where the whole intent stands: the one value people see and callers branch on. | `NotStarted`, `InProgress`, `NeedsYou`, `Unconfirmed`, `Done`, `Failed`, `Cancelled`, by the rule below |
| `NextAction` | The useful next step, with a message for people. | `Nothing`. `Observe { after }`: observe again, not before that time. `ActAtVenue`: the human must act at the venue; the attempt's `Attention` says where and why. `Continue { after }`: run `continue`, not before that time when one is given. |
| `Terms` | What would be, or was, authorized. Present when the command prepared them, or once the intent is authorized. | Not designed yet; written with the authorization. The approval helper reads them in their JSON encoding to write the prompt. The intent's bounds as authorized, the limits derived for them, such as the maximum fee, and, once authorized, by whom and until when. |
| `Refusal` | Why the intent last stopped without sending: a preparation or the check across operations refused, the human declined, no answer came in time, this Mac cannot ask, or the authorization no longer covers what remains and no new one was given. | Code, message, the operation that caused it when one did |
| `OperationOutcome` | One operation of the intent. | Its name, such as `erc20.approve`; `OperationPhase`; one `AttemptOutcome` per attempt that reached execution, oldest first |
| `OperationPhase` | Where one operation stands, by the rule below. | `NotNeeded`, `NotStarted`, `InProgress`, `NeedsYou`, `Unconfirmed`, `Done`, `Failed`, `Cancelled` |
| `AttemptOutcome` | What is known about one attempt that reached execution. | `AttemptState`; its reference at the external system, such as a transaction hash or an order ID, once known; an `Attention`, when there is one; when it was last observed |
| `AttemptState` | What happened to the payload. One value, so no impossible combination can be written. | `NotSent`: it provably never left. `Uncertain`: the external system may have received it; a timeout or an empty history does not prove `NotSent`, and an attempt nothing was observed about yet is `Uncertain`. Only evidence ends it, never the time that passed: the external system shows the payload, or proves it can never execute, for example the wallet's nonce used by another transaction, an expired blockhash, or a lookup by GoFin's own reference that the venue guarantees. `Rejected`: the external system definitively refused it, and nothing executed. `Pending`. `Partial`: a part has executed so far. `Executed`. `Failed`: it can still carry costs, such as gas. `Cancelled`. `Unknown`: it was received, and the evidence does not say what happened, or conflicts. `NotSent`, `Rejected`, `Executed`, `Failed` and `Cancelled` are final. |
| `Attention` | What the phase alone does not tell. | `ActionRequired { place, reason }`: the human must act at the venue, for example confirm a withdrawal in the exchange's app. `Discrepancy { term }`: what executed differs from the authorized terms; it names the term, and the actual amounts are in the result. |
| `Known<T>` | A value of a result that applies to the intent and may not be known, such as a fee the venue has not reported. | `Value(T)` or `Unknown`. In JSON the value itself, or the text `"unknown"`. A value that does not apply, such as a venue fee where there is none, is left out instead. |

An operation's phase is the first of these that matches:

1. `NotNeeded`: there was nothing to do, for example an approval that was already in place.
2. `NotStarted`: no attempt has reached execution.
3. `Done`: one of its attempts executed.
4. `Cancelled`: its latest attempt was cancelled at the external system. It is not retried.
5. `Failed`: every attempt is final and none executed: each was not sent, was rejected or failed. It can be retried.
6. `NeedsYou`: the human must act at the venue.
7. `Unconfirmed`: the time evidence was expected within has passed and an attempt is still not final.
8. `InProgress`: everything else.

The intent's phase is the first of these that matches:

1. `Failed`: it has a `Refusal`.
2. `Done`: every operation is `Done` or `NotNeeded`.
3. `InProgress`: an operation executed and the next one to carry out is `NotStarted`.
4. Otherwise the phase of the first operation that is neither `Done` nor `NotNeeded`.

So `NotStarted` means that nothing of the intent was ever sent, and `Cancelled` and `Failed` stay apart: a failed intent can be continued, a cancelled one cannot, and what executed before a cancellation is in the result.

An intent is **open** while something it sent is not final (`InProgress`, `NeedsYou` or `Unconfirmed`), or while one of its operations executed and a later one did not, whatever its phase; and it is not dismissed. Open intents are the ones listed. `dismiss` accepts an open intent that is not `InProgress`.

The next action follows from the phase:

| Phase | Next action |
| --- | --- |
| `NotStarted` | `Nothing` under `preview`. Otherwise `Continue`: the command ended before anything was sent. |
| `InProgress` | `Continue { after }` while an operation is still to be sent; `Observe { after }` once every operation was sent. The time is when another observation is useful. |
| `NeedsYou` | `ActAtVenue` |
| `Unconfirmed` | `Continue`: it observes again and retries the operation where that is possible. The message says that the intent can also be dismissed. |
| `Failed` | `Continue` |
| `Done`, `Cancelled` | `Nothing` |

The result `R` is the intent's own. Under `preview` it holds what is expected; afterwards, what was observed. A value that applies and is not known is written as `unknown`, never left out, so a caller can tell a fee that is not known from no fee. A field of a result type that may be unknown is a `Known<T>`. An intent that moves funds between accounts, venues or chains, such as a withdrawal, a deposit or a bridge, reports in its result how far the funds have got; those result types are designed with their intents.

A deposit that needed an approval, observed while the deposit is not yet confirmed:

```json
{
  "phase": "in_progress",
  "next_action": {"code": "observe", "after": "2026-11-19T10:15:30Z", "message": "Waiting for the deposit to confirm."},
  "dismissed": false,
  "terms": {"…": "…"},
  "result": {"…": "…"},
  "operations": [
    {"name": "erc20.approve", "phase": "done", "attempts": [
      {"state": "executed", "reference": "0x5e…", "observed_at": "2026-11-19T10:15:02Z"}
    ]},
    {"name": "aave.supply", "phase": "in_progress", "attempts": [
      {"state": "pending", "reference": "0x9c…", "observed_at": "2026-11-19T10:15:20Z"}
    ]}
  ]
}
```

## Encoding

Everything is JSON in UTF-8, written by the types themselves (`serde`). Amounts are decimal strings, never JSON numbers. A bound the intent does not define is an error, never ignored, so a misspelled additional bound cannot silently disappear.

```json
{"id":"01JCQ7…","command":"execute","intent":{"action":"uniswap.swap","bounds":{"input_account":"base:main","input_asset":"USDC","input_amount":"250","output_asset":"WETH","output_account":"base:main"}}}
{"id":"01JCQ7…","command":"continue","action":"uniswap.swap"}
{"id":"01JCQ7…","command":"observe","action":"uniswap.swap","wait":30}
{"id":"01JCQ7…","command":"dismiss","action":"uniswap.swap"}
{"id":"01JCQ7…","action":"uniswap.swap","outcome":{"…":"…"}}
{"id":"01JCQ7…","action":"uniswap.swap","error":{"code":"…","message":"…","next_action":{"…":"…"}}}
```

`Request`, `Response` and the types inside them implement `Serialize` and `Deserialize`, so writing one as JSON text or reading it back is one `serde_json` call by the component that holds it. Bounds and outcome types derive them. For `Intent`, `Outcome`, `Request` and `Response` they are written by the macro and the library, not derived: the `action` key holds the definition's `ACTION` text and selects the type the `bounds` or the `outcome` is read as. Reading a `Request` from JSON applies the same form checks as `Request::new`. The library opens no connection and reads no stream: how a message travels, and how messages are kept apart on the way, belongs to the components that send and receive it. `--json` output carries a response in this encoding.

A caller gives bounds in one of two forms, and both decode into the same bounds type. Under `--json` the bounds are one JSON object, as in the first line above. Otherwise each bound is a flag. A bound has one name, the field's name, used as its flag and as its JSON key.

## Functions

| Function | Purpose | Inputs | Output | Used in |
| --- | --- | --- | --- | --- |
| `Request::new()` | Builds a request from what the Orchestrator took off the command line. Finds the action in the catalog, takes the command (the one given, or the one the intent implies) and decodes the bounds into that intent's bounds type. Uses the caller's `IntentId` when given and creates one otherwise; `continue`, `observe` and `dismiss` need the identity of the intent submitted earlier and take no bounds; `observe` may take a wait. Checks form only: a known action, a command the intent accepts, required bounds present, well-formed values, no unknown bounds. | The command, when the caller wrote one; the action as text; the bounds, as flag words or as one JSON object; an `IntentId` when the caller chose one; a wait, for `observe` | `Result<Request, IntentError>` | [Build a request](#build-a-request), [Describe](#describe-intents) |
| `Request::action(&self)` | The action of the request's intent. | — | `Action` | [Build a request](#build-a-request) |
| `Action::description(self)` | The intent definition as data. | — | `Description` | [Describe](#describe-intents) |
| `Action::all()` | Every action in the catalog, in catalog order. | — | An iterator of `Action` | [Describe](#describe-intents) |

## Flows

### Build a request

```mermaid
sequenceDiagram
  participant cli as CLI
  participant lib as Intents library

  cli->>lib: Request::new(command, action, bounds, caller's IntentId if any)
  lib->>lib: find the action in the catalog
  lib->>lib: take the command given, or the one the intent implies
  lib->>lib: decode the bounds into the intent's bounds type
  lib->>lib: use the caller's IntentId, or create one
  alt every step succeeded
    lib-->>cli: Request
    cli->>lib: request.action()
    lib-->>cli: Action
  else a step failed
    lib-->>cli: IntentError
  end
```

1. The words passed in are what is left of the command line after the caller's options and the command word.
2. The bounds arrive as flag words or as one JSON object. Both decode into the same bounds type.
3. For `continue`, `observe` and `dismiss` there are no bounds to decode, and the identity of the intent submitted earlier is required.
4. An `IntentError` names the step that failed: an unknown action, a command the intent does not accept, a missing required bound, a malformed value or an unknown bound.

### Describe intents

```mermaid
sequenceDiagram
  participant cli as CLI
  participant lib as Intents library

  cli->>lib: Request::new(no command, action, bounds)
  lib-->>cli: Request (read, a discovery or help intent)
  alt list the intents
    cli->>lib: Action::all()
    lib-->>cli: every Action
    cli->>lib: action.description(), for each Action
    lib-->>cli: Description
  else describe one intent
    cli->>lib: action.description(), for the Action in the request's bounds
    lib-->>cli: Description
  end
```

## Decisions

| Decision |
| --- |
| The catalog is compiled into the library as the `Intent` enum. Nothing is loaded at run time, so the catalog cannot be missing, stale or tampered with separately from the binaries. |
| An intent definition is one implementation of `IntentDefinition`, naming the intent's bounds type and outcome type. Adding an intent means writing that implementation and adding one line to the catalog list. Intents with the same bounds or the same outcome share those types. |
| The `Action`, `Intent` and `Outcome` enums and the functions with one arm per intent are generated from the one catalog list by a declarative macro, so an intent is never listed twice. |
| A definition never says how the intent is carried out. The responsible container matches on `Intent` without a catch-all arm, so the compiler names every place a new intent still has to be handled. |
| A definition does not name its responsible container. Only the CLI needs that, to route a request, so it is the CLI's table: a match on `Action` with an arm for every intent, so the compiler refuses to build the CLI while an intent has no container. |
| A definition does name the privilege the intent needs. Discovery shows it to the caller, and the container that executes the intent enforces it from the definition, not from anything the CLI sent. |
| A request carries its command (`read`, `preview`, `execute`, `continue`, `observe` or `dismiss`). The library checks only that the intent accepts the command; what the command means for that intent is the responsible container's knowledge. |
| A `Request` that exists is well-formed, whether `Request::new` built it or it was read from JSON: both apply the same form checks, so the broker never accepts a request the CLI would refuse. The library checks form only; whether an intent is allowed or possible is checked by its responsible container. |
| Every execution intent returns one `ExecutionOutcome`, whatever the command and however many operations it takes. The summary reads the same for all of them; only the result type differs. |
| A preparation that refuses and an authorization that is not given are reported in the outcome, not as an error, so `execute` and a later `observe` of the same intent say the same thing. The refusal belongs to the intent and names the operation when one caused it. |
| An attempt has one state, not one value for whether it was sent and another for what happened to it. |
| `Cancelled` is a phase of its own. A failed intent can be continued and a cancelled one cannot, so one word for both would mislead the caller. |
| The next action follows from the phase alone and promises nothing about authorization: whether the next payload fits the authorized terms is known only when it is prepared. |
| The outcome has no field for how complete its amounts are. A value of the result that applies and is not known is written as `unknown` and never left out, so a caller can tell it from a value that does not apply and reports it instead of passing over it. |
| How far a movement of funds has got is part of the result of the intents that move funds, not of the shared outcome. |
| Everything is encoded as JSON, by `serde` on the types; descriptions and schemas are derived from the same types. `--json` output must be JSON, the approval helper is written in another language, and messages are small and rare, so a second, binary encoding would add a format to keep in step and save nothing a caller would notice. |
| The library does no input or output. It turns its types into JSON text and back; the components that hold a connection carry the text. |
