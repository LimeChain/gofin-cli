# C4 level 4: secret collector

- Status: agreed
- Date: 2026-12-03

Code-level view of the Secret collector (`ad_secret_collector` in [03-components-admin.md](03-components-admin.md)): the one place a secret enters GoFin. It reads a secret the human types, or generates a wallet key, and hands it on as a `Secret` of the [protected store library](04-protected-store.md). The admin binary's Connection manager is the only caller.

## Types

| Type | Purpose | Fields |
| --- | --- | --- |
| `SecretRequest` | Which secret is needed. It comes from the connection's public details, never from the human's free choice at the prompt. | `Typed(credential type)`: the parts that type has, such as an API key and its secret, or one wallet key. `Generated(key type)`: a new wallet key of that type. |
| `CollectedSecret` | What comes back. | The `Secret`; for a wallet key, the address derived from it |
| `CollectError` | Why there is no secret. It names the part and the problem, never anything that was typed. | `Cancelled` (the human interrupted or ended the input), `Empty` (part), `Malformed` (part: it does not have the form its type requires), `NoRandomness` |

`HumanSession` comes from the [session verifier](04-session-verifier.md), and `Secret` from the protected store library.

## Functions

| Function | Purpose | Inputs | Output |
| --- | --- | --- | --- |
| `collect()` | Obtains one secret. For `Typed`, prompts for each part in turn on the session's terminal with echo off, and checks its form only. For `Generated`, takes random bytes from the operating system and makes a valid key of that type. Derives a wallet key's address before the bytes go into the `Secret`. | `&HumanSession`, `SecretRequest` | `Result<CollectedSecret, CollectError>` |

## What always holds

- **One way in.** A typed secret is read from the session's terminal and from nowhere else: not from standard input, an argument, the environment or a file.
- **Not visible while typed.** Echo is off for each part, and is turned on again however the read ends: finished, cancelled or interrupted by a signal.
- **No text form.** What is typed goes into a `Secret`, and every other buffer that held it is wiped. The collector never prints, logs or reports a secret, and no error carries one.
- **A generated key is never shown.** Only its address leaves the collector.
- **Form only.** The collector checks that a part is not empty and has the form its type requires. Whether a credential works is the Venue client's check; whether an address is the expected one is the Connection manager's.
- **Nothing is kept.** The collector stores nothing. The `Secret` lives in memory until the Connection manager stores it, and is wiped when dropped.

## What this does not cover

- Everything the [session verifier](04-session-verifier.md#what-the-checks-do-not-cover) does not cover: a key logger, a root process, a process that opens the terminal device from outside.
- **The clipboard.** A secret the human pastes stays in the clipboard, where other programs of theirs can read it.
- **A wrong secret that is well-formed.** It is caught by the venue check or by the address shown for review, not here.

## Decisions

| Decision |
| --- |
| A secret is typed or generated, and enters through this one function. A second way in, such as a flag or a file, would be a place where an agent could supply or read one. |
| The request says which parts to ask for, from the connection's credential type. The human is never asked what kind of secret they are about to type. |
| A typed secret is asked for once, not twice. A mistyped credential fails its check and a mistyped wallet key shows the wrong address, so a second entry would add a prompt and catch nothing more. |
| A wallet key's address is derived here, so the key is used in one place before it is stored and nothing else has to read it. |
