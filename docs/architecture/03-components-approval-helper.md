# C4 level 3: approval helper components

- Status: draft in review by the human. Changed in that review and not yet reviewed independently: the helper writes the summary from the intent's terms
- Date: 2026-12-01

Components of the approval helper (`approval_helper` in [02-containers.md](02-containers.md)): `GoFin`, a small native macOS program in Swift. The broker starts one for each authorization it needs from the human. The broker sends it the intent's action and terms. The helper writes the summary of them, shows it in the operating system's biometric prompt, and answers with the human's decision. It exists because the broker is a root service outside the human's login session and cannot show a prompt there itself.

## Components

```mermaid
flowchart LR
  classDef container fill:#438dd5,stroke:#2e6295,color:#ffffff
  classDef component fill:#85bbf0,stroke:#5d82a8,color:#000000
  classDef external fill:#8a8a8a,stroke:#6b6b6b,color:#ffffff
  classDef person fill:#08427b,stroke:#052e56,color:#ffffff

  broker["<b>Broker service</b>"]:::container

  subgraph approval_helper["Approval helper (GoFin)"]
    direction LR
    ah_request_handler["<b>Request handler</b>"]:::component
    ah_summary_writer["<b>Summary writer</b>"]:::component
    ah_prompter["<b>Prompter</b>"]:::component
  end

  auth["<b>Execution authentication<br/>provider</b>"]:::external
  human["<b>Human user</b>"]:::person

  broker -- "AH1 starts it with<br/>one request / the answer" --> ah_request_handler
  ah_request_handler -- "AH2 action and terms /<br/>summary" --> ah_summary_writer
  ah_request_handler -- "AH3 summary" --> ah_prompter
  ah_prompter -- "AH4 biometric<br/>prompt" --> auth
  human -. "AH5 approves<br/>(Touch ID)" .-> auth
```

The dashed line is what the human does directly with the operating system, outside GoFin.

### Elements

| ID | Type | Name | Responsibility |
| --- | --- | --- | --- |
| `ah_request_handler` | Component | Request handler | The program's entry point. Reads one request from its standard input, has the Summary writer turn it into the summary, has the Prompter ask the human, writes one answer to its standard output and exits. A request it cannot read, or for an intent the Summary writer does not know, gets no prompt and no answer: it exits. |
| `ah_summary_writer` | Component | Summary writer | Writes the text of the prompt from an intent's action and terms. It has one formatter per execution intent, which knows what matters for that intent and in which order: the amounts, the accounts, the limits. Formats values for reading and shortens the text to what the prompt shows, least important part first. |
| `ah_prompter` | Component | Prompter | Asks the execution authentication provider for a biometric approval, with the summary as the text of the prompt. Biometric only: no password fallback, and an earlier approval is never reused. |

### Relationships

| ID | From | To | What flows |
| --- | --- | --- | --- |
| AH1 | `broker` | `ah_request_handler` | The broker's Authorizer starts the helper as the human's user in the human's login session, writes one request to its standard input and reads one answer from its standard output (L2 C5, broker BR13) |
| AH2 | `ah_request_handler` | `ah_summary_writer` | The action and the terms; back comes the summary, or that the intent is not known |
| AH3 | `ah_request_handler` | `ah_prompter` | The summary; back comes approved, declined or unavailable |
| AH4 | `ah_prompter` | `auth` | One biometric prompt showing the summary (L2 C6) |
| AH5 | `human` | `auth` | Touch ID, or cancelling the prompt (L2 C7) |

The helper uses no GoFin library: it is the only part of GoFin not written in Rust. It reads the terms with its own Swift types, and a check in the build compares its formatters with the catalog of execution intents and fails when an intent has none. The development environment has no approval helper; development approval is given inside the broker.

## The request and the answer

Both are one line of JSON in UTF-8.

```json
{"action":"uniswap.swap","terms":{"…":"…"}}
{"answer":"approved"}
```

