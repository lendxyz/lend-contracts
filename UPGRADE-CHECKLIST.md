# Upgrade checklist: Factory, Rewards, opLEND, OpLendWallet

Scope: Ethereum (Factory, opLEND, Rewards, OpLendWallet), Arbitrum / Base / BSC / Polygon / Sonic / Linea (opLEND beacon,
Rewards). Plume is out of scope (network to be deprecated).

## On-chain state (snapshot 2026-11-30)

| Item | Value |
|---|---|
| Factory owner (Ethereum) | Lend Safe `0xC11f4C91a201461a22EEE735E7EF6f07cdecEcbF` |
| Factory `voidNonce` selector | not routed on Ethereum **nor Sepolia**: neither is upgraded yet |
| Ethereum opLEND beacon | `0x65c0cb309467C4D964Cb30f21C4869106BC41980`, owned by the factory |
| Ethereum ops 1–4 | all legacy `LendOperationV1` (no beacon proxy) |
| Rewards owner (7 chains in scope) | Lend Safe |
| opLEND beacons on Arbitrum / Base / BSC / Polygon / Sonic / Linea | owned by the Lend Safe |
| OpLendWallet owner | Ethereum: Lend Safe, Sepolia: `tnOwner` `0x5Ea84Ad53887CFc467D27e14B6F9EEb5a1C8a283` |
| Safe threshold | 2 on every chain |
| Safe nonce | ETH 316, ARB 30, BASE 35, BSC 31, POL 50, SONIC 50, LINEA 31 |
| Safe queues | nothing pending at or above the current nonce (stale lower nonces only) |
| Ethereum `predepositsOpen(1..4)` | all `false` |

## 0. Code prerequisites

- [x] `FactoryUpgradeManifest`: `getAmountOutEur(uint256,uint256)` declared in `addedFunctions`.
- [x] opLEND upgrade reference: deployed version snapshotted as `src/legacy/opLend/LendOperationV2.sol:LendOperationV2`,
      `src/opLend.sol` tagged `@custom:oz-upgrades-from src/legacy/opLend/LendOperationV2.sol:LendOperationV2`.
- [x] `script/testnet/UpgradeOpLendWallet.s.sol` targets the Sepolia wallet (`Constants.TESTNET_OPLEND_WALLET`).
- [x] `upgrade-rewards-testnet` (Sepolia line) and `upgrade-oplend-wallet-testnet` run with `--skip-simulation`
      (Sepolia runs Glamsterdam).
- [x] Release commit frozen: `fd6507b` (feat(scripts): add upgrade oplend script for testnet; contracts unchanged since
      `35ff97c`). The mainnet factory script requires the Sepolia factory to match the build exactly: any facet change
      after the Sepolia upgrade means upgrading Sepolia again. Before each step, `git diff --quiet fd6507b -- src script
      Makefile foundry.toml lib package-lock.json` must succeed.
- [x] `make tests` green.
- [x] `make abi` leaves `abis/` unchanged.
- [x] Environment: `ETHERSCAN_API_KEY` exported, `npm ci` done (`@openzeppelin/upgrades-core` 1.48.0 runs the OZ
      validation via ffi), `jq` / `curl` / `cast` on PATH, Ledger unlocked on the Ethereum app.
- [ ] OZ validation (upgrades-core 1.48.0) rejects build info that is not from a full compilation: every `forge script`
      using `Upgrades.*` must run right after `forge cache clean && forge clean && forge compile` (the `make` targets
      already do it; the manual commands below include it).

## 1. Sepolia rehearsal (required: the mainnet factory script checks Sepolia)

