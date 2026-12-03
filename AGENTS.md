# Working on GoFin

## Priorities

1. Make GoFin fast, clear and frictionless for humans and agents.
2. Protect production secrets and enforce the human's financial intent independently of the agent.
3. Keep integrations easy to add through simple, reusable component boundaries.

## Development principles

- Minimize human re-authorization and time from approval to write submission. Repeated approval is a major verification hurdle: retain valid per-action authority and accommodate quote, fee and execution variations within approved limits. Complete non-time-sensitive preparation before approval and keep the submission path short. Request re-authorization only when existing authority cannot cover the action; preserve required freshness, binding and policy checks without silently broadening consent.
- The agent orchestrates logical actions under native per-action approval or protected Yolo. Outcomes retain verified facts and unresolved identities without blocking unrelated work; dependent stages still require verified prerequisites. Retired plans, reusable grants and USD budgets cannot authorize new work.
- Keep argument parsing and presentation in the CLI; the broker independently validates authority and coordinates execution. Keep venue/protocol behavior in adapters and typed financial accounting in shared libraries.
- For all exchange integrations, use CCXT's supported behavior rather than reimplementing it. Verify support in the pinned dependency, including native/implicit endpoints when unified methods do not cover the required behavior. Add custom code only for missing functionality or demonstrated incompatibilities with GoFin's safety and exact-accounting requirements; keep extensions narrow and document why they are needed. Preserve independent authorization, dispatch checks, durable submission identities, exact quantities and recovery semantics when using CCXT.
- Use exact quantities, explicit asset/network identities and verified evidence. Persist submission identity before dispatch; reconcile uncertain outcomes instead of replaying writes. Submission acceptance is not settlement.
- Preserve credentials, financial history, pending identities and historical approval bindings across upgrades. Use versioned migrations and test interrupted upgrades where persistence changes.
- Keep public help, discovery, schemas and examples aligned with actual behavior. Preserve venue-specific meanings and report incomplete observations honestly.
- Keep companion skills discovery-first. Do not copy changing provider, network, protocol, asset, route or operation catalogs; operation-specific command examples; schema fields; option inventories; timeouts; fee or slippage defaults; or numeric product limits into a skill. Skills should retain stable safety, authorization, accounting and recovery invariants, then direct the agent to the installed `gofin --help` and `gofin capabilities --json`, followed by current `gofin explain NAME --json`, `gofin schema NAME --json` and relevant live reads. If the installed CLI is unavailable, report current runtime support as unverified and distinguish repository intent or historical evidence from installed capability.
- Preserve Aave V3 market, reserve, collateral and debt identities independently. Keep market selection and health/debt bounds fixed through preview, approval and dispatch; test supported markets through their owned fork targets.- Make the smallest complete change. Fix defects within the requested workflow; keep unrelated improvements separate and avoid speculative abstractions or extra release gates.

## Read only what the task needs

GoFin is a Rust workspace. Start with the affected code, its tests and nearby instructions. There is no mandatory full-document reading pass.

| When needed | Reference |
| --- | --- |
| Public commands or development entrypoints | [Usage reference](docs/usage.md), [contributor guide](CONTRIBUTING.md), `make help`, and CLI discovery |
| Component boundaries or a cross-component design change | [Rust architecture](docs/rust-architecture.md) |
| Production authorization, signing or credential changes | [Security contract](docs/security.md) |
| Terminal enrollment, approval presentation or machine discovery | [Onboarding contract](docs/onboarding.md) |
| Test selection, workflow fixtures or evidence requirements | [Testing guide](docs/testing/README.md) |
| Environment lifecycle or an owned fork | [Development environments](docs/testing/development-environments.md) or [fork setup](docs/testing/fork.md) |
| Aave V3 source or market work | Current Aave schemas and `make test-aave-fork` / `make test-aave-cli-fork` |

Read relevant sections rather than entire manuals. Use existing source and tests to locate integration-specific behavior; do not require a new guide for each integration.

## Production and development boundaries

Production credentials, policy and authorization belong to the protected broker. Keep OS authentication behind `gofin-authorization`; enforce each action’s approved native financial terms independently at dispatch. Never expose production secrets to agent tools or collect them in chat. Protected, default-off Yolo mode is an explicit product exception to per-action human approval: only the verified human Apple Terminal or macOS system OpenSSH session and fresh sudo path may enable or disable it. It is a typed financial authorization source, never a client flag, environment switch, development-mode inference or permission to change protected configuration. Preserve every native financial bound and validation check. Personal USD limits are retired; enabled Yolo is bounded by each action’s terms.