| Message | Field | Meaning |
| --- | --- | --- |
| Request | `action` | Which intent the human is asked to approve. It selects the formatter. |
| Request | `terms` | What would be authorized: the `Terms` of the [intents library](04-intents.md#the-execution-outcome), in its JSON encoding. The broker sends them as it derived them and writes no text for the prompt. |
| Answer | `answer` | `approved`: the human approved with Touch ID. `declined`: the human cancelled, or the biometric check failed. `unavailable`: no biometric approval is possible on this Mac right now, for example no sensor, none enrolled, or no login session with a screen. |

The request carries nothing else: no secret, no payload, no account credentials, no identity of the intent and no time limit. How long the human has is the broker's business: it stops the helper when the time is up, which closes the prompt.

macOS shows the summary after its own words "GoFin is trying to", so a formatter writes text that completes that sentence, for example "swap 250 USDC for at least 0.071 WETH on Uniswap from base:main, paying a fee of up to 0.40 USD". What the summary must say for each intent is decided with that intent, so the human can tell what they approve from the prompt alone.

## Flow

```mermaid
sequenceDiagram
  participant broker as Broker service
  participant ah_request_handler as Request handler
  participant ah_summary_writer as Summary writer
  participant ah_prompter as Prompter
  participant auth as Execution authentication provider
  actor human as Human user

  broker->>ah_request_handler: start the helper in the human's session, write the request
  ah_request_handler->>ah_summary_writer: action and terms
  ah_summary_writer-->>ah_request_handler: summary
  ah_request_handler->>ah_prompter: summary
  ah_prompter->>auth: biometric prompt with the summary
  auth->>human: the prompt
  human-->>auth: Touch ID, or cancel
  auth-->>ah_prompter: result
  ah_prompter-->>ah_request_handler: approved, declined or unavailable
  ah_request_handler-->>broker: the answer, then exit
```

1. The broker treats anything but `approved` as no authorization: `declined`, `unavailable`, a helper that exits without answering, or an answer it cannot read.
2. When no answer has come by its time limit, the broker stops the helper. That is a result of its own, "no answer in time", so the outcome does not tell the caller that the human said no when they were simply not there.
3. `unavailable` is told apart from `declined` for the same reason: the human did not say no, this Mac cannot ask them.
4. One helper process serves one request. Two intents waiting for authorization at the same time are two helper processes and two prompts.
5. The helper cannot give authorization by itself. It only reports what the operating system said; the broker decides what the answer means and stores the authorization.

## Decisions

| Decision |
| --- |
| The helper is a separate program because of where it must run: a biometric prompt can only be shown inside the human's login session, and the broker runs outside it as root. It is Swift because the operating system's authentication interface is native. |
| The human sees the operating system's own prompt and nothing else; the helper has no window of its own. |
| The helper writes the summary, from the terms the broker derived. What matters differs from intent to intent, and the helper is the part that knows how the prompt shows and shortens text. Nothing the agent sent is shown except as it appears in those terms. |
| This is about what the human sees, not about checking the broker: the broker still derives the terms and decides what an answer means. |
| An intent without a formatter gets no prompt, so it cannot be approved by Touch ID. The build check keeps that from reaching a release. |
| Approval is biometric only. There is no password fallback, and each request needs a new touch. A Mac that cannot ask for a biometric approval cannot authorize through the helper; the human can still enable Yolo. |
| The broker trusts an answer because of how it got it, not because of anything inside it: the broker itself started the installed helper, by its full path and with an environment it chose, and reads the answer from a pipe that only that process holds. The messages therefore carry no nonce and no signature. |
| Another program can show a prompt that looks the same, even by running the installed helper with its own terms. That gains it nothing: an answer counts only when the broker reads it from a helper it started, and the broker only ever asks about terms it derived itself. The helper therefore does not check who started it. |
| The release build signs the helper with the hardened runtime, so other processes of the human's user cannot attach to it or load code into it while it runs. |
| The helper sees only the action and the terms: never a secret, a payload or a time limit. |