- [x] Factory: `make upgrade-factory-testnet pk=…`
  - Utils library + Admin / Getters / Invest / Operations deployed through CREATE2 (2026-11-30, nonces 796–800).
  - `diamondCut` (nonce 801, tx `0x26d0a055ac5349d83fb355df9d96829dbc80f90c10f937a04d004bc6a343beea`): first attempt
    failed gas estimation ("LibDiamondCut: New facet has no code", publicnode load balancer behind the deployments),
    resumed with `--resume --rpc-url https://sepolia.gateway.tenderly.co`. Contracts verified; the dry run reports
    "No change: the diamond matches the build".
  - If publicnode lags on a later Sepolia step ("block not found", missing code right after a deployment), rerun it with
    `--rpc-url https://sepolia.gateway.tenderly.co` (`--resume` for a script whose broadcast stopped midway).
- [x] opLEND: `make upgrade-oplend-testnet pk=…` (`script/testnet/UpgradeOpLend.s.sol`). Implementation
      `0x935d597938EBCA03a2d31277EB950aF9E27881eB` (tx `0xa5f905712a12659ea73cff30241d2e3c1dd735280543e53efce61c93716e3938`),
      beacon `0xafAE3c5E679e9E8E904d0b5065b3984f3410E235` updated by the factory
      (tx `0x25d5fc230e4fd8d5606a3339908fa2f2e5aeac21b9980a6f5e0a0af37d446348`). Previous implementation
      `0x32212e0cDe995C6879504609E209d4E2614a5D8a`.
- Rewards and OpLendWallet ran on the Tenderly gateway instead of the `make` targets: `Upgrades.upgradeProxy` deploys
  the implementation, then `upgradeToAndCall` checks its `proxiableUUID` in the next tx, which publicnode can estimate on
  a node behind the deployment.
- [x] Rewards: proxy `0xaF01B9B350D3b27f70F383eBC7dA1b5F96cF57Aa` → implementation
      `0x014c526a63b04f70cd2132f414583f55456c3318` (tx `0xadfb55c1af4c8f6226e068ad9c91436cddf3acd86cbac6807a7c8ae7b5ee5202`).
- [x] OpLendWallet: proxy `0xfC12466C33cFfD651dF352C815CDD9CC5aCc6D59` → implementation
      `0xd7f44423f2e32885c425f47a181669b01f650ab8` (tx `0x2750c07ffb4d05602d9c1204c77a1325bf207e4b3ae5c110dce15e51077a647d`).
- [x] Sepolia smoke tests (2026-11-30, one-off script, not committed), all passed on test operation 18
      `0x74D7CD8B3002633b2a6abf4cB80D3952633FBEE8` (beacon proxy, canceled at the end):
  - factory `voidNonce`: owner and signed paths, replay refused, non-owner without signature refused
  - operation is a proxy of the factory beacon; `getAmountOutEur`; `fiatInvest` refused before start (`OpNotStarted`)
  - opLEND `voidNonce` through `opLendVoidNonce` and signed; replay refused; `whitelistUser` with a voided nonce
    refused; `opLendVoidNonce` on legacy op 17 reverts
  - wallet `voidNonce`: owner and signed paths, replay refused
  - `invest` / `investEur`: `Invested` carries the asset (USDC, EURC) and the USD value; a nonce voided by
    `voidNonce` cannot invest
  - `refundUser` / `batchRefundUsers`: `Refunded(usdcAmount, eurcAmount, sharesRefunded)` per entry, USDC / EURC paid,
    shares burned
  - `fiatInvest` / `fiatRefund`: `Invested(asset = 0)`, `InvestedFiat`, `Refunded(0, 0, shares)`, `RefundedFiat`
  - `getAmountOutEur(17, 1000e6)` = `1e9` shares at `eurPerShares` `1e6`
- [x] Backend and indexer validated against Sepolia (see §5): operation 18's events cover the new `Invested`,
      `Refunded`, `RefundedFiat` and `NonceVoided` shapes.

## 2. Mainnet dry runs (no `--broadcast`: nothing signed nor sent)

