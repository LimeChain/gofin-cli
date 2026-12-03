# Intent schemas

- Status: draft for review, written from the intent model and an inventory of today's catalog
- Date: 2026-12-01

This document gives every catalog entry and CLI command GoFin exposes today its place in the target architecture's catalog of intents, with its bounds.
It builds on the [intent model](intent-model.md) and uses the vocabulary of the [inputs](../architecture/00-inputs.md#7-vocabulary). Nothing here is agreed; a cell marked "(proposal)" is one this draft decided without an agreed source.
The intent model, the decisions log, the inventory and today's code say "operation" for what the caller submits (`uniswap.swap`). Here that is an **intent**, identified by its **action**; an **operation** is only what the broker sends to carry an intent out: a transaction, an order, a transfer.

## 1. Conventions

### 1.1 Accounts

- An own account is named by its connection, with the venue or network in front: `binance:main`, `base:main`, `solana:trading`.
- Where a venue keeps separate balances, the sub-wallet follows a slash: `binance:main/spot`, `binance:main/usdm`, `hyperliquid:main/perp`.
- A recipient that is not an own connection is `<network>:<address>`. Inside a venue it is `<venue>:<the venue's identifier>`, for example `hyperliquid:<address>` (proposal).
- There is no separate venue, network, chain or direction bound: the accounts carry them. Funds move from `input_account` to `output_account`. The action says at which venue GoFin acts. The one exception: a venue account does not say which network a deposit address is for, so the few intents that concern a venue's deposit address name the `network` (proposal; open question 20).
- Kraken Spot (`kraken:`) and Kraken Futures (`krakenfutures:`) are separate venues.
- Where a venue pays out only to saved addresses, the caller still gives the address. GoFin finds the saved entry and refuses when there is none, or more than one.
- Where a row writes `output_account` (= `input_account`), the two must be the same account.

### 1.2 Positions

- A position is what an account holds at a protocol. It is its own bound: `position` = `<protocol>:<identifier>`.
- Forms used here: `aave:<pool>`, `kamino-lend:<obligation>`, `kamino:<vault>`, `morpho:<vault>`, `meteora:<pool or position>`, `hyperliquid-vault:<vault>`, `kraken-earn:<strategy>`, `jupiter-perps:<position>`, `hyperliquid-perp:<market>`, `papertrade:<position>`.
- A position's network is the network of the account that owns it. Naming the position names the market.
- An existing position is named by its own address; what it belongs to (a pool, a market) is derived and checked. Opening a position names the parent.

### 1.3 Assets and amounts

- An on-chain asset is its exact contract or mint address, or `native`. An exchange asset is the venue's asset code.
- A perpetual market has one name, written as an asset of the account, such as `ETH-PERP` (proposal). An order names it as `input_asset` or `output_asset`. A setting names it as `market`. Where margin moves behind the position in that market, it is the `position` `hyperliquid-perp:<market>`. Reads and cancels also name spot markets, so their `market` is the venue's own market identifier (section 4).
- An amount is a decimal string in the asset's own units, never atomic units (proposal: several intents take atomic units today).
- Where a table says `all` is allowed, `input_amount` may be `all`. GoFin resolves it in preparation and the terms show the exact amount. `max_input_amount` caps it.
- A bound that is an amount of a named asset (`margin`, `max_venue_fee`) carries the asset and the amount. A liquidity intent takes two `input_asset` and `input_amount` pairs. How pairs and lists are spelled on the command line belongs to the CLI's caller contract.

### 1.4 Legend and how today's inputs were classified

| Mark | Meaning | Applied to |
| --- | --- | --- |
| **R** | Required bound. A plain field of the bounds type. | What the intent model agreed as required; otherwise the least the action needs. |
| **A** | Additional bound. Optional. When given it is checked up to authorization and is part of the terms the human authorizes. When absent, GoFin derives a value where one is needed and shows it in the terms. | Every limit or protection, including the ones today's inputs require. Selections a caller reasonably needs: time in force, post-only, a pool, a fee tier, a route. |
| **derived** | Not a bound. GoFin works it out and, where it matters, shows it in the terms. | Side and market from the two assets, the network from the account, venue-internal identifiers, deposit addresses, token accounts, each attempt's submission identity. |
| **dropped** | Gone. | Accounting reservations, fields of the retired plan model, raw venue parameters, order shapes the intent model defers. |

Omitted additional protections follow the same rules under Touch ID and Yolo (agreed, OQ1): conservative derived defaults for slippage/output floors (50 bps on swaps/liquidity/bridges; 100 bps share buffer on `morpho.withdraw`), fees and rent (1.5×–2× simulated gas/priority fee, exact or 1.1× venue fee, exact required Solana rent), and execution defaults (`GTC` for limit, `IOC` for market where required, 5–10 min chain deadline, even DLMM bin spread); explicit `Terms.disclosures` where a venue cannot cap fees or proceeds; and unenforced lending risk bounds with `ProjectedHealthFactor` disclosed when omitted.

Each family names the bounds type its intents share. An intent whose row adds a bound of its own has a bounds type that adds it. A row that lists fewer bounds than its family's set has a bounds type of its own. A bound that the action itself fixes to one value is not a bound: `jupiter.perps.increase_market` is always a `market` order that increases a position, so it takes neither `order_type` nor `position_effect`.

### 1.5 Additional bounds used across families

Family tables list these by name where they apply. The three fee bounds apply to every execution intent that can incur that fee and are not repeated in the tables; a row says so where one does not apply.

| Bound | Meaning | Replaces today's |
| --- | --- | --- |
| `max_network_fee` | The most the intent may pay the network across all its operations, in the network's native asset. A list with one amount per network where the operations run on more than one (bridges, `papertrade.withdraw`). | `max_fee_eth`, `maxFeeEth`, `maxFeeNative`, `max_fee_sol`, `maxFeeSol`, `maximum_network_fee_lamports` |
| `max_account_funding` | Solana only: the most SOL the intent may lock to create accounts. | `max_account_funding_sol`, `maxAccountFundingSol`, `maximum_account_funding_lamports`, `max_temporary_rent_sol` |
| `max_venue_fee` | The most the venue or protocol may charge, in the asset it charges. A list where it may charge in more than one asset. | `maxFee`, `max_fee`, `max_fee_usdc`, `maximumFee`, `maximum_fees`, `maximumFees`, `maxDepositFee`, `maximum_protocol_fee_atoms`, `maximum_protocol_fee_usd_atoms`, bridge `fee_caps` |
| `min_output_amount` | The least `output_asset` received, after the fees taken from it. | `min_output`, `minimum_output_atoms`, `minReceiveAmount`, `minimumReceive`, `minimum_receive_atoms`, `min_shares`, `minimum_shares_atoms`, `minimum_jlp_atoms` |
| `max_input_amount` | The most given when `input_amount` is `all`. | `max_amount`, `maximum_quantity`, `maximum_repay_atoms`, `max_shares` on a redemption |
| `max_slippage_bps` | The most the price may move against the quote. | `slippage_bps`, `maximum_slippage_bps` |
| `deadline` | The latest time the payload may execute, enforced by the venue or chain. | `deadline`, `processBefore` |
| `expires_at` | When a resting order or an allowance ends. | `expired_at_unix`, `expiretm`, `expiration` |
| `time_in_force`, `post_only` | How long an order rests, and that it may only add liquidity. | `time_in_force`, `timeInForce`, `timeinforce`, `postOnly`, `post_only`, `LIMIT_MAKER`, `alo`, `oflags` |

### 1.6 Today's inputs that become the same thing in every family

The family lists below name only what is particular to the family.

| Today | Becomes |
| --- | --- |
| `account`, `wallet`, `from`, `fromAccount`, `fromUser`, `fromWallet`, `sourceWallet` | `input_account` |
| `recipient`, `address`, `destination`, `to`, `toAccount`, `toUser`, `toWallet`, `targetAccount` | `output_account` |
| `coin`, `currency`, `asset`, `unit`, `token`, `mint`, `token_in`, `input_mint`, `token_mint`, `fromCurrency`, `deposit_token` | `input_asset` |
| `token_out`, `output_mint`, `toCurrency`, `receive_token` | `output_asset` |
| `amount`, `amount_atoms`, `quantity`, `quote_order_quantity`, `size`, `volume`, `baseSize`, `making_amount_atoms`, `taking_amount_atoms`, `size_usd_atoms`, `shares_atoms`, `jlp_atoms` | `input_amount` or `output_amount` |
| `ordertype`, `orderType` | `order_type`: `market` or `limit` |
| `limit_price`, `limitPrice`, `price` | derived: the rate `output_amount` ÷ `input_amount` |
| `market`, `vault`, `vault_address`, `obligation`, `strategy_id`, `pool` (as what a position belongs to) | `position` |
| `network`, `chain_id`, `chainId`, `cluster` | derived from the account |
| `symbol`, `pair`, `productId`, `instrument`, `side`, `type`, `is_long`, `market_type` | derived from the two assets and the account |
| `request_id`, `requestId`, `cl_ord_id`, `cliOrdId`, `clientOrderId`, `userref` | derived: the caller sees one identity per intent, and the broker gives each attempt its own submission identity in the form the venue takes (1.7) |
| `operation_id`, `operationId`, `original_operation_id`, `parent_operation_id` | the identity of the intent that placed the order or sent the transfer: one of the two ways a cancel or an edit names its target (2.14, 2.15), and `intent` on the nonce intents (2.16) |
| `original_submission`, `originalSubmission` | dropped: an echo of what GoFin already stored |
| `action`, `family`, `protocol` (discriminators of shared input types) | derived |
| `validate` | dropped: the `preview` command |
| `broker`, `asset_class`, `aclass`, `stptype`, `starttm`, `cancel_response` | dropped: raw venue parameters |
| `rebase_multiplier`, `denomination` | open: for tokenized stocks they change what an amount means (2.1, Open) |
| `maximum_loss`, `maximum_profit`, `maximum_funding_loss`, `maximum_funding_profit`, `maximumLoss`, `maximumProfit`, `maximumFundingLoss`, `maximumFundingProfit`, `max_realized_loss_usdc`, `settlementLimits` | dropped: settlement expectations of the retired accounting |
| `network` value `ethereum` as an alias of `evm` | dropped |

### 1.7 What every execution intent has in common

- **Commands:** `preview`, `execute`, `continue`, `observe`, `dismiss`. `continue`, `observe` and `dismiss` take the action and the intent's identity and no bounds.
- **Privilege:** execution authorization. **Responsible container:** the broker.
- **Identity:** one per submitted intent, and the only one the caller sees. The caller may choose it; otherwise GoFin creates one. The broker gives each attempt its own submission identity, in the form the venue takes (a client order ID, an idempotency key, a transaction hash); that is derived, not a bound.
- **Outcome:** `ExecutionOutcome<R>` from the [intents library](../architecture/04-intents.md#the-execution-outcome): the phase, the next action, the terms, the result `R`, and one entry per operation. Each family names its `R`. Under `preview` the result holds what is expected; afterwards, what was observed. A field marked `?` may be unknown and is then written as `unknown`, never left out. Every observed field is marked so; only what the caller gave is always present. After an uncertain submission nothing observed is known, and a zero or `not_left` would be a claim.
- **Operations:** a fixed list, carried out in order under the one authorization. An operation whose evaluation finds nothing to do is not needed.
- **Checks:** two different things. The facts listed under "Checked before authorization" are assessed up to authorization and not again after it. Before every send, the broker checks that the payload is within the authorized terms, counting what earlier operations and attempts of the intent already used (fees paid, amounts executed).
- **Movements:** a withdrawal, deposit, transfer or bridge is executed when the funds are credited at the destination, and failed when they come back. Its result has `progress?`: `not_left`, `left_source`, `credited` or `returned` (proposal). Where GoFin cannot observe the destination (agreed, OQ3): a transfer inside one venue (between its own accounts, subaccounts or portfolios, or to another account of the same organisation) is executed when the venue reports it final, because the venue is the authority for its own ledger; a withdrawal to a network GoFin cannot read is allowed, executes when the source venue reports completion with a reference, leaves `destination_reference` as `unknown`, and discloses `DestinationNotObservable` in `Terms` before authorization.
- **Authorization TTL (agreed, OQ3):** 15 minutes for ordinary execution intents; 24 hours for medium-latency multi-operation intents (`papertrade.withdraw`, CCTP `bridge.execute`); 14 days for canonical L2-to-L1 bridge withdrawals.
- **Resting orders:** an order that rests is in progress until it fills, expires or is cancelled.

### 1.8 Shared operations

| Operation | What it sends | Not needed when |
| --- | --- | --- |
| `erc20.approve` | A token approval to a spender. As a prerequisite: for the amount the intent's next operation needs, to the spender it needs. As the operation of `wallet.approve`: for exactly the amount given. | Prerequisite: the allowance already covers the amount, or the input is the native asset. `wallet.approve`: the allowance already equals the amount. |
| `erc20.reset_allowance` | An approval of zero, for tokens that refuse to change a non-zero allowance. | The token has no such rule or the allowance is zero. Listed only where today's code has the stage: the bridge. Elsewhere an approval of such a token over a non-zero allowance is refused in preparation, and the caller first sets the allowance to zero with `wallet.approve` (open question 27). |
| `permit2.approve` | A Permit2 allowance with an expiry. As a prerequisite: for the amount the next operation needs. As the operation of `wallet.permit2.approve`: for exactly the amount and expiry given. | Prerequisite: the Permit2 allowance already covers the amount. `wallet.permit2.approve`: the allowance already equals the amount and the expiry. |
| `wallet.transfer` | A native or token transfer on one network: the operation of the intent of that name. | Never. |

A prerequisite approval is skipped when enough is already allowed. A standalone approval sets what it is given: if it were skipped whenever the allowance covers the amount, lowering an allowance or revoking one would do nothing. The share approval of the Morpho exits has limits of its own (2.8).

## 2. Execution intents

### 2.1 Withdrawals

Funds leave a venue account, or an own wallet, for an address. Bounds type `MovementBounds`, shared with deposits and transfers. The **set** is `input_account`, `input_asset`, `input_amount`, `output_account`.

| Intent (today's name) | Proposed action | Required bounds | Additional bounds | Operations, in order | Notes |
| --- | --- | --- | --- | --- | --- |
| `binance.withdraw` | unchanged | set | `memo`, `min_output_amount` | `binance.withdraw` | `input_amount` is gross: the fee comes out of it. Spot wallet only. |
| `coinbase.withdraw` | unchanged | set | — | `coinbase.withdraw` | `output_account` must be an own wallet connection. The fee comes on top. Coinbase sets it and does not cap it; the terms say so. Its bounds type has no `max_venue_fee` (1.4), so a request that gives one is refused when it is decoded. |
| `kraken.create-funding-withdrawal-v1`, `kraken.withdraw-funds` | `kraken.withdraw` | set | `memo` | `kraken.withdraw` | Merged; sent through the Funding v1 request. Kraken pays out only to saved addresses. Refused when more than one saved entry matches. The fee comes on top, as the decisions log has it. |
| `hyperliquid.account.withdraw` | unchanged | set | — | `hyperliquid.account.withdraw` | USDC to an Arbitrum address only. |
| `wallet.transfer` | unchanged | set | — | `wallet.transfer` | Both accounts on one network. On Solana it creates the recipient's token account when missing. |
| `papertrade.withdraw`, `papertrade.funding_continue` | `papertrade.withdraw` | `input_account`, `input_amount`, `output_account` | — | `papertrade.withdraw_to_core`, `papertrade.send_from_core` | USDC. `output_account` must be the owner wallet on the network of the route wanted; that network picks the route. The second operation is not needed when it is HyperCore. |

- **Result:** `MovementResult`: `input_amount`, `progress?`, `output_amount?`, `fees?`, `source_reference?`, `destination_reference?`.
- **Checked before authorization:** the input account holds the amount and the fee. The venue can send the asset to the network of `output_account`, and GoFin can read that network (1.7). Where the venue limits destinations, the address is allowed there. Where the venue's fee can be capped, it is within `max_venue_fee`. The net amount is at least `min_output_amount`.
- **Dropped or derived:**
  - Derived: `walletType` (the sub-wallet of `input_account`); `accountId`, `account_id` (the connection and the asset); `address_id`, `key`, `scope` (the saved address and funding method, found from `output_account`, `input_asset` and `memo`); the destination `token`; `source_token_account`, `destination_token_account`; `route` (the network of `output_account`); `route_id` (the intent's identity).
  - Dropped: `feeMode` (authorizing terms that say "not capped" is the consent); `feeReserve`, `feeReserveUsdc` (accounting reservations); `max_amount_usdc` (repeats `input_amount`); `verificationRequirement` (replaced by the rule of 1.7: a withdrawal is executed only when credited, and one to a network GoFin cannot read is refused); `expected_address` (`output_account` is the address); `fee` (Kraken's fee-included switch: the fee always comes on top of `input_amount`).
- **Open:**
  - `travelRuleData` on `coinbase.withdraw`: Coinbase may ask for the beneficiary's details. It is neither a bound nor derivable here. Proposal: leave it out until a withdrawal is refused for lacking it.
  - The Papertrade onward operation is prepared only after the first is credited on HyperCore. The authorization has to last until then, or the human is asked again (open question 3).
  - `rebase_multiplier` on a Kraken withdrawal and `denomination` on `kraken.deposit` say whether an amount of a tokenized stock (xStocks) is in base or rebased units. They change what an amount means, so they are neither dropped nor derived. How amounts of such assets are stated is open question 9.

### 2.2 Deposits

Funds move from an own wallet to a venue account. One transfer to the venue's deposit address, executed when the venue credits it. Bounds type `MovementBounds`; the **set** is as in 2.1.

| Intent (today's name) | Required bounds | Additional bounds | Operations, in order | Notes |
| --- | --- | --- | --- | --- |
| `binance.deposit` | set | — | `wallet.transfer` | The address is read from Binance for `output_account`. EVM networks and Solana. |
| `coinbase.deposit` | set | — | `coinbase.create-deposit-address`, `wallet.transfer` | EVM networks. The first operation is the one of the intent of that name (2.16), not needed when an address exists. |
| `kraken.deposit` | set | — | `kraken.create-deposit-address`, `wallet.transfer` | As Coinbase. `max_venue_fee` bounds Kraken's deposit fee. |
| `hyperliquid.account.deposit` | `input_account`, `input_amount` | — | `wallet.transfer` | Native USDC on Arbitrum. Hyperliquid credits the account of the sending address. Today's entry calls this route legacy. |
| `papertrade.deposit` | `input_account`, `input_amount` | — | `erc20.approve`, `papertrade.deposit` | USDC. The network of `input_account` picks the route. Attestation, forwarding and the sweep are observed, not sent. |

- **Result:** `MovementResult`, as in 2.1.
- **Checked before authorization:** the wallet holds the amount and the network fee. The deposit address belongs to `output_account` and takes this asset on this network. The venue accepts deposits of it now.
- **Dropped or derived:**
  - Derived: the deposit address (`addressId`, `address`); `accountId`, `methodId`; the venue's asset code and network name for the on-chain asset; `route`; the credited account for Hyperliquid and Papertrade.
  - Dropped: `maxAmountUsdc` (repeats `input_amount`).
  - Open: `denomination` on `kraken.deposit` (2.1).

### 2.3 Transfers between own accounts

Funds move between two accounts at one venue, or between a venue's own products. Inside one venue the transfer is executed when the venue reports it final; between Kraken Spot and Kraken Futures, which are separate venues here, when the destination is credited (1.7). Bounds type `MovementBounds`; the **set** is as in 2.1.

| Intent (today's name) | Required bounds | Additional bounds | Operations, in order | Notes |
| --- | --- | --- | --- | --- |
| `binance.transfer` | set | — | `binance.transfer` | Between wallets and enrolled accounts of one Binance organisation. |
| `binance.futures.transfer` | set | — | `binance.futures.transfer` | Spot and USD-M wallets of one account. USDT only today. |
| `kraken.account-transfer` | set | — | `kraken.account-transfer` | `output_account` may be `kraken:<public account ID>` inside the organisation. |
| `kraken.wallet-transfer` | set | — | `kraken.wallet-transfer` | Spot wallet to Kraken Futures only. Kraken marks the request deprecated. |
| `krakenfutures.transfer` | set | — | `krakenfutures.transfer` | Between wallets of one futures account. |
| `krakenfutures.sub-account-transfer` | set | — | `krakenfutures.sub-account-transfer` | Between futures accounts of one organisation. |
| `krakenfutures.withdrawal` | set | — | `krakenfutures.withdrawal` | Futures wallet to the same user's Kraken Spot wallet. `output_account` is required (section 5). |
| `coinbase.move-portfolio-funds` | set | — | `coinbase.move-portfolio-funds` | Between portfolios; each portfolio is its own connection. |
| `hyperliquid.account.transfer` | set | — | `hyperliquid.account.transfer` | Spot and perp wallets, an enrolled subaccount, or `hyperliquid:<address>`. USDC only today. |

- **Result:** `MovementResult`, as in 2.1.
- **Checked before authorization:** the input account holds the amount. The venue allows a transfer between these two accounts. The asset can move between these wallets.
- **Dropped or derived:**
  - Derived: `authority` (the credential that may move funds between the two accounts); `direction`, `destination`, `subaccount_direction`, `destination_address`, `subaccount_address` (the two accounts say it); the venue's own account identifiers; `sourceCurrencyAccountId`, `targetCurrencyAccountId`; `sourceAccount`, `destinationAccount` (both sides are already named).
  - Dropped: `minimumAmount`, `maximumAmount`, `max_amount_usdc` (repeat `input_amount`).
- **Open:**
  - Two pairs have the same bounds once the accounts carry the sub-wallet: `binance.futures.transfer` with `binance.transfer`, and `krakenfutures.sub-account-transfer` with `krakenfutures.transfer`. They are kept apart here; merging them is open question 16.

### 2.4 Swaps

One asset for another on one network, at the current price. Bounds type `SwapBounds`, as in the intents library. The **set** is `input_account`, `input_asset`, `input_amount`, `output_asset`, `output_account`. Each row lists only the protections that intent has today. The **EVM protections** are `min_output_amount`, `max_slippage_bps`, `max_price_impact_bps`, `deadline`, `max_input_amount`. `all` is allowed on the four EVM rows and on no other.

| Intent (today's name) | Required bounds | Additional bounds | Operations, in order | Notes |
| --- | --- | --- | --- | --- |
| `uniswap.swap` | set | EVM protections, `route` | `erc20.approve`, `permit2.approve`, `uniswap.swap` | `route` is `auto`, `amm` or `uniswapx`. A UniswapX order is executed when it is filled. Which approvals apply is a proposal. |
| `sushi.swap` | set | EVM protections, `fee_tier` | `erc20.approve`, `sushi.swap` | One v3 pool. |
| `pancakeswap.swap` | set | EVM protections, `fee_tier` | `erc20.approve`, `pancakeswap.swap` | One v3 pool. |
| `ramses.swap` | set | EVM protections, `tick_spacing`, `max_pool_fee_ppm` | `erc20.approve`, `ramses.swap` | `tick_spacing` is required today. Proposal: without it GoFin takes the best-quoting reviewed pool. |
| `jupiter.swap` | set, with `output_account` (= `input_account`) | `min_output_amount`, `max_slippage_bps`, `max_platform_fee_bps` | `jupiter.swap` | Jupiter builds the transaction. |
| `meteora.swap` | set, with `output_account` (= `input_account`) | `min_output_amount`, `max_slippage_bps`, `pool` | `meteora.swap` | `pool` is required today; same proposal as Ramses. |

- **Result:** `SwapResult`: `input_amount`, `output_amount?`, `fees?`.
- **Checked before authorization:** the input account holds the amount. The quoted output is at least `min_output_amount`, given or derived from the quote and `max_slippage_bps`. Where the row has `max_price_impact_bps`, the price impact is within it. Both tokens and the pool are verified. The swap simulates, after the approvals where the chain allows it.
- **Dropped or derived:**
  - Not carried over: `swap.execute` (a duplicate of the four EVM swaps with a DEX the agent nominates, from the plan model; a swap that is not tied to one venue is the backlog item "venue-agnostic actions"). Its `allowed_dexes`, `dex` and `v4_pool_key` go with it.
  - Renamed: `route_preference` is `route`; `maximum_platform_fee_bps` is `max_platform_fee_bps`.
  - Derived: the pool, when no selection is given; token accounts.
  - Not added: `max_price_impact_bps`, `deadline` and `all` on `jupiter.swap` and `meteora.swap`, which do not have them today.
  - Dropped: the fields of Meteora's shared input type that a swap does not use (`bin_lower`, `bin_upper`, `liquidity_distribution`, `position`, `remove_share_bps`, the token A and B fields).
- **Open:**
  - `swap.execute` is today's only way to name an exact Uniswap v4 pool key. That goes with it.
  - If GoFin cannot choose a Ramses or Meteora pool without new routing code, `tick_spacing` and `pool` become required bounds of those two intents.

### 2.5 Exchange orders

A spot order on an exchange or an on-chain order book: give up to `input_amount` of one asset for another. Bounds type `OrderBounds`.

- The **order set** is `input_account`, `order_type`, `input_asset`, `input_amount`, `output_asset`, `output_account` (= `input_account`), where `order_type` is a tagged enum (`Market` vs `Limit { output_amount }`, agreed, OQ28).
- The **fixed set** is the order set without `order_type`, for an action that fixes the order type (1.4). A row whose action is always `limit` adds `output_amount`.
- With `limit`, `output_amount` ÷ `input_amount` is the worst acceptable rate before trading fees. GoFin converts the rate to the venue's own price convention for the side of the order, and rounds so that the bound still holds.
- Sizing (proposal): where a venue sizes an order in the asset received (a market buy on a base-sized venue, a market long, a reduction of a short, Jupiter Perps in USD), GoFin converts `input_amount` at the current price during preparation, and the terms show the size it will send (open question 2).

| Intent (today's name) | Proposed action | Required bounds | Additional bounds | Operations, in order | Notes |
| --- | --- | --- | --- | --- | --- |
| `binance.spot.order-place`, `binance.spot-order` | `binance.order` | order set | `time_in_force`, `post_only`, `min_output_amount`, `max_input_amount` | `binance.order` | `market`, `limit`. Spot wallet. `all` allowed. |
| `coinbase.create-order` | unchanged | order set | `time_in_force`, `expires_at`, `min_output_amount` | `coinbase.create-order` | `market`, `limit`. |
| `coinbase.convert` | unchanged | fixed set | `min_output_amount` | `coinbase.convert` | Always `market`. Coinbase's quote is taken in preparation and the one request commits it. |
| `coinbaseexchange.create-order` | unchanged | order set | `time_in_force`, `post_only`, `min_output_amount` | `coinbaseexchange.create-order` | `limit` only today. |
| `coinbaseinternational.create-order` | unchanged | order set | `time_in_force`, `post_only`, `min_output_amount` | `coinbaseinternational.create-order` | `limit` only today. |
| `kraken.add-order` | unchanged | order set | `time_in_force`, `expires_at`, `post_only`, `deadline`, `min_output_amount` | `kraken.add-order` | `market`, `limit`. |
| `hyperliquid.orders.place` (spot) | `hyperliquid.spot.order` | order set | `time_in_force`, `post_only`, `max_notional`, `min_price`, `max_price` | `hyperliquid.spot.order` | Split from `hyperliquid.orders.place` (agreed, OQ28). `/spot` account; `market`, `limit`; no `position_effect`. |
| `jupiter.limit.create` | unchanged | fixed set, `output_amount` | `expires_at` | `jupiter.limit.create` | Always `limit`. The input moves to escrow and keepers fill it. |

`min_output_amount` is the least received after fees (today's `minimumReceive` and `minReceiveAmount`). On a `limit` order it stands beside the rate, which is before fees. The two Coinbase rows marked "`limit` only today" keep `order_type` as a bound: their action does not fix the type.

- **Result:** `OrderResult`: `input_amount?` (given so far), `output_amount?` (received so far), `average_rate?`, `fees?`.
- **Checked before authorization:** the account holds the input amount. The venue trades the two assets against each other. The amounts meet the venue's size and price steps, rounded in the caller's favour. Where `min_output_amount` is given or derived, the book gives at least that after fees. The estimated fee is within `max_venue_fee`.
- **Dropped or derived:**
  - Not carried over: `kraken.add-order-batch` (not an intent: a batch is one way the broker may send an order; the caller's contract has no batch).
  - Derived: the base quantity and the limit price, from the two amounts.
  - Dropped: `maximumSpend` (repeats `input_amount`); `orderConfiguration` (replaced by `order_type` and the bounds); the futures fields in Binance's shared order schema (`leverage`, `margin_type`, `reduce_only`); Kraken's spot margin fields (`leverage`, `reduce_only`), `close[ordertype]`, `close[price]`, `close[price2]`, `price2`, `trigger`.
  - Deferred (intent model section 10): stop, take-profit, trailing and other trigger order types on Coinbase and Kraken; Kraken's `settle-position`.
- **Open:**
  - Iceberg orders (`displayvol` on Kraken) are dropped here. The intent model calls them a `limit` variant; say if `display_amount` should be an additional bound.
  - `coinbaseinternational.create-order` can name a perpetual instrument. It stays here as in the intent model; a perpetual would need `position_effect`.

### 2.6 Perpetuals

An order on a perpetual market, or a change of the margin behind a position. Two bounds types.

- `PerpOrderBounds`. The **order set** is the one of 2.5 plus `position_effect` (`increase` or `reduce`). The **fixed set** is the one of 2.5, with neither `order_type` nor `position_effect`, for an action that fixes both. A long gives quote and gets perp size; a short gives perp size and gets quote; a reduction mirrors that. `input_amount` bounds the notional; the sizing rule of 2.5 applies. `margin` (an asset and the most that may leave the wallet) is required where the venue takes margin per position from a wallet.
- `MarginBounds`. The **margin set** is `input_account`, `position`, `input_asset`, `input_amount`.

| Intent (today's name) | Proposed action | Required bounds | Additional bounds | Operations, in order | Notes |
| --- | --- | --- | --- | --- | --- |
| `binance.futures.order-place` | unchanged | order set | `time_in_force`, `max_input_amount`, `leverage`, `margin_mode` | `binance.futures.order-place` | `limit` only today, `ioc` or `fok`. USD-M wallet. `all` allowed. `leverage` and `margin_mode` are expected values: the order is refused when the account's differ, and neither is changed. |
| `hyperliquid.orders.place` (perp) | `hyperliquid.perp.order` | order set | `time_in_force`, `post_only`, `max_notional`, `min_price`, `max_price` | `hyperliquid.perp.order` | Split from `hyperliquid.orders.place` (agreed, OQ28). `/perp` account; `market`, `limit`. `max_notional` is in USDC and the price band in the market's price: neither follows from the order's amounts. |
| `krakenfutures.send-order` | unchanged | order set | `time_in_force`, `post_only`, `deadline` | `krakenfutures.send-order` | `market`, `limit`. |
| `jupiter.perps.increase_market` | unchanged | fixed set, `margin` | `max_slippage_bps` | `jupiter.perps.increase_market` | Always `market`, `increase`. A keeper executes the request later. |
| `jupiter.perps.limit.create` | unchanged | fixed set, `output_amount`, `margin`, `trigger_direction` | — | `jupiter.perps.limit.create` | Always `limit`, `increase`. The rate is the trigger price. `trigger_direction` is `above` or `below`, required as today; its name is a proposal. |
| `jupiter.perps.decrease_market` | unchanged | fixed set, `position` | `min_output_amount`, `max_slippage_bps` | `jupiter.perps.decrease_market` | Always `market`, `reduce`. `input_asset` is the perp market on either side; `output_asset` is the token paid out. `position` is required, as today: it says which position, and so which side, is reduced. |
| `papertrade.open` | unchanged | `input_account`, `input_asset`, `output_asset`, `output_account` (= `input_account`), `margin`, `leverage` | — | `papertrade.open` | Always `market`, `increase`. No `input_amount`: the notional is `margin` × `leverage`, shown in the terms. `leverage` is a whole number the venue accepts. |
| `papertrade.close` | unchanged | `input_account`, `positions` | — | `papertrade.close` | Always `market`, `reduce`. Closes whole positions, one or more (proposal). |
| `jupiter.perps.collateral.add` | unchanged | margin set | `max_slippage_bps` | `jupiter.perps.collateral.add` | Notional unchanged. From intent model 9.1, not yet agreed. |
| `jupiter.perps.collateral.remove` | unchanged | margin set, `output_asset`, `output_account` (= `input_account`) | `min_output_amount`, `max_slippage_bps` | `jupiter.perps.collateral.remove` | `input_asset` is USD, the venue's unit. From 9.1. |
| `hyperliquid.account.add_margin` | unchanged | margin set | — | `hyperliquid.account.add_margin` | Isolated positions. `position` is `hyperliquid-perp:<market>`. From 9.1. |
| `hyperliquid.account.reduce_margin` | unchanged | margin set, `output_account` (= `input_account`) | — | `hyperliquid.account.reduce_margin` | As above. From 9.1. |

`binance.futures.order-place` accepts only `limit` today, as the two Coinbase rows of 2.5 do, and keeps `order_type` as a bound. Today an absent `leverage` on it means 1 and an absent `margin_type` isolated. On `hyperliquid.orders.place`, a `market` buy requires `max_price` today and a `market` sell `min_price`. `papertrade.open` has no `input_amount`, so the sizing rule converts nothing there.

- **Result:** `PerpOrderResult`: `input_amount?`, `output_amount?`, `average_rate?`, `fees?`, `margin_amount?`, `position?`. `MarginResult`: `input_amount`, `output_amount?`, `fees?`.
- **Checked before authorization:** the market exists and trades. The margin the order needs is available. A `reduce` has a position on that side at least as large, so it can never open or flip one. The amounts meet the venue's steps. The price is within `max_slippage_bps` of the venue's reference price, or within `min_price` and `max_price`. The order's notional is within `max_notional`. The account's leverage and margin mode are read and shown in the terms, and equal `leverage` and `margin_mode` where those are given.
- **Dropped or derived:**
  - Not carried over: `hyperliquid.orders.batch`, `krakenfutures.send-batch-order` (not intents: a batch is one way the broker may send an order; the second can also edit and cancel, which 2.14 and 2.15 cover).
  - Deferred (intent model section 10): `hyperliquid.orders.twap` (TWAP orders); `jupiter.perps.tpsl.create` (take-profit and stop-loss); the trigger order types of the Hyperliquid and Kraken Futures order intents (`trigger_*`, `grouping`, `stopPrice`, `triggerSignal`, `trailingStop*`, `limitPriceOffset*`).
  - Derived: `reduce_only`, `reduceOnly` (from `position_effect`, or fixed by the action); `dex` on Hyperliquid (a market on a named DEX carries the DEX in its asset; proposal); the position's `market` and `side` on Jupiter; `is_long` on Papertrade (from the two assets); the notional of `papertrade.open` (`margin` × `leverage`).
  - Renamed: `funding_token` with `collateral_amount_atoms`, and Papertrade's `margin`, are `margin`; `position_ids` is `positions`; `collateral_usd_atoms` is `input_amount`; `receive_token` and `minimum_receive_atoms` are `output_asset` and `min_output_amount`; `trigger_above_threshold` is `trigger_direction`; `max_notional_usdc` on a Hyperliquid order is `max_notional`; `margin_type` on a Binance order is `margin_mode`.
  - Dropped: `max_amount_usdc` on the Hyperliquid margin intents (repeats `input_amount`); `trigger_price_usd_atoms` on a limit request (the rate); `instrument_id` (the perp asset); `amendments`, `batchOrder`.
- **Open:**
  - On `jupiter.perps.decrease_market`, `output_asset` is the token paid out, so the two assets no longer give the side of the position; it comes from `position`, which is why that bound is required.
  - `builder_fee` on a Hyperliquid order is left out until builder-fee approval is audited (2.16).

### 2.7 Lending

Supply to, withdraw from, borrow from or repay a lending market. Bounds type `LendingBounds`. The **set** is `input_account`, `position`, `input_asset`, `input_amount`; `input_asset` names the reserve. The **risk bounds** are `min_health_factor`, `max_debt_to_collateral_bps`, `max_debt_usd`: checked on the position as it would be afterwards.

| Intent (today's name) | Required bounds | Additional bounds | Operations, in order | Notes |
| --- | --- | --- | --- | --- |
| `aave.supply` | set | — | `erc20.approve`, `aave.supply` | `position` is `aave:<pool>`. |
| `aave.withdraw` | set, `output_account` | `min_health_factor`, `max_input_amount` | `aave.withdraw` | `all` allowed. |
| `aave.borrow` | set, `output_account` | risk bounds | `aave.borrow` | `output_account` must equal `input_account` today. `min_health_factor` is required today. |
| `aave.repay` | set | `max_input_amount` | `erc20.approve`, `aave.repay` | `all` allowed. |
| `aave.collateral` | `input_account`, `position`, `input_asset`, `enabled` | `min_health_factor` | `aave.collateral` | Turns a reserve's use as collateral on or off. |
| `kamino.lending.supply` | set | `market` (proposal) | `kamino.lending.supply` | `position` is `kamino-lend:<obligation>`. `market` is needed for a first supply: the obligation does not exist yet, so the market cannot be read from it. |
| `kamino.lending.withdraw` | set, `output_account` (= `input_account`) | risk bounds, `min_output_amount`, `max_input_amount` (proposal) | `kamino.lending.withdraw` | `all` allowed, with no cap today. The amount is in the underlying asset. The risk bounds are required today. |
| `kamino.lending.borrow` | set, `output_account` (= `input_account`) | risk bounds, `max_debt_increase` | `kamino.lending.borrow` | The risk bounds are required today. `max_debt_increase` is an amount of `input_asset`; when absent it is `input_amount`. |
| `kamino.lending.repay` | set | `max_input_amount` | `kamino.lending.repay` | `all` allowed. |

- **Result:** `LendingResult`: `input_amount`, `output_amount?`, `health_factor?`, `fees?`.
- **Checked before authorization:** the position is the market named and its deployment is the pinned one. The reserve accepts the action now. The wallet holds what it supplies or repays; the market has the liquidity to pay out. The projected position meets every risk bound given. The transaction simulates.
- **Dropped or derived:**
  - Derived: Kamino's `market` (from the obligation, once it exists) and `reserve` (from the market and the asset); `collateral_atoms` (from the underlying amount); the obligation's token accounts.
  - Renamed: `risk_limits` is the three risk bounds; `maximum_debt_increase_atoms` is `max_debt_increase`.
  - Dropped: nothing particular to the family.
  - A risk bound is enforced when it is given. When it is absent, GoFin enforces none and shows the projected health factor in the terms, as the intent model has it (2.2): a health factor is a preference of the human, and GoFin has nothing to derive one from. Today's input requires one on `aave.borrow`, `kamino.lending.borrow` and `kamino.lending.withdraw`; whether they stay required there is part of open question 1.

### 2.8 Vaults and yield

Put an asset into a vault or an earn product, or take it out. Bounds type `VaultBounds`. The **set** is `input_account`, `position`, `input_asset`, `input_amount`. An exit by shares gives the share token as `input_asset`.

| Intent (today's name) | Required bounds | Additional bounds | Operations, in order | Notes |
| --- | --- | --- | --- | --- |
| `kamino.deposit` | set | `min_output_amount`, `stake` | `kamino.deposit` | `position` is `kamino:<vault>`. Two input pairs for a liquidity vault. `stake` also stakes the shares in the vault's farm. |
| `kamino.withdraw` | set, `output_account` (= `input_account`) | `max_input_amount` (proposal) | `kamino.withdraw` | Shares in, underlying out. `all` allowed, with no cap today. Staked shares are unstaked first. |
| `morpho.deposit` | set | `min_output_amount`, `deadline` | `erc20.approve`, `morpho.deposit` | `position` is `morpho:<vault>`. `min_output_amount` is in shares. |
| `morpho.withdraw` | set, `output_account` (= `input_account`) | `max_shares`, `deadline` | `erc20.approve`, `morpho.withdraw` | Underlying amount out. `max_shares` is the most shares burned. The approval is of the vault's share token. |
| `morpho.redeem` | set, `output_account` (= `input_account`) | `max_input_amount`, `deadline` | `erc20.approve`, `morpho.redeem` | Shares in. `all` allowed. The approval is of the vault's share token. The proceeds have no guaranteed minimum; the terms say so. |
| `hyperliquid.vault.deposit` | set | — | `hyperliquid.vault.deposit` | `position` is `hyperliquid-vault:<vault>`. USDC. From intent model 9.1, not yet agreed. |
| `hyperliquid.vault.withdraw` | set, `output_account` (= `input_account`) | — | `hyperliquid.vault.withdraw` | Lock-up periods are the venue's. From 9.1. |
| `kraken.allocate-strategy` | set | — | `kraken.allocate-strategy` | `position` is `kraken-earn:<strategy>`. From 9.1. |
| `kraken.deallocate-strategy` | set, `output_account` (= `input_account`) | — | `kraken.deallocate-strategy` | Unbonding periods are the venue's. From 9.1. |
| `papertrade.stake` | `input_account`, `input_amount` | — | `papertrade.stake` | PAPER, from the owner wallet. From 9.1. |
| `papertrade.unstake` | `input_account`, `input_amount`, `output_account` (= `input_account`) | — | `papertrade.unstake` | From 9.1. |

The Morpho exits go through the reviewed spender (`VaultBundlesV1`), which takes the vault's share token from the wallet. So their first operation approves that token to it. The allowance must be finite, cover the shares the exit burns and not exceed the most it may burn. For `morpho.redeem` GoFin approves the shares given. For `morpho.withdraw`, where `input_amount` is in the underlying asset, it approves `max_shares`: the value given, or the previewed shares with a margin GoFin derives (open question 1). Approving exactly the previewed shares would make the withdrawal fail whenever the share price moved in between, with the approval already used. The approval is not needed when the allowance is already within those limits. Today the caller sends it beforehand with `wallet.approve`.

- **Result:** `VaultResult`: `input_amount`, `output_amount?`, `fees?`.
- **Checked before authorization:** the vault is the one named and is one GoFin supports. The account holds the input. The shares minted, or the shares burned, are within the bound given. For a Morpho exit, the share allowance the approval leaves is within its limits. The vault can pay out now; a lock-up or unbonding period is shown in the terms.
- **Dropped or derived:**
  - Renamed: Kamino's `amounts` are the input pairs.
  - Derived: `share_mint`, `family` (from the vault); whether to unstake before a Kamino withdrawal; the asset of a Kraken earn strategy (`input_asset` is checked against it).
  - Dropped: `accept_prevailing_value` (authorizing terms that say "no guaranteed minimum" is the consent); `max_amount_usdc` (repeats `input_amount`).

### 2.9 Liquidity

Open, fund, reduce or close a liquidity position, or convert into and out of a pool token. `LiquidityBounds` for positions; the pool-token intents use `SwapBounds` from 2.4.

| Intent (today's name) | Proposed action | Required bounds | Additional bounds | Operations, in order | Notes |
| --- | --- | --- | --- | --- | --- |
| `meteora.position.open` (DLMM) | `meteora.dlmm.position.open` | `input_account`, `position`, two input pairs, `bin_lower`, `bin_upper` | `liquidity_distribution`, `max_slippage_bps` | `meteora.dlmm.position.open` | Split from `meteora.position.open` (agreed, OQ28). `position` is `meteora:<pool>`. |
| `meteora.position.open` (DAMM v2) | `meteora.damm.position.open` | `input_account`, `position`, two input pairs | `max_slippage_bps` | `meteora.damm.position.open` | Split from `meteora.position.open` (agreed, OQ28). `position` is `meteora:<pool>`. Takes no bin range or distribution. |
| `meteora.position.add` | unchanged | `input_account`, `position`, two input pairs | `liquidity_distribution`, `max_slippage_bps` | `meteora.position.add` | `position` is `meteora:<position>`. The range is the position's and is checked. |
| `meteora.position.remove` | unchanged | `input_account`, `position`, `remove_share_bps`, `output_account` (= `input_account`) | `min_output_amount`, `max_slippage_bps` | `meteora.position.remove` | `min_output_amount` is one amount per token. |
| `meteora.position.close` | unchanged | `input_account`, `position`, `output_account` (= `input_account`) | `min_output_amount`, `max_slippage_bps` | `meteora.position.close` | Removes what is left and returns the rent. |
| `jupiter.jlp.mint` | unchanged | swap set, with `output_account` (= `input_account`) | `min_output_amount` | `jupiter.jlp.mint` | `output_asset` is JLP. |
| `jupiter.jlp.burn` | unchanged | swap set, with `output_account` (= `input_account`) | `min_output_amount` | `jupiter.jlp.burn` | `input_asset` is JLP. |

`liquidity_distribution` says how the two amounts are spread over the bins of the range: a share of each token per bin. A DLMM pool requires it today. Proposal: without it GoFin spreads each amount evenly over the bins it can go to and shows the distribution in the terms. A DAMM v2 pool takes none.

- **Result:** `LiquidityResult`: the amounts given `?` and received `?` per token, `position?`, `fees?`. The pool-token intents return `SwapResult`.
- **Checked before authorization:** the pool or position is the one named and belongs to the account. The wallet holds both inputs. The amounts received are at least the minimums, given or derived from `max_slippage_bps`. The transaction fits in one and simulates.
- **Dropped or derived:**
  - Renamed: `token_a_atoms` and `token_b_atoms` with their mints are the two input pairs; `minimum_token_a_atoms` and `minimum_token_b_atoms` are `min_output_amount`.
  - Derived: `pool` (from an existing position); `token_a_mint`, `token_b_mint` on remove and close (the position's); `family`.
  - Dropped: the swap fields of Meteora's shared input type (`amount_atoms`, `input_mint`, `output_mint`, `minimum_output_atoms`).
  - Deferred (intent model section 10): removing liquidity from chosen bins of a DLMM position.

### 2.10 Claims

Collect rewards or fees. A claim only credits the claiming account. Bounds type `ClaimBounds`: `input_account`. The operation is not needed when nothing is claimable.

| Intent (today's name) | Required bounds | Additional bounds | Operations, in order | Notes |
| --- | --- | --- | --- | --- |
| `morpho.rewards.claim` | `input_account` | `reward_assets` | `morpho.rewards.claim` | Without `reward_assets`, everything claimable. Today the token list is required. |
| `papertrade.claim` | `input_account` | — | `papertrade.claim` |  |
| `meteora.position.collect` | `input_account`, `position` | — | `meteora.position.collect` | Fees and rewards of one position. |

- **Result:** `ClaimResult`: the amounts credited per asset `?`, `fees?`.
- **Checked before authorization:** what is claimable now, and that it is credited to the claiming account.
- **Dropped or derived:**
  - Renamed: `tokens` is `reward_assets`.
  - Derived: Merkl proofs; Meteora's `pool` and both token mints (from the position).
  - Dropped: the fields of Meteora's shared input type a claim does not use, including `maximum_slippage_bps`.

### 2.11 Token approvals

Let a spender take a token from an own wallet. The intents that need an approval send it themselves (1.8); these stay for other uses, lowering an allowance and revoking one among them. Bounds type `ApprovalBounds`: `input_account`, `input_asset`, `input_amount`, `spender`. The intent model has not discussed this family; all of it is a proposal.

| Intent (today's name) | Required bounds | Additional bounds | Operations, in order | Notes |
| --- | --- | --- | --- | --- |
| `wallet.approve` | the four above | — | `erc20.approve` | Sets the allowance to exactly `input_amount`. Finite amounts only; zero revokes. EVM. |
| `wallet.permit2.approve` | the four above | `expires_at` | `permit2.approve` | Sets the Permit2 allowance to exactly `input_amount` and `expires_at`. The expiry is required today. |

- **Result:** `ApprovalResult`: `allowance?`, `fees?`.
- **Not needed:** only when the allowance already equals `input_amount`, and for Permit2 the expiry too. An allowance that merely covers the amount is still changed (1.8).
- **Checked before authorization:** the token contract is verified. The amount is finite. The spender is shown in full in the terms.
- **Dropped or derived:** nothing particular to the family.

### 2.12 Wrap and unwrap

Turn a network's native asset into its wrapped token and back. Bounds type `WrapBounds`: `input_account`, `input_amount`. The intent model has not discussed this family; all of it is a proposal.

| Intent (today's name) | Required bounds | Additional bounds | Operations, in order | Notes |
| --- | --- | --- | --- | --- |
| `wallet.wrap` | `input_account`, `input_amount` | — | `wallet.wrap` | EVM and Solana. On Solana it creates the wrapped-SOL account when missing. |
| `wallet.unwrap` | `input_account`, `input_amount` | `max_input_amount` | `wallet.unwrap` | `all` allowed on EVM. |

- **Result:** `WrapResult`: `input_amount`, `output_amount?`, `fees?`.
- **Checked before authorization:** the wallet holds the amount and the network fee.
- **Dropped or derived:**
  - Derived: `token_account` (the wallet's wrapped-SOL account).

### 2.13 Bridges

Move an asset from one network to another through a bridge. Bounds type `BridgeBounds`. Required: `input_account`, `input_asset`, `input_amount`, `output_asset`, `output_account`. The intent model has not discussed this family beyond naming it compound; the bounds are a proposal.

| Intent (today's name) | Required bounds | Additional bounds | Operations, in order | Notes |
| --- | --- | --- | --- | --- |
| `bridge.execute` | the five above | `provider` (proposal), `min_output_amount`, `cctp_mode` | `erc20.reset_allowance`, `erc20.approve`, `bridge.deposit`, `bridge.prove`, `bridge.finalize`, `bridge.mint` | `provider` is `relay`, `arbitrum_canonical`, `base_canonical` or `cctp`; one is required today. Without it GoFin takes the best quote. The terms show the provider chosen and how long the route is expected to take. EVM source only. |

- **Destination operations:** `bridge.prove`, `bridge.finalize` and `bridge.mint` are sent on the destination network. When the route needs one of them, `output_account` must be an own connection that can sign there. What that operation needs on the destination is checked before the source operation is sent: for a CCTP mint to Solana, an existing token account and SOL for the fee.
- **Network fee:** `max_network_fee` is a list with one amount per network (1.5).

- **Result:** `BridgeResult`: `input_amount`, `provider`, `progress?`, `output_amount?`, `fees?`, `source_reference?`, `destination_reference?`.
- **Checked before authorization:** the provider has a route for these assets and networks. The quoted output is at least `min_output_amount` and the fees are within `max_venue_fee`. The wallet holds the input. A refund would return to `input_account` in the input asset. The destination prerequisites above are met.
- **Dropped or derived:**
  - Not carried over: `bridge.transfer` (the same bridge run stage by stage; a duplicate).
  - Renamed: the fields of today's `intent` and `bounds` objects are the flat bounds above; `cctp.transferMode` is `cctp_mode` (`standard` or `fast`).
  - Derived: which operations the chosen provider needs (the others are not needed); `refundTo`, `allowedRefundAssets` (a refund returns to `input_account`); `maximum_source_debit` (the input plus the fees); `latest_protocol_deadline`.
  - Dropped: the amount intervals (`intent.amount`, `bounds.input`; the minimum must equal the maximum today); `actionDeadline`, `authorization_seconds` (the authorization's own expiry); `allowedProviders` as a list (one provider, or none); the minimum output-to-input ratio (replaced by `min_output_amount`); `stepId`, `stepKind`, `transferId`.
- **Open:**
  - The list is fixed, but the later operations wait on earlier results for a long time: a Base canonical withdrawal is proven and finalized days after it starts, and a CCTP mint waits for an attestation. The authorization has to last that long, or the human is asked again on `continue` (open question 3).
  - A later operation is built from an earlier one's result (a proof, an attestation), so before the first send GoFin can check only its prerequisites. Which routes it can prepare end to end is open question 5.
  - Going by the schemas, a Solana source can only be bridged through `bridge.transfer` today. That is lost with it (open question 24).

### 2.14 Cancels

Cancel open orders. Bounds type `CancelBounds`. The **cancel set** is `input_account`, `orders`: one or more orders, each named by its reference at the venue, with its `market` where the venue's cancel needs one, or by the identity of the intent that placed it. The intent model has not discussed this family; all of it is a proposal.

The market of an order GoFin placed comes from the stored intent that placed it. An order GoFin did not place carries its own `market` in the list on the venues whose cancel needs one today: Binance and Hyperliquid. It is the venue's market identifier, as in the reads. One list can therefore name orders of several markets, as Hyperliquid's batch cancel does today. Each row says whether the cancel reaches orders GoFin did not place.

| Intent (today's name) | Proposed action | Required bounds | Additional bounds | Operations, in order | Notes |
| --- | --- | --- | --- | --- | --- |
| `binance.spot.order-cancel` | unchanged | cancel set | — | `binance.spot.order-cancel` | One order. Today only orders GoFin placed; here any open order of the account. |
| `binance.futures.order-cancel` | unchanged | cancel set | — | `binance.futures.order-cancel` | One order. As above. |
| `coinbase.cancel-order`, `coinbase.cancel-orders` | `coinbase.cancel` | cancel set | — | `coinbase.cancel` | Several orders in one request. Only orders GoFin placed, as today. |
| `coinbaseexchange.cancel-order` | unchanged | cancel set | — | `coinbaseexchange.cancel-order` | One order. Only orders GoFin placed, as today. |
| `coinbaseinternational.cancel-order` | unchanged | cancel set | — | `coinbaseinternational.cancel-order` | One order. Only orders GoFin placed, as today. |
| `hyperliquid.orders.cancel`, `hyperliquid.orders.cancel_batch` | `hyperliquid.cancel` | cancel set | — | `hyperliquid.cancel` | Several orders in one request. Any open order, as today. |
| `kraken.cancel-order`, `kraken.cancel-order-batch` | `kraken.cancel` | cancel set | — | `kraken.cancel` | Several orders in one request. Any open order, as today. |
| `kraken.cancel-all-orders` | unchanged | `input_account` | — | `kraken.cancel-all-orders` | Every open order of the account. |
| `krakenfutures.cancel-order` | unchanged | cancel set | — | `krakenfutures.cancel-order` | One order. Any open order, as today. |
| `krakenfutures.cancel-all-orders` | unchanged | `input_account` | `market` | `krakenfutures.cancel-all-orders` | Every open order, or those of one market. |
| `jupiter.limit.cancel` | unchanged | cancel set | — | `jupiter.limit.cancel` | One order: the Trigger order account. Its escrow returns. Any order of the wallet, as today. |
| `jupiter.perps.limit.cancel` | unchanged | cancel set | — | `jupiter.perps.limit.cancel` | One order: the request account. Only requests GoFin placed, as today. |
| `papertrade.cancel` | unchanged | cancel set | — | `papertrade.cancel` | One entry in `orders`: a pending Papertrade request, named by the identity of the intent that made it. `input_account` is the one Papertrade account. Any pending request, as today. |

- **Result:** `CancelResult`: per order, its state afterwards `?` and the unfilled amount released `?`; `fees?`.
- **Checked before authorization:** each order exists, is open and belongs to the account. An order that is already final makes the operation not needed.
- **Dropped or derived:**
  - Not carried over: `kraken.cancel-withdrawal` (Kraken marks the request deprecated and it cancels a withdrawal, not an order; proposal).
  - Deferred with what they cancel: `hyperliquid.orders.twap_cancel`, `jupiter.perps.tpsl.cancel`.
  - Renamed: `order_id`, `orderId`, `venueOrderId`, `txid`, `orders`, `order_key`, `request` and `intent_id` are `orders`; `symbol` on a Binance or Hyperliquid cancel is `market`.
  - Derived: the market of each order GoFin placed (`symbol`, `productId`, `instrument`), from the stored intent; the client order identifier; the intent that placed the order, whose outcome then shows it cancelled.
  - Dropped: `processBefore` on a Kraken Futures cancel; `cl_ord_ids`.
- **Open:**
  - A list of orders keeps one authorization for several cancels on the venues that have a batch request. The alternative is one cancel intent per order (open question 6).
  - Whether a cancel should reach orders GoFin did not place on every venue is open question 7. For `coinbase.cancel` today's limit is read from the catalog text, not traced in the code.

### 2.15 Edits

Change the terms of an open limit order. Bounds type `EditBounds`. The **edit set** is `input_account`, `order`, `input_amount`, `output_amount`. `order` is named as an order is in 2.14, and its market is found the same way. The intent model has not discussed this family; all of it is a proposal.

The two amounts are those of the whole order restated, including what has already filled, and are read as in 2.5. GoFin derives the new price and size from them. A venue that takes the remaining size gets it derived; on Kraken Futures GoFin sends the mode that means the whole order explicitly. On a venue that can change only the price, an edit that would change the order's size is refused.

| Intent (today's name) | Proposed action | Required bounds | Additional bounds | Operations, in order | Notes |
| --- | --- | --- | --- | --- | --- |
| `coinbase.edit-order` | unchanged | edit set | — | `coinbase.edit-order` | Price only: the base size must stay the same. |
| `coinbaseinternational.edit-order` | unchanged | edit set | — | `coinbaseinternational.edit-order` | Price only. |
| `hyperliquid.orders.edit` | unchanged | edit set | `max_notional`, `market` | `hyperliquid.orders.edit` | Price and size. `market` for an order GoFin did not place, as in 2.14. |
| `kraken.amend-order`, `kraken.edit-order` | `kraken.edit` | edit set | `post_only`, `deadline` | `kraken.edit` | Merged; sent as an amend, which keeps the order's identity. |
| `krakenfutures.edit-order-spring` | unchanged | edit set | `deadline` | `krakenfutures.edit-order-spring` | Price and size. Sent with the size mode that means the whole order. |
| `jupiter.perps.limit.update` | unchanged | edit set | — | `jupiter.perps.limit.update` | Trigger price only. |

- **Result:** `EditResult`: `order?` (its reference afterwards), `input_amount`, `output_amount`, `fees?`.
- **Checked before authorization:** the order exists, is open and belongs to the account. The new amounts meet the venue's steps. The account covers an increase.
- **Dropped or derived:**
  - Not carried over: `hyperliquid.orders.edit_batch` (not an intent: one way to send edits; an edit names one order).
  - Deferred with what it edits: `jupiter.perps.tpsl.update`.
  - Renamed: `order_id`, `orderId`, `venueOrderId`, `txid` and `request` are `order`; `max_notional_usdc` on a Hyperliquid edit is `max_notional`; `symbol` on it is `market`.
  - Derived: `newPrice`, `trigger_price_usd_atoms`, `order_qty` (from the two amounts); `qtyMode` (GoFin sends the mode that means the whole order); the order's market.
  - Dropped: `display_qty`, `displayvol`, `stopPrice`, `trigger_price`, `trailingStop*`, `price2` (order shapes that are deferred or dropped in 2.5 and 2.6).
- **Open:**
  - The intent model asked whether a price-only edit differs from one that raises the size. Here every edit is authorized as a new intent, so both are covered by that authorization.
  - After an edit, which intent's outcome follows the order? The edit's result has no fills, and the terms of the intent that placed the order no longer describe it (open question 8).

### 2.16 Account settings and safety switches

Change how an account trades, arm a safety switch, or prepare an address. Each intent has its own small bounds type. The rows marked "human-only today" run through sudo today and become execution intents by the level 2 decision. `market` is a perpetual market written as its asset (1.3). `intent` is the identity of the intent whose transfer may still execute; the name is a proposal.

| Intent (today's name) | Proposed action | Required bounds | Additional bounds | Operations, in order | Notes |
| --- | --- | --- | --- | --- | --- |
| `binance.futures.leverage-set` | unchanged | `input_account`, `market`, `leverage` | — | `binance.futures.leverage-set` |  |
| `binance.futures.margin-type-set` | unchanged | `input_account`, `market`, `margin_mode` | — | `binance.futures.margin-type-set` | `cross` or `isolated`. |
| `hyperliquid.account.set_leverage` | unchanged | `input_account`, `market`, `leverage` | `margin_mode` | `hyperliquid.account.set_leverage` |  |
| `krakenfutures.set-leverage-setting` | unchanged | `input_account`, `market`, `margin_mode` (tagged enum: `Cross` vs `Isolated { max_leverage }`, agreed, OQ28) | — | `krakenfutures.set-leverage-setting` | Human-only today. Today an absent `maxLeverage` means cross. |
| `krakenfutures.set-pnl-currency-preference` | unchanged | `input_account`, `market`, `pnl_asset` | — | `krakenfutures.set-pnl-currency-preference` | Human-only today. |
| `krakenfutures.set-self-trade-strategy` | unchanged | `input_account`, `strategy` | — | `krakenfutures.set-self-trade-strategy` | Human-only today. |
| `krakenfutures.update-subaccount-trading-capability` | unchanged | `input_account`, `subaccount`, `enabled` | — | `krakenfutures.update-subaccount-trading-capability` | Human-only today. Its place here is a proposal. |
| `coinbase.set-cfm-margin-setting` | unchanged | `input_account`, `margin_setting` | — | `coinbase.set-cfm-margin-setting` | Human-only today. `standard` or `intraday`. |
| `coinbaseinternational.set-auto-margin` | unchanged | `input_account`, `enabled` | — | `coinbaseinternational.set-auto-margin` | Human-only today. |
| `coinbaseinternational.set-cross-collateral` | unchanged | `input_account`, `enabled` | — | `coinbaseinternational.set-cross-collateral` | Human-only today. |
| `coinbaseinternational.set-margin-override` | unchanged | `input_account`, `margin_override` | — | `coinbaseinternational.set-margin-override` | Human-only today. |
| `hyperliquid.account.set_abstraction` | unchanged | `input_account`, `mode` | — | `hyperliquid.account.set_abstraction` | Human-only today. `unified`, `separate` or `portfolio_margin`. Its place here is a proposal. |
| `hyperliquid.account.set_agent_abstraction` | unchanged | `input_account`, `mode` | — | `hyperliquid.account.set_agent_abstraction` | As above. |
| `hyperliquid.account.set_dex_abstraction` | unchanged | `input_account`, `enabled` | — | `hyperliquid.account.set_dex_abstraction` | As above. |
| `hyperliquid.account.reserve_request_weight` | unchanged | `input_account`, `weight` | — | `hyperliquid.account.reserve_request_weight` | Reserves request weight for the account. |
| `hyperliquid.orders.schedule_cancel` | unchanged | `input_account`, `cancel_at` | — | `hyperliquid.orders.schedule_cancel` | Cancels every open order at that time. |
| `kraken.cancel-all-orders-after` | unchanged | `input_account`, `timeout_seconds` | — | `kraken.cancel-all-orders-after` | Cancels every open order unless renewed; zero disarms it. |
| `krakenfutures.cancel-all-orders-after` | unchanged | `input_account`, `timeout_seconds` | — | `krakenfutures.cancel-all-orders-after` | As above. |
| `hyperliquid.account.invalidate_nonce` | unchanged | `input_account`, `intent` | — | `hyperliquid.account.invalidate_nonce` | Uses up the nonce of an unresolved transfer, so that it provably cannot execute. Moves no funds. Authorized on its own. |
| `papertrade.deposit.invalidate_nonce` | unchanged | `input_account`, `intent` | — | `papertrade.deposit.invalidate_nonce` | As above, for an unresolved Core deposit. |
| `kraken.claim-funding-deposit-address-v1`, `kraken.create-deposit-address-legacy` | `kraken.create-deposit-address` | `input_account`, `input_asset`, `network` | — | `kraken.create-deposit-address` | Merged; sent through the Funding v1 request. No wallet names the network here, so it is a bound (proposal). |
| `coinbase.create-deposit-address` | unchanged | `input_account`, `input_asset` | — | `coinbase.create-deposit-address` | Human-only today. |
| `kraken.create-funding-address-v1` | `kraken.add-withdrawal-address` | `input_account`, `output_account` | `memo`, `asset` (proposal) | `kraken.add-withdrawal-address` | Human-only today. `output_account` is `<network>:<address>`. `asset` where Kraken scopes the entry to one asset or method. |
| `kraken.delete-funding-address-v1` | `kraken.remove-withdrawal-address` | `input_account`, `output_account` | `memo`, `entry` (proposal) | `kraken.remove-withdrawal-address` | Human-only today. Refused when more than one saved entry matches and none is named. `entry` is Kraken's own identifier of a saved entry, as today's `id`; it is how a duplicate is removed, after which the address can be used again. |

- **Result:** `SettingResult`: the value afterwards `?`, the value before `?`. The address intents return the address `?` and the venue's reference to it `?`. The nonce intents return whether the nonce is used `?`.
- **Checked before authorization:** the account and the market exist. The venue accepts the new value now; a change it would refuse, for example with an open position, is refused here. The current value is read and shown in the terms.
- **Dropped or derived:**
  - Not carried over, out of scope (gap "drop scope creep"): `hyperliquid.referral.set`, `hyperliquid.vault.create`, `krakenfutures.delete-assignment-program`, `krakenfutures.update-rfq-assignment-max-leverage`, `krakenfutures.delete-rfq-assignment-max-leverage`, `coinbaseexchange.create-account-report`, `coinbaseexchange.create-balance-report`, `coinbaseexchange.create-fills-report`, `coinbaseexchange.create-otc-fills-report`, `coinbaseexchange.create-rfq-fills-report`, `coinbaseexchange.create-tax-invoice-report`, `kraken.add-export`, `kraken.remove-export`.
  - Not carried over, proposed for removal (portfolios and profiles): `coinbase.create-portfolio`, `coinbase.rename-portfolio`, `coinbase.delete-portfolio`, `coinbaseexchange.create-profile`, `coinbaseexchange.rename-profile`, `coinbaseinternational.create-portfolio`, `coinbaseinternational.update-portfolio`.
  - Not carried over, no longer needed: `kraken.update-funding-address-v1` (it only renames a saved address; GoFin now names an address by the address itself; proposal).
  - Moved to system intents: the two entries that create a subaccount, on Hyperliquid and on Kraken (section 3).
  - Renamed: `symbol` is `market`; `cross` and `margin_type` are `margin_mode`; `maxLeverage` is `max_leverage`, and its absence is `margin_mode` `cross`; `pnlPreference` is `pnl_asset`; `setting` is `margin_setting`; `marginOverride` is `margin_override`; `subaccountUid` is `subaccount`; `tradingEnabled` is `enabled`; `after_ms` is `cancel_at`; `timeout` is `timeout_seconds`; `address_details` is `output_account`, with `memo`; `original_operation_id` and `parent_operation_id` on the nonce intents are `intent`.
  - Derived: `method_id`, `method`, `scope` (the funding method or network: from the network, and from the asset when given); the saved address's `id` (from the address and the memo); the saved address's `name` (GoFin names the entry; proposal); `accountId`, `account_id`, `portfolioId`; Hyperliquid's `dex` (from the market).
  - Dropped: `new`, `amount` on the legacy Kraken deposit-address request; `description` on a saved address; `destination` on `hyperliquid.account.reserve_request_weight` (its meaning was not traced).
- **Open:**
  - To be audited, not placed: `hyperliquid.builder.approve_fee`, `papertrade.session_register`, `papertrade.session_revoke`. Each lets a third party or a second key act on the account (open question 11).
  - Setting leverage and margin mode is an agent write on Binance and Hyperliquid today and human-only on Kraken Futures; here all three are the same kind of intent.
  - The two nonce intents stay intents of their own, under today's names. Whether they later become part of `continue` on the intent that sent the transfer is open question 10.

## 3. System intents

What the CLI commands of today become. A system intent has one implied command. Its privilege and responsible container follow [02-containers.md](../architecture/02-containers.md) and the [CLI's routing table](../architecture/03-components-cli.md). No bound is ever a secret.

| Today | Becomes | Privilege | Responsible container | Bounds | Notes |
| --- | --- | --- | --- | --- | --- |
| `gofin execute` | The `execute` command on an execution intent | The intent's | Broker | The intent's | `--id` is the intent's identity. `--dry-run` dropped (`preview`). `--stream` is the backlog item "streaming". |
| `gofin preview` | The `preview` command | None | Broker | The intent's | |
| `gofin read` | The `read` command on an information intent | None | Broker | The intent's | `--output` goes with the export reads. |
| `gofin status ID` | The `observe` command | None | Broker | Action, identity | `--side` dropped: the result reports both sides. `--wait` belongs to the CLI's caller contract. |
| `gofin operations` | Information intent `intents.list` (proposal) | None | Broker | — | Lists the open intents. Today's command lists every record, final ones too: that is lost (open question 26). |
| `gofin operations continue` | The `continue` command | The intent's | Broker | Action, identity | `--token` dropped. |
| `gofin operations reauthorize` | Merged into `continue` | The intent's | Broker | Action, identity | `continue` asks again when the authorization no longer covers what is left, for the same bounds. Lost: today the caller can give revised input for the unfinished part. Here changed bounds are a new intent, and what already executed stays with the old one (open question 3). |
| `gofin operations dismiss` | The `dismiss` command | None | Broker | Action, identity | Needs sudo today. |
| `gofin operations recovery ID` | Dropped | — | — | — | The outcome's next action says what to do. |
| `gofin operations recover ID` | Merged into `observe` (`--reference <ref>`) | None | Broker | Action, identity, optional `reference` | Agreed (OQ4): treated as an untrusted hint; the broker fetches and verifies it against the stored intent before recording an observation and never sends again. |
| `gofin configure` | Dropped as a command | — | — | — | What it ran is in 2.16 and in the subaccount row below. |
| `gofin yolo on` | System intent `yolo.on` | System authorization | Admin | — | |
| `gofin yolo off` | System intent `yolo.off` | System authorization | Admin | — | |
| `gofin yolo status` | System read `yolo.status` | None | Broker | — | |
| `gofin setup` | First install by the bootstrap installer; afterwards system intent `repair` | System authorization | Installer | — | The installer also writes the companion skill. |
| `gofin update` | System intent `update` | System authorization | Installer | — | |
| `gofin connections add` | System intent `connections.add` | System authorization | Admin | `provider`, `name`, and the provider's public details. The secret is never a bound: the admin binary asks the human for it at the terminal. | Public details today: `credential_type`, `role`, `parent`, `email`, `network`, `address`, `account_id`, `portfolio_id`, `default_wallet_account_id`, `hyperliquid_scope`, `execution_address`, `api_plan`. |
| `gofin connections generate` | System intent `connections.generate` | System authorization | Admin | `network`, `name` | |
| `gofin connections update` | System intent `connections.update` | System authorization | Admin | `name` | Replaces the secret only. The new secret must belong to the same account or address. Today it can also change a connection's public details; here that is removing the connection and adding it again (a loss; proposal). |
| `gofin connections remove` | System intent `connections.remove` | System authorization | Admin | `name` | |
| `gofin connections list` | System read `connections.list` | None | Broker | — | |
| `gofin daemon start` | Dropped | — | — | — | Agreed (OQ21): launchd starts the broker on connection. |
| `gofin daemon stop` | Dropped | — | — | — | Agreed (OQ21): the installer stops and starts the service around `update`, `repair` and `uninstall`. |
| `gofin daemon status` | Merged into system read `status` (proposal) | None | Broker | — | The CLI itself reports a broker it cannot reach. |
| `gofin doctor` | System read `status` (proposal) | None | Broker | — | Version, readiness and provider availability. |
| `gofin analytics enable` | System intent `analytics.enable` | None | CLI | — | |
| `gofin analytics disable` | System intent `analytics.disable` | None | CLI | — | |
| `gofin analytics status` | System read `analytics.status` | None | CLI | — | |
| `gofin skill install` | Dropped as a command | — | Installer | — | Agreed (OQ21): the installer writes the skill on install, update and repair. |
| `gofin skill update` | Dropped as a command | — | Installer | — | As above. |
| `gofin skill remove` | Dropped as a command | — | Installer | — | The installer removes it on uninstall. |
| `gofin skill inspect` | System read `skill.inspect` | None | CLI | `agent` | Agreed (OQ21): read from `~/.gofin/installed-files.json` by the CLI's Settings manager via `lib_user_state`. |
| `gofin capabilities` | Discovery intent `capabilities` | None | CLI | — | The list of intents. |
| `gofin explain [NAME]` | Discovery intent `explain` | None | CLI | `name` | One intent's description, with its schemas. |
| `gofin schema [NAME]` | Merged into `explain` (proposal) | None | CLI | `name` | A description already carries the schemas. |
| `gofin snapshot` | Dropped as a command | — | — | — | The same as `read gofin.snapshot`. |
| `gofin policy show` | Dropped | — | — | — | Shows retired personal limits. |
| `gofin completions SHELL` | Dropped as a command (proposal) | — | Installer | — | The installer writes the completions. |

Two catalog entries of today also become a system intent:

| Today | Becomes | Privilege | Responsible container | Bounds | Notes |
| --- | --- | --- | --- | --- | --- |
| `hyperliquid.account.create_subaccount`, `kraken.create-subaccount` | System intent `connections.create-subaccount` (proposal) | System authorization | Admin | `parent`, `name`; Kraken also `email`, `username` | Creates the subaccount at the venue and stores its connection. |

- The architecture adds two system intents with no counterpart in today's CLI or catalog: removing a venue subaccount (`connections.remove-subaccount`, proposal, admin) and `uninstall` (installer). `repair` (installer) replaces `gofin setup` after first install.
- The twelve hidden, retired commands are dropped: `gofin authorizations authorize`, `status` and `cancel`; `gofin plans preview`, `authorize`, `status` and `cancel`; `gofin reservations preview` and `release`; `gofin operations resolve-preview` and `force-resolve`; `gofin policy set`. So are the hidden flags of `gofin execute`: `--authorization`, `--plan`, `--step`, `--replaces-attempt`.

## 4. Information intents (reads)

Every read is an information intent: command `read`, no privilege, responsible container the broker. Its outcome is its own type; the Returns column says what it holds. 210 of today's 398 reads are kept; three of them are raw Coinbase reads that become typed reads.

How read bounds are written:

- `account` is the account read, in the form of 1.1. Every read that concerns an account takes it under that name. It replaces today's `account` and `owner`, and today's `wallet` with its `network`, `chain_id` and `cluster`.
- A `network` is a bound on a read where the account does not determine it: where there is no account and the protocol runs on more than one network, and where the account is a venue account that the asset reaches over several networks (`binance.deposit-address`). Public market data names its `exchange`. With `kraken.create-deposit-address` these are the only places a network or a venue is a bound (proposal).
- `market` is the venue's market identifier (today `symbol`, `pair`, `productId`, `instrument`, `tradeable`). `asset` is today's `coin`, `currency`, `token` or mint. `order` is an order's ID at the venue.
- Bounds after "A:" are additional: filters and paging. "And further filters" marks a read whose remaining filters the inventory does not list in full.
- Derived, as for writes: venue-internal identifiers (`accountId`, `account_id`, `portfolioId`) and client order identifiers. Dropped: raw venue parameters that only reshape a response.
- A name that carries a version loses it; the row shows today's name in brackets.

### aave (3 of 4 kept)

| Intent | Bounds | Returns |
| --- | --- | --- |
| `aave.markets` | `account` · A: `market` | Enabled Aave V3 markets and whether each deployment is the pinned one |
| `aave.positions` | `account` · A: `market`, `assets`, `block_number` | Supplied claims, stable and variable debt, and collateral, each on its own |
| `aave.reserves` | `account` · A: `market`, `assets`, `block_number` | Reserve eligibility and limits, and the receipt and debt token identities |

Dropped: `aave.mcp.tools`. It makes the broker publish further reads at run time; the catalog is compiled, so a read that appears at run time has no place in it (proposal; open question 18).

### binance (21 of 21 kept)

| Intent | Bounds | Returns |
| --- | --- | --- |
| `binance.account-identity` | `account` | Binance UID and spot account type, checked against the connection |
| `binance.balances` | `account` | Spot free and committed balances |
| `binance.deposit-address` | `account`, `asset`, `network` | The account's own deposit address and memo for one asset and network |
| `binance.deposit-addresses` | `account`, `asset`, `network` | All of the account's deposit addresses for one asset and network, each with its tag |
| `binance.deposit-history` | `account` · A: `asset`, `end_time`, `network`, `start_time`, `tx_hash` and further filters | Deposit history, with pending, locked and usable credit kept apart |
| `binance.futures.balances` | `account` | USD-M collateral, available balance, margin equity and unrealized PnL by asset |
| `binance.futures.income` | `account`, `market` · A: `limit` | Recent income events for one USD-M market |
| `binance.futures.markets` | — · A: `market` | USD-M market identities and the venue's size and price steps |
| `binance.futures.order` | `account`, `market`, `order` | One USD-M order |
| `binance.futures.orders` | `account`, `market` · A: `limit` | Open USD-M orders for one market |
| `binance.futures.positions` | `account` · A: `market` | USD-M position sizes with margin and PnL, per hedge side |
| `binance.futures.trades` | `account`, `market` · A: `limit` | Recent USD-M fills, realized PnL and commissions |
| `binance.hierarchy` | `account` | The main account's subaccounts, compared with the connections |
| `binance.networks` | `account` · A: `asset` | Asset and network metadata and deposit availability |
| `binance.permissions` | `account` | API permissions of the connection |
| `binance.spot.markets` | — · A: `market` | Spot market identities and the venue's size and price steps |
| `binance.spot.order` | `account`, `market`, `order` | One spot order |
| `binance.spot.orders` | `account`, `market` · A: `limit` | Open spot orders for one market |
| `binance.spot.trades` | `account`, `market` · A: `limit` | Recent spot fills and commissions for one market |
| `binance.whitelist` | `account` · A: `address`, `asset`, `memo`, `network` | Withdrawal whitelist flags; optionally whether one address is on it |
| `binance.withdrawal-history` | `account` · A: `asset`, `end_time`, `network`, `start_time`, `tx_hash` and further filters | Withdrawal history |

`binance.deposit-addresses` stays beside `binance.deposit-address`: the singular read returns one address, the plural all of them.

### bridge (2 of 4 kept)

| Intent | Bounds | Returns |
| --- | --- | --- |
| `bridge.quotes` | `account`, `input_asset`, `input_amount`, `output_asset`, `output_account` · A: `provider`, `cctp_mode` | Quotes from the bridge providers for the bounds of `bridge.execute`; `account` is its `input_account`. Saves nothing (proposal) |
| `bridge.routes` | — · A: `input_network`, `input_asset`, `output_network`, `output_asset` | Indicative routes for a source asset and a destination network |

Dropped: `bridge.status` (use `observe` on the bridge intent); `bridge.recovery` (not a read: it can declare a replacement stage or ask for a new attestation, which `continue` covers).

### coinbase (16 of 72 kept)

Coinbase reads exist twice today: typed reads, and raw endpoint reads over the same data. Proposal: the typed set survives on all three Coinbase products, because it has named bounds and typed results. Where a kept write needs data that only a raw read reaches, that read becomes a typed read (proposal): the open orders of each product that has a cancel, and the CFM margin setting.

| Intent | Bounds | Returns |
| --- | --- | --- |
| `coinbase.get-account` | `account`, `asset` | One exact currency account identity and balance |
| `coinbase.get-accounts` | `account` · A: `cursor`, `limit` | Accounts visible to the key |
| `coinbase.get-cfm-margin-setting` (today `coinbase.read-v3-private-brokerage-cfm-intraday-margin-setting`; proposal) | `account` | The futures (CFM) margin setting that `coinbase.set-cfm-margin-setting` changes |
| `coinbase.get-deposit-addresses` | `account`, `asset` | Deposit addresses for one exact currency account |
| `coinbase.get-fees` | `account` | Transaction fee summary |
| `coinbase.get-fills` | `account` · A: `order`, `market`, `cursor`, `limit` | Independently recorded fills and fees |
| `coinbase.get-key-permissions` | `account` | Permissions of the connection |
| `coinbase.get-order` | `account`, `order` | One exact order by venue order ID |
| `coinbase.get-orders` (today `coinbase.read-v3-private-brokerage-orders-historical-batch`; proposal) | `account` · A: `market` | Open orders of the account |
| `coinbase.get-portfolio-accounts` | `account` | Accounts in one exact permissioned portfolio |
| `coinbase.get-portfolios` | `account` | Portfolios visible to the key |
| `coinbase.get-product` | `market` | Metadata for one exact product ID |
| `coinbase.get-product-book` | `market` | One product's order book, as exact decimals |
| `coinbase.get-products` | — · A: `market`, `cursor`, `limit` | Spot and derivative product metadata |
| `coinbase.get-transaction` | `account`, `asset`, `transaction_id` | One funding transaction by account and transaction identity |
| `coinbase.get-transactions` | `account`, `asset` | Funding transaction history for one exact currency account |

Dropped: the 55 other raw endpoint reads `coinbase.read-v2-*` and `coinbase.read-v3-*`; `coinbase.preview-order` (use `preview` on `coinbase.create-order`). Lost with the raw set (open question 13): candles, tickers and best bid and ask, exchange rates and spot prices, currencies, server time, payment methods, the user profile and the Coinbase One subscription, the version 2 lists of buys, sells, deposits and withdrawals, orders that are not open, a convert trade, and the futures (CFM) balance summary, positions, sweeps and margin window. Products and order books stay through the typed reads.

### coinbaseexchange (9 of 80 kept)

| Intent | Bounds | Returns |
| --- | --- | --- |
| `coinbaseexchange.get-account` | `account`, `asset` | One exact institutional account |
| `coinbaseexchange.get-accounts` | `account` | Institutional accounts |
| `coinbaseexchange.get-fees` | `account` | Institutional fee tiers |
| `coinbaseexchange.get-fills` | `account` | Institutional fills |
| `coinbaseexchange.get-lending-overview` | `account` | Loan, collateral and lending overview of the profile |
| `coinbaseexchange.get-order` | `account`, `order` | One exact institutional order |
| `coinbaseexchange.get-orders` | `account` · A: `after`, `before`, `limit`, `market`, `status` | Order history of the profile |
| `coinbaseexchange.get-profiles` | `account` | Profiles the credential can see |
| `coinbaseexchange.get-transfers` | `account`, `asset` · A: `ending_before`, `limit`, `starting_after` | Institutional transfer history, including deposits and withdrawals |

Dropped: the 70 raw endpoint reads `coinbaseexchange.read-private-*` and `coinbaseexchange.read-public-*`; `coinbaseexchange.get-report` (reports are dropped, 2.16). `coinbaseexchange.get-orders` already lists open orders, so the cancel needs no new read. Lost with the raw set (open question 13): products, with the size and price steps an order must meet, and order books; the other public market data (candles, statistics, tickers, trades, currencies, time); holds and ledger of an account; the address book; conversions; funding; loans beyond the overview; margin status and buying and withdrawal power; the oracle; OTC orders; payment methods; the position; travel rules; limits and volumes; the withdrawal fee estimate; wrapped assets.

### coinbaseinternational (11 of 49 kept)

| Intent | Bounds | Returns |
| --- | --- | --- |
| `coinbaseinternational.get-balances` | `account` | Exact Coinbase International portfolio balances |
| `coinbaseinternational.get-fills` | `account` | International spot, margin and perpetual fills |
| `coinbaseinternational.get-loan` | `account`, `asset` | Exact Coinbase International portfolio loan |
| `coinbaseinternational.get-loan-availability` | `account`, `asset` | Exact Coinbase International loan availability |
| `coinbaseinternational.get-loans` | `account` | Exact Coinbase International portfolio loans |
| `coinbaseinternational.get-order` | `account`, `order` | One exact International spot or derivatives order |
| `coinbaseinternational.get-orders` (today `coinbaseinternational.read-v1-private-orders`; proposal) | `account` · A: `market` | Open orders of the portfolio |
| `coinbaseinternational.get-portfolio-detail` | `account` | Exact Coinbase International portfolio detail |
| `coinbaseinternational.get-portfolios` | `account` | International portfolios and account identity |
| `coinbaseinternational.get-positions` | `account` | Exact Coinbase International portfolio positions |
| `coinbaseinternational.get-transfers` | `account` · A: `limit`, `offset`, `status`, `time_from`, `time_to` and further filters | One page of the portfolio's transfers |

Dropped: the 38 other raw endpoint reads `coinbaseinternational.read-v1-*`. Lost with the raw set (open question 13): instruments, with the size and price steps an order must meet, and their quotes; the other public data (assets and their networks, fee tiers, candles, funding, daily volumes, position offsets); the address book; index data; fee rates; margin-call status; position limits; the portfolio summary; one transfer by ID; the counterparty withdrawal limit.

### exchange (3 of 3 kept)

Public market data, not tied to an account; it also accepts OKX and Bybit today.

| Intent | Bounds | Returns |
| --- | --- | --- |
| `exchange.markets` | `exchange` | Public market metadata of one exchange |
| `exchange.order-book` | `exchange`, `market`, `market_type`, `depth` | Public bid and ask levels for one market |
| `exchange.ticker` | `exchange`, `market` | Public ticker for one market |

### gofin (1 of 1 kept)

| Intent | Bounds | Returns |
| --- | --- | --- |
| `gofin.snapshot` | — · A: `assets`, `networks`, `resources` | Balances and positions across accounts with explicit coverage, and the open intents |

Dropped: the legacy alias `fin.snapshot`.

### hyperliquid (28 of 29 kept)

| Intent | Bounds | Returns |
| --- | --- | --- |
| `hyperliquid.abstraction` | `account` | Account abstraction settings and state |
| `hyperliquid.balances` | `account` · A: `dex` | Perp collateral and spot balances |
| `hyperliquid.canceled_orders` | `account` · A: `limit`, `since_ms`, `market`, `until_ms` | Cancelled order history |
| `hyperliquid.candles` | `market`, `interval`, `start_ms` · A: `end_ms`, `limit` | Native candle snapshots for a supported interval and time window |
| `hyperliquid.closed_orders` | `account` · A: `limit`, `since_ms`, `market`, `until_ms` | Closed order history |
| `hyperliquid.currencies` | — · A: `assets` | Native spot token and currency metadata |
| `hyperliquid.deposits` | `account` · A: `limit`, `since_ms`, `market`, `until_ms` | Deposit records from the account ledger |
| `hyperliquid.fees` | `account` | Account fee tier and available fee metadata |
| `hyperliquid.funding_history` | `account` · A: `limit`, `since_ms`, `market`, `until_ms` | The account's funding payments |
| `hyperliquid.funding_rate` | `market` | The current funding rate for a perpetual market |
| `hyperliquid.funding_rate_history` | `market` · A: `limit`, `since_ms`, `until_ms` | Public historical funding rates for a perpetual market |
| `hyperliquid.funding_rates` | — · A: `markets` | Current funding rates across selected perpetual markets |
| `hyperliquid.ledger` | `account` · A: `limit`, `since_ms`, `market`, `until_ms` | Bounded non-funding account ledger updates |
| `hyperliquid.markets` | — · A: `dex`, `kind` | Native perpetual, HIP-3 perpetual and spot market metadata |
| `hyperliquid.my_liquidations` | `account` · A: `limit`, `since_ms`, `market`, `until_ms` | The account's liquidation fills |
| `hyperliquid.my_trades` | `account` · A: `limit`, `since_ms`, `market`, `until_ms` | The account's fills |
| `hyperliquid.open_interest` | `market` | Current open interest from native perpetual market contexts |
| `hyperliquid.open_orders` | `account` · A: `dex` | Open orders |
| `hyperliquid.order` | `account`, `order` · A: `market` | One order |
| `hyperliquid.order_book` | `market` | A bounded native L2 order book |
| `hyperliquid.orders` | `account` · A: `limit`, `since_ms`, `market`, `until_ms` | Historical orders |
| `hyperliquid.positions` | `account` · A: `dex` | Open perp positions |
| `hyperliquid.status` | — | Exchange status |
| `hyperliquid.ticker` | `market` | One market's current ticker snapshot |
| `hyperliquid.tickers` | — · A: `markets` | Ticker snapshots for selected markets |
| `hyperliquid.trades` | `market` · A: `limit`, `since_ms`, `until_ms` | Recent public trades for a market |
| `hyperliquid.trading_state` | `account`, `market` · A: `dex` | The account's leverage, margin mode and trading capacity for one market |
| `hyperliquid.withdrawals` | `account` · A: `limit`, `since_ms`, `market`, `until_ms` | Withdrawal records from the account ledger |

Dropped: `hyperliquid.time` (taken from the same response as `hyperliquid.status`; proposal).

### jupiter (7 of 7 kept)

| Intent | Bounds | Returns |
| --- | --- | --- |
| `jupiter.jlp.info` | — | Jupiter Perps JLP pool and custody information |
| `jupiter.limit.orders` | `account` · A: `order_status` | Active or past Trigger orders, with active ones verified on chain |
| `jupiter.limit.status` | `account`, `order` | One Trigger order, its remaining escrow and expiry |
| `jupiter.perps.collateral.limits` | `position`, `asset` | Collateral deposit and withdrawal limits for one position and token |
| `jupiter.perps.market_stats` | `market` | Market statistics for one Jupiter Perps market |
| `jupiter.perps.positions` | `account` | The wallet's long and short positions |
| `jupiter.quote` | `account`, `input_asset`, `input_amount`, `output_asset` · A: `max_slippage_bps` | Current price for the pair, even when funds are insufficient |

### kamino (10 of 12 kept)

Today these reads share one filter type; each row keeps what that read uses (proposal).

| Intent | Bounds | Returns |
| --- | --- | --- |
| `kamino.lending.market` | `market` | One KLend market |
| `kamino.lending.markets` | — · A: `search`, `cursor`, `limit` | KLend markets and their restrictions |
| `kamino.lending.obligation` | `account`, `market` · A: `obligation` | Collateral, debt and health of one obligation |
| `kamino.lending.obligations` | `account` · A: `market`, `cursor`, `limit` | The wallet's obligations, including ones opened elsewhere |
| `kamino.lending.reserve` | `market`, `reserve` | One reserve's assets, liquidity, rates, fees and restrictions |
| `kamino.lending.reserves` | `market` · A: `asset`, `search`, `cursor`, `limit` | Collateral and borrow reserves of one market |
| `kamino.position` | `account`, `vault` | The wallet's position in one vault |
| `kamino.positions` | `account` · A: `asset`, `cursor`, `limit` | The wallet's vault positions, including shares held in farms |
| `kamino.vault` | `vault` | One vault |
| `kamino.vaults` | — · A: `asset`, `search`, `cursor`, `limit` | Vaults and their deposit assets |

Dropped: `kamino.quote`, `kamino.lending.quote`. Each takes the bounds of a write and previews it; use `preview` on that intent.

### kraken (44 of 53 kept)

One read per Kraken Spot endpoint, kept under the venue's names.

| Intent | Bounds | Returns |
| --- | --- | --- |
| `kraken.calculate-funding-fees` (today `kraken.calculate-funding-fees-v1`) | `account`, `method_id`, `amount` · A: `fee_included`, `withdrawal_fee_token` | The fee for a funding amount and method |
| `kraken.get-account-balance` | `account` | Account balance |
| `kraken.get-allocate-strategy-status` | `account`, `strategy_id` | Status of the latest earn allocation |
| `kraken.get-api-key-info` | `account` | API key details and permissions |
| `kraken.get-asset-info` | — · A: `asset` | Asset info |
| `kraken.get-closed-orders` | `account` · A: `closetime`, `end`, `cursor` and further filters | Closed orders |
| `kraken.get-credit-lines` | `account` | Credit lines |
| `kraken.get-deallocate-strategy-status` | `account`, `strategy_id` | Status of the latest earn deallocation |
| `kraken.get-extended-balance` | `account` | Extended balance |
| `kraken.get-grouped-order-book` | `market` · A: `depth`, `grouping` | Grouped order book |
| `kraken.get-ledgers` | `account` · A: `asset`, `cursor`, `end`, `ofs` and further filters | Ledger entries |
| `kraken.get-ledgers-info` | `account`, `ledger_id` · A: `trades` | Ledger entries by ID |
| `kraken.get-level3-order-book` | `account`, `market` · A: `depth` | Level 3 order book |
| `kraken.get-maintenance-schedule` | — | Maintenance schedule |
| `kraken.get-ohlc-data` | `market` · A: `interval`, `since` | OHLC candles |
| `kraken.get-open-orders` | `account` · A: `cursor`, `limit` and further filters | Open orders |
| `kraken.get-open-positions` | `account` · A: `order`, `consolidation`, `docalcs` | Open positions |
| `kraken.get-order-amends` | `account`, `order` | Order amends |
| `kraken.get-order-book` | `market` · A: `count` | Order book |
| `kraken.get-orders-info` | `account`, `order` · A: `trades` | Orders by ID |
| `kraken.get-post-trade` | — · A: `count`, `from_ts`, `market`, `to_ts` | Post-trade data |
| `kraken.get-pre-trade` | `market` | Pre-trade data |
| `kraken.get-recent-spreads` | `market` · A: `since` | Recent spreads |
| `kraken.get-recent-trades` | `market` · A: `count`, `since` | Recent trades |
| `kraken.get-server-time` | — | Server time |
| `kraken.get-system-status` | — | System status |
| `kraken.get-ticker-information` | — · A: `market` | Ticker information |
| `kraken.get-tradable-asset-pairs` | — · A: `market`, `info`, `country_code`, `execution_venue` | Tradable asset pairs |
| `kraken.get-trade-balance` | `account` · A: `asset` | Trade balance |
| `kraken.get-trade-history` | `account` · A: `end`, `ledgers`, `cursor` and further filters | Trades history |
| `kraken.get-trade-volume` | `account` · A: `fee_info`, `fee_schedule`, `market` | Trade volume |
| `kraken.get-trades-info` | `account`, `trade` · A: `ledgers`, `trades` | Trades by ID |
| `kraken.list-allocations` | `account` · A: `ascending`, `converted_asset`, `hide_zero_allocations` | Earn allocations |
| `kraken.list-funding-addresses` (today `kraken.list-funding-addresses-v1`) | `account` · A: `cursor`, `limit`, `scope` | Saved withdrawal addresses |
| `kraken.list-funding-assets` (today `kraken.list-funding-assets-v1`) | `account`, `direction` | Funding assets |
| `kraken.list-funding-claimed-addresses` (today `kraken.list-funding-claimed-addresses-v2`) | `account` · A: `asset`, `cursor`, `limit`, `scope` | Claimed deposit addresses |
| `kraken.list-funding-deposit-limits` (today `kraken.list-funding-deposit-limits-v1`) | `account`, `asset` · A: `preferred_asset` | Funding deposit limits |
| `kraken.list-funding-deposits` (today `kraken.list-funding-deposits-v1`) | `account` · A: `asset`, `cursor`, `end_time`, `limit` and further filters | Funding deposits |
| `kraken.list-funding-methods` (today `kraken.list-funding-methods-v1`) | `account`, `direction` · A: `asset`, `cursor`, `limit` | Funding methods |
| `kraken.list-funding-networks` (today `kraken.list-funding-networks-v1`) | `account` | Funding networks |
| `kraken.list-funding-withdrawal-limits` (today `kraken.list-funding-withdrawal-limits-v1`) | `account`, `asset` · A: `preferred_asset` | Funding withdrawal limits |
| `kraken.list-funding-withdrawals` (today `kraken.list-funding-withdrawals-v1`) | `account` · A: `asset`, `cursor`, `end_time`, `limit` and further filters | Funding withdrawals |
| `kraken.list-strategies` | `account` · A: `ascending`, `asset`, `cursor`, `limit`, `lock_type` | Earn strategies |
| `kraken.list-wallet-accounts` | `account` | Wallet accounts |

Dropped, deprecated by Kraken and replaced by the funding reads: `kraken.get-deposit-addresses`, `kraken.get-deposit-methods`, `kraken.get-status-recent-deposits`, `kraken.get-status-recent-withdrawals`, `kraken.get-withdrawal-addresses`, `kraken.get-withdrawal-information`, `kraken.get-withdrawal-methods`. Dropped with exports (2.16): `kraken.export-status`, `kraken.retrieve-export`.

### krakenfutures (32 of 39 kept)

One read per Kraken Futures endpoint, kept under the venue's names.

| Intent | Bounds | Returns |
| --- | --- | --- |
| `krakenfutures.account-log` | `account` · A: `since`, `before`, `from`, `count` and further filters | Account log |
| `krakenfutures.candles` | `market`, `tick_type`, `resolution` · A: `from`, `to`, `count` | Market candles |
| `krakenfutures.check-api-key` (today `krakenfutures.check-api-key-v3`) | `account` | API key permissions |
| `krakenfutures.get-accounts` | `account` | Wallets of the futures account |
| `krakenfutures.get-execution-events` | `account` · A: `market`, `since`, `before`, `count`, `continuation_token`, `sort` | Execution events |
| `krakenfutures.get-fills` | `account` · A: `last_fill_time` | The account's fills |
| `krakenfutures.get-history` | `market` · A: `last_time` | Public trade history of one market |
| `krakenfutures.get-instruments` | — · A: `contract_type`, `expired` | Instruments |
| `krakenfutures.get-leverage-setting` | `account` | Leverage settings |
| `krakenfutures.get-notifications` | `account` | Notifications |
| `krakenfutures.get-open-orders` | `account` | Open orders |
| `krakenfutures.get-open-positions` | `account` | Open positions |
| `krakenfutures.get-order-events` | `account` · A: `since`, `before`, `count`, `continuation_token` and further filters | Order events |
| `krakenfutures.get-order-status` | `account`, `orders` | Status of the given orders |
| `krakenfutures.get-orderbook` | `market` | Order book |
| `krakenfutures.get-pnl-currency-preference` | `account` | PnL currency preferences |
| `krakenfutures.get-position-events` | `account` · A: `since`, `before`, `count`, `continuation_token` and further filters | Position update events |
| `krakenfutures.get-public-execution-events` | `market` · A: `before`, `continuation_token`, `count`, `since`, `sort` | Public execution events |
| `krakenfutures.get-public-order-events` | `market` · A: `before`, `continuation_token`, `count`, `since`, `sort` | Public order events |
| `krakenfutures.get-public-price-events` | `market` · A: `before`, `continuation_token`, `count`, `since`, `sort` | Public mark price events |
| `krakenfutures.get-self-trade-strategy` | `account` | Self trade strategy |
| `krakenfutures.get-subaccount-trading-capability` | `account`, `subaccount` | Subaccount trading status |
| `krakenfutures.get-ticker` | `market` | Ticker of one market |
| `krakenfutures.get-tickers` | — · A: `contract_type`, `market` | Tickers |
| `krakenfutures.get-transfers` | `account` · A: `last_transfer_time` | Deposits, withdrawals and transfers |
| `krakenfutures.get-trigger-events` | `account` · A: `since`, `before`, `count`, `continuation_token` and further filters | Trigger events |
| `krakenfutures.get-unwind-queue` | `account` | Position percentile in the unwind queue |
| `krakenfutures.historical-funding-rates` | `market` | Historical funding rates |
| `krakenfutures.instrument-status` | `market` | Instrument status |
| `krakenfutures.instruments-status` | — · A: `contract_type` | Instrument status list |
| `krakenfutures.liquidity-pool-stats` | `since`, `interval` · A: `to` | Liquidity pool statistics |
| `krakenfutures.list-subaccounts` | `account` | Subaccounts |

Dropped, deprecated by Kraken: `krakenfutures.get-fee-schedules-v3`, `krakenfutures.get-recent-orders`, `krakenfutures.get-user-fee-schedule-volumes-v3`. Dropped with the assignment-program and RFQ settings (2.16; proposal): `krakenfutures.get-assignment-program-current`, `krakenfutures.get-assignment-program-history`, `krakenfutures.get-rfq-assignment-max-leverage`. Dropped: `krakenfutures.account-log-csv` (the data of `krakenfutures.account-log` written to a file; proposal).

### meteora (4 of 5 kept)

Today these reads share one filter type; each row keeps what that read uses (proposal).

| Intent | Bounds | Returns |
| --- | --- | --- |
| `meteora.pool` | `pool` | One pool |
| `meteora.pools` | — · A: `assets`, `search`, `cursor`, `limit` | Pools |
| `meteora.position` | `position` | One position |
| `meteora.positions` | `account` · A: `pool`, `cursor`, `limit` | The wallet's positions |

Dropped: `meteora.quote` (it previews a swap or a position action; use `preview` on that intent).

### morpho (4 of 4 kept)

`network` is required as today. An `account` given with it must be on that network.

| Intent | Bounds | Returns |
| --- | --- | --- |
| `morpho.positions` | `network` · A: `account`, `vault`, `asset`, `block_number`, `cursor`, `limit` | Shares, underlying backing, withdrawal capacity and earnings |
| `morpho.rewards` | `network` · A: `account`, `vault`, `assets` | Reward rates, and pending, claimable and claimed rewards of a wallet |
| `morpho.vault` | `network`, `vault` · A: `account`, `block_number` | One vault: allocations, fees, liquidity and whether GoFin can write to it |
| `morpho.vaults` | `network` · A: `asset`, `cursor`, `limit` | Listed vaults by network and underlying asset |

### papertrade (6 of 6 kept)

Today these reads take no account because one Papertrade account is enrolled; here they name it (proposal).

| Intent | Bounds | Returns |
| --- | --- | --- |
| `papertrade.account` | `account` | The Papertrade account |
| `papertrade.history` | `account` · A: `since_ms` | Recent trade history |
| `papertrade.liquidation` | `position` · A: `since_block` | A keeper liquidation of one position and its PAPER award |
| `papertrade.positions` | `account` | Open positions |
| `papertrade.staking` | `account` | PAPER staking and reward state |
| `papertrade.trading_state` | — | Markets, trading limits and the minimum PAPER stake |

### wallet (5 of 5 kept)

EVM and Solana wallets; the two allowance reads are EVM only.

| Intent | Bounds | Returns |
| --- | --- | --- |
| `wallet.allowance` | `account`, `asset`, `spender` | A spender's allowance for one token |
| `wallet.balances` | `account` | Native and token holdings |
| `wallet.permit2.allowance` | `account`, `asset`, `spender` | A spender's Permit2 allowance and nonce |
| `wallet.receipt` | `account`, `transaction_hash` | Inclusion state of one transaction |
| `wallet.token` | `account`, `asset` | A token contract's identity and display metadata |

### pancakeswap, ramses, sushi, uniswap (4 of 4 kept)

One quote read each. They stay beside `preview` because they price a swap without the funds to make it.

| Intent | Bounds | Returns |
| --- | --- | --- |
| `pancakeswap.quote` | `account`, `input_asset`, `input_amount`, `output_asset` · A: `fee_tier` | Quote for an exact-input swap, per reviewed fee tier |
| `ramses.quote` | `account`, `input_asset`, `input_amount`, `output_asset` · A: `tick_spacing` | Quote for an exact-input swap in one reviewed pool |
| `sushi.quote` | `account`, `input_asset`, `input_amount`, `output_asset` · A: `fee_tier` | Quote for an exact-input swap, per reviewed fee tier |
| `uniswap.quote` | `account`, `input_asset`, `input_amount`, `output_asset` · A: `route`, `max_slippage_bps`, `max_price_impact_bps` | Quote for an exact-input swap, comparing AMM and UniswapX routes |
## 5. Differences from the intent model draft

Where this document departs from sections 2, 4, 5, 8 and 9 of the [intent model](intent-model.md), and why.

| # | Intent model | Here | Why |
| --- | --- | --- | --- |
| 1 | "Operation" is what the caller submits. | Intent and action; an operation is what the broker sends. | The architecture's vocabulary. |
| 2 | Bound names with dots: `input.account`. | Flat names: `input_account`. | One name serves as Rust field, flag and JSON key. |
| 3 | Accounts are `<venue>:<identifier>`, often an address. | Own accounts are named by connection; other recipients by `<network>:<address>`. | Decided for this draft. |
| 4 | A saved-address label is the bound; GoFin resolves it to the address (2.1). | The address is the bound; GoFin finds the saved entry. | Follows from 3: a recipient is always an address. |
| 5 | What the intent leaves open is "chosen by the agent" (2.4, 2.6, section 8 notes). | The caller submits the intent itself, so what it leaves open is derived by GoFin and shown in the terms. | There is no second, agent-built payload. |
| 6 | No price protection; minimum outputs, fee caps and slippage are deferred as bound fields (2.6, section 10). | They are additional bounds on every intent that has them today. | Protections that today's inputs require cannot disappear; they become optional with a derived value. |
| 7 | Execution preferences are not intent fields (2.6, section 10). | Pool, fee tier, route, time in force and post-only are additional bounds. | The caller needs a way to select them, since no agent payload carries them. |
| 8 | A token approval is a separate intent; approve + swap is deferred (8.4, 8.7, 8.8, section 10). | The approval is an operation of the intent that needs it, the share approval of the Morpho exits included. | Multi-operation intents are in the architecture. |
| 9 | `papertrade.funding_continue` is its own step; the compound withdrawal is deferred (8.1, section 10). | One intent, two operations. | As 8. |
| 10 | A trade intent means "trade up to `input_amount`" with several orders, and covers cancelling its own orders (section 5). | One order intent places one order. A cancel is its own intent. | An intent's operations are a fixed list; several orders decided along the way are a plan. |
| 11 | Batch order entries are execution methods of an order intent (2.4). | The same, and the caller's contract has no batch at all. Batch cancels become a list bound. | Each intent is one command. |
| 12 | `swap.execute`, `binance.spot-order` and `kraken.withdraw-funds` have rows (8.1, 8.4, 8.5). | Dropped or merged as duplicates. | Decided for this draft. |
| 13 | `krakenfutures.withdrawal`: `output_account` implied (8.3). | Required. | The transfer is executed only when credited, so the destination must be an account GoFin can read. |
| 14 | `kraken.deposit` and `coinbase.deposit` use an address claimed or created beforehand by another intent (8.2). | Creating the address is the deposit's first operation, not needed when one exists. The standalone intents stay. | A prerequisite belongs to the intent that needs it. |
| 15 | `morpho.rewards.claim` takes only `input_account` (8.10). | Plus `reward_assets`, additional. | The token list is a required input today; it becomes a selection. |
| 16 | `papertrade.close` has the full order tuple (8.6). | It names `positions` and closes whole positions. | Today's only input is the list of positions. |
| 17 | `jupiter.perps.decrease_market` has the order tuple (8.6). | `output_asset` is the token paid out, not the quote side; `position` (required) says which position, and so which side, is reduced. | Today's input names the payout token; a wallet can hold two matching short positions. |
| 18 | `aave.borrow`: `min_health_factor` optional (8.7). | The same, although it is a required input today; when absent GoFin enforces none and shows the projected health factor in the terms (2.7). | Required protections become additional bounds; a health factor is a human preference with nothing to derive it from. |
| 19 | Lending risk limits on Kamino are one field, `risk_limits` (8.7). | Three flat bounds, the same as Aave's. | Flat names. |
| 20 | An intent's own upper bound must not exceed `input_amount` (2.6). | Those upper bounds are dropped. | They repeat `input_amount` once the caller submits the intent directly. |
| 21 | Amounts follow today's inputs, some in atomic units. | Decimal strings in the asset's own units everywhere. | One form for exact quantities. |
| 22 | Kraken's withdrawal may be verified at the venue only (decisions log: `verificationRequirement` left to the agent). | A withdrawal is executed only when credited at the destination; one to a network GoFin cannot read is refused. | Decided for this draft. |
| 23 | Section 9.1 proposes schemas for vault, earn, staking and margin intents. | Used as proposed and marked. | No later source. |
| 24 | Section 9.2 lists approvals, edits, cancels, settings, wrap and unwrap, and bridges as not discussed. | Each has a first proposal (2.11 to 2.16). | Every entry of today's catalog needed a place. |
| 25 | `papertrade.open` has the order tuple, and `input.amount` bounds the notional (2.5, 8.6). | `margin` and `leverage` are required; there is no `input_amount`, and the notional is derived and shown. | Today's inputs are a margin and a whole-number leverage; there is no notional. |
| 26 | Order intents always carry `order_type`, and perpetual intents `position_effect` (2.4, 2.5, 8.5, 8.6). | Absent where the action fixes them. | A bound with one possible value bounds nothing. |
| 27 | On a Binance futures order, leverage and margin type "must already match"; no field says what (8.6). | `leverage` and `margin_mode` are additional bounds: the values the account is expected to have. | Today's check, kept. |
| 28 | After authorization, execution verifies only that the payload is the authorized candidate (section 4). | Before every send the broker also checks the payload against the authorized terms, counting what the intent already used. | One authorization covers several operations and attempts. |

## 6. Open questions for the human

The numbers are the ones the sections above refer to, not an order of importance. Decide first: 1 to 5, then 11, 13, 21 and 28, because the rest depend on them or are small.

1. **Resolved (2026-12-03):** Same rules under Touch ID and Yolo: conservative derived defaults for slippage/output floors (50 bps; 100 bps for `morpho.withdraw`), fees/rent (1.5×–2× network, 1.0×/1.1× venue, exact rent) and execution defaults (`GTC`/`IOC`, 5–10 min deadline, even DLMM spread); venue-uncapped fees/proceeds disclosed in `Terms.disclosures`; lending risk bounds unenforced when omitted with `ProjectedHealthFactor` disclosed.
2. How is an order sized when the venue's unit is not the asset given (a market buy on a base-sized venue, a market long, a reduction of a short, Jupiter Perps in USD)? Here GoFin converts `input_amount` at the current price in preparation and shows the size in the terms.
3. **Resolved (2026-12-03):** Per-intent-class authorization TTL (15m ordinary; 24h `papertrade.withdraw` and CCTP `bridge.execute`; 14d canonical L2→L1 bridge withdrawals). Withdrawals to networks GoFin cannot read are allowed and complete on source-venue finality with `destination_reference: unknown` and `DestinationNotObservable` disclosed. `reauthorize` stays dropped; `continue` takes no revised bounds.
4. **Resolved (2026-12-03):** Optional `--reference <ref>` hint on `observe`; treated as untrusted and verified externally before recording an observation.
5. Which bridge routes can GoFin prepare end to end before the first send? A later operation is built from an earlier one's result (a proof, an attestation), so only its prerequisites can be checked beforehand.
6. Should a cancel take a list of orders, so that several cancels need one authorization? (One order per order intent is not open: it follows from an intent's fixed list of operations.)
7. Should a cancel reach orders GoFin did not place on every venue? Here it newly does on Binance, and still does not on the three Coinbase products and on Jupiter Perps limit requests.
8. After an edit, which intent's outcome follows the order: the edit's, whose result has no fills, or the placing intent's, whose terms no longer describe the order?
9. How are amounts of tokenized stocks (xStocks) stated: in base or in rebased units, and who chooses? Today `denomination` and `rebase_multiplier` say it.
10. Should the two invalidate-nonce intents later become part of `continue` on the intent that sent the transfer?
11. Builder-fee approval and Papertrade session keys: execution intents, admin system intents, or removed? `builder_fee` on Hyperliquid orders depends on the answer.
12. Iceberg orders and Kraken spot margin exist today and are absent here: is that acceptable for the first catalog? (TWAP orders, take-profit, stop-loss and trigger order types are absent too, but the intent model already defers them.)
13. With the raw Coinbase reads dropped, which data only they reach should get typed reads? Lost here: products and order books on Coinbase Exchange; instruments and their quotes on Coinbase International; futures (CFM) positions and balances; candles and tickers; margin status; orders that are not open on Coinbase and Coinbase International.
14. Are portfolios and profiles removed, and do `coinbase.move-portfolio-funds` and the portfolio reads stay if they are?
15. Are Hyperliquid's three abstraction settings and Kraken Futures' subaccount trading switch execution intents, as proposed?
16. Should intents with identical bounds at one venue merge (`binance.futures.transfer` into `binance.transfer`, `krakenfutures.sub-account-transfer` into `krakenfutures.transfer`, the two Binance cancels)?
17. Are the proposed names right (`binance.order`, `kraken.withdraw`, `kraken.edit`, `<venue>.cancel`, `kraken.create-deposit-address`, the two Kraken withdrawal-address names, the three new Coinbase reads, the bounds `trigger_direction` and `intent`), beside names that stay as today?
18. `aave.mcp.tools` publishes reads at run time and the catalog is compiled: drop it, or give the Aave MCP reads fixed definitions?
19. Value spelling: how are asset and amount pairs and lists written? (An on-chain asset is its exact address, as the intent model has it; a symbol does not stand for one.)
20. Is `network` acceptable as a bound where the account does not determine it (`kraken.create-deposit-address`, `binance.deposit-address`, reads without an account)?
21. **Resolved (2026-12-03):** `daemon start`/`stop` and standalone `skill install`/`update`/`remove` are dropped; `skill.inspect` is served locally by the CLI's Settings manager via `lib_user_state`.
22. Can GoFin choose a Ramses pool and a Meteora pool itself, or do `tick_spacing` and `pool` stay required?
23. Kraken marks two requests deprecated: `kraken.wallet-transfer` is kept and `kraken.cancel-withdrawal` dropped. Right for both?
24. Bridges: is losing a Solana source acceptable?
25. Coinbase's Travel Rule data on a withdrawal: a bound, details stored with the destination, or left out?
26. Should `intents.list` also list finished intents, as `gofin operations` does today?
27. Should every EVM intent that approves a token also carry `erc20.reset_allowance`, as the bridge does today, so that a token that refuses to change a non-zero allowance needs no separate `wallet.approve` first?
28. **Resolved (2026-12-03):** Tagged enums inside `Bounds` where the discriminator is a bound (`order_type`: `Market` vs `Limit { output_amount }`; `margin_mode`: `Cross` vs `Isolated { max_leverage }`). Separate actions where the discriminator is hidden in an account or pool type (`hyperliquid.spot.order` / `hyperliquid.perp.order`; `meteora.dlmm.position.open` / `meteora.damm.position.open`).

## 7. Coverage

Every entry of today's catalog (566) and every CLI command (38 public, 12 hidden) has one place above.

| Today | Count | Kept under today's name | Renamed, merged or split | Not carried over | Deferred or undecided |
| --- | --- | --- | --- | --- | --- |
| Writes that need approval | 128 | 98 | 18, into 12 actions | 7 | 5 deferred |
| Human-only venue configuration | 40 | 12 execution intents | 2 renamed execution intents; 2 into 1 system intent | 21 | 3 to be audited |
| Reads | 398 | 196 | 11 lose a version suffix; 3 raw Coinbase reads become typed reads | 188 | — |
| **Catalog** | **566** | **306** | **36** | **216** | **8** |
| CLI commands, public | 38 | 6 become commands; 18 become intents | 4 merged | 10 | 0 |
| CLI commands, hidden | 12 | — | — | 12 | — |

Each row adds up: 98 + 18 + 7 + 5 = 128; 12 + 4 + 21 + 3 = 40; 196 + 14 + 188 = 398; 306 + 36 + 216 + 8 = 566; 24 + 4 + 10 = 38.

The 16 merged writes (8 actions) and 2 split writes (4 actions):

| Proposed action | Today's entries |
| --- | --- |
| `kraken.withdraw` | `kraken.create-funding-withdrawal-v1`, `kraken.withdraw-funds` |
| `papertrade.withdraw` | `papertrade.withdraw`, `papertrade.funding_continue` |
| `binance.order` | `binance.spot.order-place`, `binance.spot-order` |
| `coinbase.cancel` | `coinbase.cancel-order`, `coinbase.cancel-orders` |
| `hyperliquid.cancel` | `hyperliquid.orders.cancel`, `hyperliquid.orders.cancel_batch` |
| `kraken.cancel` | `kraken.cancel-order`, `kraken.cancel-order-batch` |
| `kraken.edit` | `kraken.amend-order`, `kraken.edit-order` |
| `kraken.create-deposit-address` | `kraken.claim-funding-deposit-address-v1`, `kraken.create-deposit-address-legacy` |
| `hyperliquid.spot.order`, `hyperliquid.perp.order` | `hyperliquid.orders.place` (split) |
| `meteora.dlmm.position.open`, `meteora.damm.position.open` | `meteora.position.open` (split) |

The two invalidate-nonce entries are among the 98 kept.

What "not carried over" holds:

| Group | Count | Entries |
| --- | --- | --- |
| Writes: duplicates | 2 | `swap.execute`, `bridge.transfer` |
| Writes: batches, not intents | 4 | `kraken.add-order-batch`, `hyperliquid.orders.batch`, `krakenfutures.send-batch-order`, `hyperliquid.orders.edit_batch` |
| Writes: deprecated by the venue | 1 | `kraken.cancel-withdrawal` |
| Human-only: out of scope | 13 | Referral, vault creation, assignment-program and RFQ settings, reports, exports (2.16) |
| Human-only: portfolios and profiles | 7 | 2.16 |
| Human-only: no longer needed | 1 | `kraken.update-funding-address-v1` |
| Reads: raw Coinbase endpoint reads | 163 | 55 Coinbase, 70 Coinbase Exchange, 38 Coinbase International |
| Reads: deprecated by Kraken | 10 | 7 Kraken, 3 Kraken Futures |
| Reads: replaced by `preview` | 4 | `coinbase.preview-order`, `kamino.quote`, `kamino.lending.quote`, `meteora.quote` |
| Reads: replaced by `observe` and `continue` | 2 | `bridge.status`, `bridge.recovery` |
| Reads: out of scope with their writes | 6 | Report, export, assignment-program and RFQ reads |
| Reads: duplicates | 2 | `hyperliquid.time`, `krakenfutures.account-log-csv` |
| Reads: published at run time | 1 | `aave.mcp.tools` |

The groups add up to 7 writes, 21 human-only entries and 188 reads.

The five deferred writes are `hyperliquid.orders.twap`, `hyperliquid.orders.twap_cancel`, `jupiter.perps.tpsl.create`, `jupiter.perps.tpsl.cancel` and `jupiter.perps.tpsl.update`. The three raw Coinbase reads that become typed reads are the two order lists and the CFM margin setting (section 4).

What the catalog would hold:

| Kind | Count | From |
| --- | --- | --- |
| Execution intents | 124 | 110 from today's writes (98 kept, 8 merged actions, 4 split actions), 14 from human-only configuration |
| Information intents | 211 | 210 reads and `intents.list` |
| Discovery intents | 2 | `capabilities`, `explain` |
| System intents | 13 | 11 from section 3, plus removing a subaccount and `uninstall`, which the architecture adds |
| System reads | 5 | `yolo.status`, `connections.list`, `status`, `analytics.status`, `skill.inspect` |

Execution intents per family: withdrawals 6, deposits 5, transfers 9, swaps 6, exchange orders 8, perpetuals 12, lending 9, vaults and yield 11, liquidity 7, claims 3, token approvals 2, wrap and unwrap 2, bridges 1, cancels 13, edits 6, account settings and safety switches 24. They add up to 124.