Yolo disable invalidates unused Yolo-derived authority. Durable submission admission is the cutoff: admitted immutable submissions may finish dispatch and reconciliation after disable; unadmitted work cannot gain Yolo authority. An authorization Yolo gave holds while Yolo is on and it has not expired: re-enabling Yolo makes an unexpired one usable again, and Yolo activations carry no identity. See [the security contract](docs/security.md#protected-yolo-authority).

The isolated development environment is agent-controlled and separate from the installed service. Production enrollment and human-only policy-change rules do not prohibit its supported disposable-credential setup, native test bounds or automatic development approval. Keep those capabilities confined to the development examples. Default automated tests use synthetic credentials and isolated local fixtures.

For live end-to-end verification, use the [$gofin-e2e skill](skills/gofin-e2e/SKILL.md) and follow its workflow. Keep live-verification instructions in that skill rather than duplicating them here.

## Development loop

- Choose routine implementation details autonomously. Ask only for missing information or decisions that materially change the requested behavior. Delegate substantial independent work when it saves time; keep small fixes local.
- Use the current worktree's Make entrypoints:

```sh
make dev-env-start
make dev-env-cli ARGS='capabilities --json'
# After source edits, rebuild both binaries while retaining environment state:
make dev-env-stop
make dev-env-start
make dev-env-stop
```

- `DEV_ENV` defaults to `local`, scoped to the worktree. Use the same explicit name on every command when selecting another environment. CLI invocation uses the existing binary snapshot and does not rebuild. Stop preserves state; reset only when intentionally discarding stopped synthetic state.
- `make dev` uses the installed protected service for broker commands. Use `make dev-env-*` for isolated iteration; installation, updates, uninstall and release bundles are separate tasks.
- Run the smallest meaningful regression while editing. When stable, run the affected suite and any necessary broader checks once. Use the [verification selection table](docs/testing/README.md#verification-selection); do not rerun expensive passing suites without relevant changes or new evidence.
- Finish the affected workflow, including relevant failure/recovery paths. Keep implementation defects as work to fix; do not transfer ordinary debugging to human verification. Native Touch ID and installed isolation need separate observed evidence.

## CLI experience

- Keep GoFin terminal-driven. Human output should state the action, result and useful next step; place technical detail behind explicit options. Use shared presentation helpers.
- Show activity only while work runs and clear it before input/results. Use semantic color across the message row; respect `NO_COLOR`, `TERM=dumb` and redirection.
- Explain password/approval requests, scope and expiry concisely. Keep material amounts, destinations and permissions visible. The agent must disclose material fees, fee caps, uncapped fee risks and timing in chat as relevant before execution, including under Yolo; compact native prompts need not repeat them. Do not add custom approval or credential dialogs; production configuration uses fresh OS sudo and exact protected terminal confirmation; financial biometric approval uses the OS prompt.
- Treat `--json` as a stable execution contract: no terminal input, animation, color or human chatter; keep structured results, errors and exit behavior consistent. It does not bypass required authorization.
- For changed terminal paths, test relevant TTY, redirected, machine-output, cancellation and expiry behavior using temporary homes and fixtures.

## Architecture documentation

The target architecture lives in [docs/architecture](docs/architecture/README.md), following the C4 model. To write, change or review it, use the [$c4-architecture skill](skills/c4-architecture/SKILL.md) and follow it. New work that adds or changes anything those documents describe includes updating them, by the same skill. Keep the rules for writing architecture documents in that skill rather than duplicating them here. Review renders and reviewer briefs belong in ignored `.context/`.

Specific to GoFin's architecture:

- At level 4, prefer idiomatic Rust: typestates checked by the compiler, constructors over setters, public fields over getters, and traits that let a type load and persist itself.
- These risks in release and install were considered and accepted. Do not propose mitigations for them again without a new reason: a first install trusts the release site through HTTPS only, with no out-of-band fingerprint; the installer does not check the pinned archive hash again as root; `sudo` is found through `PATH`; signing keys are passed to the signing tool in environment variables.

## Completion and documentation

Report what changed, exact relevant checks and their outcomes, and remaining limitations. Distinguish synthetic, fork, live-read, live-write and native-approval evidence; do not claim unobserved cases passed. Keep progress updates brief and explain concrete blockers.

Update documentation when a public command, behavior or architectural contract changes. Record significant design choices in the relevant existing document, not a per-task implementation log. Small internal fixes need no documentation churn. Put private execution evidence in ignored `.context/` when needed; never commit secrets, private account mappings, signed requests or raw live logs.