```bash
forge cache clean && forge clean && forge compile
RPC=https://ethereum-rpc.publicnode.com
forge script script/mainnet/DeployFacetUpgrade.s.sol:DeployFacetUpgrade -vvv --rpc-url $RPC
forge script script/mainnet/UpgradeOpLend.s.sol:DeployOpLendImplementation --rpc-url $RPC
forge script script/mainnet/UpgradeRewards.s.sol:DeployUUPSImplementation --rpc-url $RPC
forge script script/mainnet/UpgradeOpLendWallet.s.sol:DeployUUPSImplementation --rpc-url $RPC
```

- [x] Factory plan (2026-11-30, commit `fd6507b`): deploy Admin `0x732c8f8406364D93fb76f0e2E2E0fD8fd48A4643`, Getters
      `0xb5B39aadaA91d56ec45D54Bd85BFaEe166Fe934E`, Invest `0x07F1DE33737D5CEA52A3a6AAE306F0E6468372D5`, Operations
      `0x1d59fa8c0b80840a85E50026E7e74C15b7307F19` (same CREATE2 addresses as Sepolia) and the `Utils` library
      `0x17084eB5b191BCd1810650044a4C4fF4AF81fEfE` (5 CREATE2 txs); cut +6 / −12 selectors; manifest, storage layout,
      Sepolia match and fork simulation pass. Rerun before §3 (2026-11-30): same plan, simulation passed (96 view calls
      unchanged), ~9.96M gas for the 5 CREATE2 deploys. The Sepolia match check forks the `sepolia` RPC of
      `foundry.toml` (publicnode): "vm.createSelectFork: … block not found" is its lag, nothing was broadcast, rerun.
- [x] opLEND, Rewards, OpLendWallet: OZ upgrade validation passes.

## 3. Mainnet: deploy implementations and propose Safe transactions

Each step deploys with `--ledger`, then proposes the Safe transaction signed with Ledger typed data. On the Ledger,
the domain and message hashes must match the ones logged by the script.

### Ethereum (the Makefile targets only run Ethereum; the other chains' lines are commented out)

- [ ] `make deploy-facet-upgrade-mainnet` → `diamondCut` (Safe nonce 316)
- [ ] `make upgrade-oplend-mainnet` → `factory.updateOpLendImplementation` (317)
- [ ] `make upgrade-rewards-mainnet` → Rewards `upgradeToAndCall` (318)
- [ ] `make upgrade-oplend-wallet-mainnet` → OpLendWallet `upgradeToAndCall` (319)

### Arbitrum, Base, BSC, Polygon, Sonic, Linea (opLEND beacon `upgradeTo` + Rewards upgrade)

One chain at a time: each propose step reads that chain's `broadcast/<script>/<chainId>/run-latest.json`.

| Chain | RPC |
|---|---|
| Arbitrum | `https://arbitrum-one-rpc.publicnode.com` |
| Base | `https://base-rpc.publicnode.com` |
| BSC | `https://bsc-rpc.publicnode.com` |
| Polygon | `https://polygon-bor-rpc.publicnode.com` |
| Sonic | `https://sonic-rpc.publicnode.com:443` |
| Linea | `https://linea-rpc.publicnode.com` |

```bash
HD="m/44'/60'/5'/0/0"; RPC=…
SENDER=$(cast wallet address --ledger --mnemonic-derivation-path "$HD")
forge cache clean && forge clean && forge compile
forge script script/mainnet/UpgradeOpLend.s.sol:DeployOpLendImplementation --slow --broadcast --ledger --hd-paths "$HD" --rpc-url $RPC --verify
LEDGER_HD_PATH="$HD" forge script script/mainnet/UpgradeOpLend.s.sol:ProposeOpLendUpgrade --broadcast --rpc-url $RPC --sender $SENDER
forge script script/mainnet/UpgradeRewards.s.sol:DeployUUPSImplementation --slow --broadcast --ledger --hd-paths "$HD" --rpc-url $RPC --verify
LEDGER_HD_PATH="$HD" forge script script/mainnet/UpgradeRewards.s.sol:ProposeUUPSUpgrade --broadcast --rpc-url $RPC --sender $SENDER
```

