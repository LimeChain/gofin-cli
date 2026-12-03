# C4 level 4: session verifier

- Status: agreed
- Date: 2026-12-03

Code-level view of the Session verifier (`ad_session_verifier` in [03-components-admin.md](03-components-admin.md)): how the admin binary establishes that the human is at the terminal it runs in, and that nothing else shares that terminal. The admin binary is the only caller.

sudo's password keeps the agent out. The Session verifier covers the case the password does not: a terminal the agent shares, in which the human types the password themselves.

## Types

| Type | Purpose | Fields |
| --- | --- | --- |
| `HumanSession` | Proof that the checks below passed, and the only way to the terminal. Only `HumanSession::verify` creates one. Whatever shows something to the human or reads from them takes a `&HumanSession`, so the compiler refuses code that asks before the checks ran. | The terminal device, opened by the verifier |
| `SessionRefusal` | Which check failed, so the human can be told what to do. | `NotATerminal`, `ForeignTerminal` (not opened by Apple Terminal or the system SSH server), `SharedTerminal` (something else runs in it), `NotForeground` |

## Functions

| Function | Purpose | Inputs | Output |
| --- | --- | --- | --- |
| `HumanSession::verify()` | Runs the three checks, in order, and opens the terminal device. Reads everything from the operating system, nothing from the environment. | — | `Result<HumanSession, SessionRefusal>` |

## The checks

| # | Check | What it rules out |
| --- | --- | --- |
| 1 | The terminal was opened by Apple Terminal or by the macOS system SSH server. Where sudo runs the command in a terminal of its own, this means the terminal sudo was started in. | A terminal owned by an agent tool, an editor or a terminal multiplexer, also inside Apple Terminal. Its owner sees every key and can type. |
| 2 | sudo was started by that terminal's login shell, and nothing else runs there: only the login processes, that shell, sudo with its helper process, and this process. | Anything else in the same terminal, which could read the keys typed and put keys in. |
| 3 | This process is in the terminal's foreground, and reads and writes the terminal itself, not its standard input and output. | Redirected or piped input, and a background process. |

When a check fails, the admin binary changes nothing, reads nothing, and tells the human to run the command in a new Terminal window.

## What the checks do not cover

- **The sudo password.** It is typed before the admin binary starts.
- **A process of the human's user that opens the terminal device from outside the session.** It could take keys as they are typed.
- **A sudo that does not ask**: a Mac where sudo needs no password, or a remembered password in a terminal an agent shares. The CLI starts sudo so that it asks, but the admin binary cannot tell whether it did.
- **A session the agent opens for itself**, for example through the SSH server on the same Mac. Only the sudo password stands.
- A process that already runs as root, automation of the screen and keyboard, a key logger, and an SSH client machine the human does not control.

## Decisions

| Decision |
| --- |
| The checks are made from what the operating system reports about the terminal and its processes. An environment variable can be set by whoever started the command, so none is read. |
| Passing the checks gives a value, `HumanSession`, that every prompt and every output needs. The order "verify first, then ask" is therefore kept by the compiler, not by care. |
| The checks narrow who can type into the terminal. They do not replace the sudo password, and what they do not cover is written down above instead of being closed with more checks. |