- [ ] Arbitrum
- [ ] Base
- [ ] BSC
- [ ] Polygon
- [ ] Sonic
- [ ] Linea

## 4. Safe execution (threshold 2, 16 transactions)

- [ ] For each transaction, check in the Safe UI: target, decoded calldata, consecutive nonces with no gap; run the
      built-in simulation.
- [ ] Second signer confirms, then execute.
- [ ] Execute the Ethereum `diamondCut` together with the backend and indexer release (§5).

## 5. Breaking changes for integrators (backend, indexer, frontend)

- [ ] `Invested` is now `(address indexed investor, uint256 indexed operationId, address indexed asset, uint256
      usdcAmount, uint256 sharesBought)`: new topic0, `usdcAmount` no longer indexed.
- [ ] `Refunded` is now `(address indexed investor, uint256 indexed operationId, uint256 indexed usdcAmount, uint256
      eurcAmount, uint256 sharesRefunded)`: new topic0; `usdcAmount` is the USDC refunded and `eurcAmount` the EURC
      refunded, each in its own units (no oracle conversion). `fiatRefund` emits both as `0`.
- [ ] `OperationFinished` amount is now divided by `1e6`.
- [ ] `refundUser` / `batchRefundUsers` have new selectors and arguments.
- [ ] New functions: `fiatRefund`, `voidNonce`, `opLendVoidNonce`, `getAmountOutEur`.
- [ ] New events: `RefundedFiat`, `NonceVoided`. New errors: `NonceAlreadyUsed`, `InsufficientEscrow`,
      `InsufficientShareBalance`.
- [ ] Removed: predeposit and gift functions, and the `Predeposit`, `Gifted`, `ClaimedOpToken`, `PredepositsOpen`,
      `PredepositsClosed` events.
- [ ] Rewards: `setRewardToken` removed.
- [ ] Backend signer produces the `"VOID_NONCE" ‖ contract ‖ chainid ‖ nonce` signatures (factory, opLEND, wallet).
- [ ] Before the cut removes `claimOpTokens`, confirm no unclaimed predeposit or gift balance remains: compare
      `Predeposit` / `Gifted` events with `ClaimedOpToken` since block 24290096 (needs an archive RPC or Etherscan, the
      public RPCs refuse archive log queries).
- [ ] Ethereum ops 1–4 are not upgradeable: the opLEND upgrade there only affects future operations, and
      `opLendVoidNonce(1..4)` always reverts.

## 6. Post-deploy verification

Run `cast` from outside the repo: inside it, the `[etherscan]` block of `foundry.toml` makes `cast call` fail
("found string mainnet, expected u64").

- [ ] Ethereum factory: the `DeployFacetUpgrade` dry run (§2) now reports an empty plan; `facetAddress(voidNonce)`
      is not zero.
- [ ] Every beacon's `implementation()` is the new opLEND implementation (Ethereum: `factory.opLendBeacon()`).
- [ ] ERC-1967 implementation slot of the 7 Rewards proxies and of the Ethereum OpLendWallet is the new
      implementation; state (`owner`, `backendSigner`, …) unchanged.
- [ ] Every implementation and facet verified on its explorer.
- [ ] Mainnet smoke tests: `getAmountOutEur`, owner `voidNonce` with a throwaway nonce.

## 7. Repo bookkeeping (as in commit `ba2922e`)

- [ ] Commit the `broadcast/` runs.
- [ ] Snapshot the deployed versions as legacy: `src/legacy/Factory/FactoryV4` (point `StorageMirrorLegacy` at it),
      `RewardsV3`, `OpLendWalletV2`, `LendOperationV3`, and bump every `oz-upgrades-from` tag.
- [ ] Empty `FactoryUpgradeManifest`: a stale declaration aborts the next upgrade.
- [ ] `DEPLOYMENTS.md`: unchanged (proxy addresses do not move).
