# Ledger derivation path of the signer, used by every Ledger target. Override with `make <target> hd="m/44'/60'/0'/0/0"`.
hd ?= m/44'/60'/5'/0/0

help:
	@echo 'Usage: make [TARGET] [EXTRA_ARGUMENTS]'
	@echo 'Targets:'
	@echo 'make install: installs required dependencies'
	@echo 'make install-toolbox: installs forge required toolchain'
	@echo 'make fmt: format code'
	@echo 'make tests: run tests'
	@echo 'make gas-report: get gas reports'
	@echo 'make coverage: show tests coverage'
	@echo 'make build: compile contracts'
	@echo 'forge cache clean && forge clean: clean build cache and forge cache'
	@echo 'make remappings: generate remappings links for dependencies'
	@echo 'make deploy-factory rpc=[your_rpc_url] pk=[your_private_key]: deploy factory'
	@echo 'make upgrade-factory-testnet pk=[your_private_key]: upgrade the Sepolia factory to the build (aborts unless the fork simulation passes)'
	@echo 'make upgrade-oplend-testnet pk=[your_private_key]: deploy a new opLEND implementation and point the Sepolia factory beacon at it (every upgradeable opLEND of Sepolia)'
	@echo 'make deploy-oft-mainnet pk=[your_private_key]: deploy opLend OFT'
	@echo 'make deploy-oft-testnet pk=[your_private_key]: deploy opLend OFT on sepolia testnet'
	@echo 'make deploy-rewards-mainnet pk=[your_private_key]: deploy rewards contract'
	@echo 'make deploy-rewards-testnet pk=[your_private_key]: deploy rewards contract on sepolia testnet'
	@echo 'make deploy-restitution-mainnet: deploy restitution contract'
	@echo 'make deploy-restitution-testnet pk=[your_private_key]: deploy restitution contract on sepolia testnet'
	@echo 'make abi: generate contract abis in the `abis` folder'
	@echo "Ledger targets: pass hd=[your_ledger_derivation_path] (default: $(hd))"
	@echo 'make deploy-facet-upgrade-mainnet: deploy the facets and init of the upgrade declared in FactoryUpgradeManifest, propose the diamond cut to the Safe (both runs abort unless the fork simulation passes)'
	@echo 'make deploy-oplend-beacon-mainnet rpc=[your_rpc_url]: deploy the opLEND implementation and its Safe-owned beacon on a chain without the factory (before deploy-oft-mainnet)'
	@echo 'make upgrade-oplend-mainnet: deploy a new opLEND implementation and propose the upgrade of every upgradeable opLEND of the chain to the Safe'

install:
	forge install && npm i

install-toolbox:
	curl -L https://foundry.paradigm.xyz | bash

fmt:
	forge fmt

tests:
	chmod +x test/check-storage.sh
	forge cache clean && forge clean
	forge test -vvv --fork-url https://ethereum-rpc.publicnode.com

gas-report:
	forge test --fork-url https://ethereum-rpc.publicnode.com --gas-report

coverage:
	forge coverage -vvv --fork-url https://ethereum-rpc.publicnode.com

build:
	forge cache clean && forge clean
	forge compile

clean:
	forge cache clean && forge clean

remappings:
	forge remappings > remappings.txt

deploy-factory-mainnet:
	forge script script/DeployFactory.s.sol:DeployFactory -vvvv --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://ethereum-rpc.publicnode.com --verify

deploy-factory-testnet:
	forge script script/DeployFactory.s.sol:DeployFactory -vvvv --slow --broadcast --private-key $(pk) --rpc-url https://ethereum-sepolia-rpc.publicnode.com --verify

deploy-facet-upgrade-mainnet:
	forge cache clean && forge clean
	forge compile
	forge script script/mainnet/DeployFacetUpgrade.s.sol:DeployFacetUpgrade -vvv --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://ethereum-rpc.publicnode.com --verify
	LEDGER_HD_PATH="$(hd)" forge script script/mainnet/DeployFacetUpgrade.s.sol:ProposeFacetUpgrade -vvv --broadcast --rpc-url https://ethereum-rpc.publicnode.com --sender $$(cast wallet address --ledger --mnemonic-derivation-path "$(hd)")

# Sepolia runs Glamsterdam (state-gas repricing); forge simulates Prague gas and under-limits every tx.
# --skip-simulation makes forge use the node's eth_estimateGas per tx instead.
upgrade-factory-testnet:
	forge script script/testnet/UpgradeFactory.s.sol:UpgradeFactoryTestnet -vvv --slow --skip-simulation --broadcast --private-key $(pk) --rpc-url https://ethereum-sepolia-rpc.publicnode.com --verify

# The beacon update is estimated right after the implementation deployment: the Tenderly gateway serves consistent state,
# publicnode's load balancer can answer from a node that has not seen the deployment yet.
upgrade-oplend-testnet:
	forge cache clean && forge clean
	forge compile
	forge script script/testnet/UpgradeOpLend.s.sol:UpgradeOpLendTestnet -vvv --slow --skip-simulation --broadcast --private-key $(pk) --rpc-url https://sepolia.gateway.tenderly.co --verify

deploy-oft-mainnet:
	forge script script/mainnet/DeployOFT.s.sol:DeployOFT --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://polygon-bor-rpc.publicnode.com --verify
  # If deploying on plume/blockscout setup
	# forge script script/mainnet/DeployOFT.s.sol:DeployOFT --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://rpc.plume.org --verify --verifier blockscout --verifier-url https://explorer.plume.org/api

deploy-oplend-beacon-mainnet:
	forge cache clean && forge clean
	forge compile
	forge script script/mainnet/DeployOpLendBeacon.s.sol:DeployOpLendBeacon --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url $(rpc) --verify

upgrade-oplend-mainnet:
	forge cache clean && forge clean
	forge compile
	# Ethereum: proposes `updateOpLendImplementation` on the factory
	forge script script/mainnet/UpgradeOpLend.s.sol:DeployOpLendImplementation --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://ethereum-rpc.publicnode.com --verify
	LEDGER_HD_PATH="$(hd)" forge script script/mainnet/UpgradeOpLend.s.sol:ProposeOpLendUpgrade --broadcast --rpc-url https://ethereum-rpc.publicnode.com
	# Other chains: proposes `upgradeTo` on the chain's beacon
	# Arbitrum
	# forge script script/mainnet/UpgradeOpLend.s.sol:DeployOpLendImplementation --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://arbitrum-one-rpc.publicnode.com --verify
	# LEDGER_HD_PATH="$(hd)" forge script script/mainnet/UpgradeOpLend.s.sol:ProposeOpLendUpgrade --broadcast --rpc-url https://arbitrum-one-rpc.publicnode.com
	# Base
	# forge script script/mainnet/UpgradeOpLend.s.sol:DeployOpLendImplementation --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://base-rpc.publicnode.com --verify
	# LEDGER_HD_PATH="$(hd)" forge script script/mainnet/UpgradeOpLend.s.sol:ProposeOpLendUpgrade --broadcast --rpc-url https://base-rpc.publicnode.com
	# BSC
	# forge script script/mainnet/UpgradeOpLend.s.sol:DeployOpLendImplementation --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://bsc-rpc.publicnode.com --verify
	# LEDGER_HD_PATH="$(hd)" forge script script/mainnet/UpgradeOpLend.s.sol:ProposeOpLendUpgrade --broadcast --rpc-url https://bsc-rpc.publicnode.com
	# Polygon
	# forge script script/mainnet/UpgradeOpLend.s.sol:DeployOpLendImplementation --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://polygon-bor-rpc.publicnode.com --verify
	# LEDGER_HD_PATH="$(hd)" forge script script/mainnet/UpgradeOpLend.s.sol:ProposeOpLendUpgrade --broadcast --rpc-url https://polygon-bor-rpc.publicnode.com
	# Sonic
	# forge script script/mainnet/UpgradeOpLend.s.sol:DeployOpLendImplementation --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://sonic-rpc.publicnode.com:443 --verify
	# LEDGER_HD_PATH="$(hd)" forge script script/mainnet/UpgradeOpLend.s.sol:ProposeOpLendUpgrade --broadcast --rpc-url https://sonic-rpc.publicnode.com:443
	# Linea
	# forge script script/mainnet/UpgradeOpLend.s.sol:DeployOpLendImplementation --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://linea-rpc.publicnode.com --verify
	# LEDGER_HD_PATH="$(hd)" forge script script/mainnet/UpgradeOpLend.s.sol:ProposeOpLendUpgrade --broadcast --rpc-url https://linea-rpc.publicnode.com

deploy-oft-testnet:
	forge script script/testnet/DeployOFT.s.sol:DeployOFTTestnet --slow --broadcast --private-key $(pk) --verify

deploy-rewards-mainnet:
	forge cache clean && forge clean
	forge script script/mainnet/DeployRewards.s.sol:DeployRewards --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://base-rpc.publicnode.com --verify
  # If deploying on plume/blockscout setup
	# forge script script/mainnet/DeployRewards.s.sol:DeployRewards --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://rpc.plume.org --verify --verifier blockscout --verifier-url https://explorer.plume.org/api

upgrade-rewards-mainnet:
	forge cache clean && forge clean
	forge compile
	# Ethereum
	forge script script/mainnet/UpgradeRewards.s.sol:DeployUUPSImplementation --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://ethereum-rpc.publicnode.com --verify
	LEDGER_HD_PATH="$(hd)" forge script script/mainnet/UpgradeRewards.s.sol:ProposeUUPSUpgrade --broadcast --rpc-url https://ethereum-rpc.publicnode.com
	# Arbitrum
	# forge script script/mainnet/UpgradeRewards.s.sol:DeployUUPSImplementation --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://arbitrum-one-rpc.publicnode.com --verify
	# LEDGER_HD_PATH="$(hd)" forge script script/mainnet/UpgradeRewards.s.sol:ProposeUUPSUpgrade --broadcast --rpc-url https://arbitrum-one-rpc.publicnode.com
	# Base
	# forge script script/mainnet/UpgradeRewards.s.sol:DeployUUPSImplementation --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://base-rpc.publicnode.com --verify
	# LEDGER_HD_PATH="$(hd)" forge script script/mainnet/UpgradeRewards.s.sol:ProposeUUPSUpgrade --broadcast --rpc-url https://base-rpc.publicnode.com
	# BSC
	# forge script script/mainnet/UpgradeRewards.s.sol:DeployUUPSImplementation --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://bsc-rpc.publicnode.com --verify
	# LEDGER_HD_PATH="$(hd)" forge script script/mainnet/UpgradeRewards.s.sol:ProposeUUPSUpgrade --broadcast --rpc-url https://bsc-rpc.publicnode.com
	# Polygon
	# forge script script/mainnet/UpgradeRewards.s.sol:DeployUUPSImplementation --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://polygon-bor-rpc.publicnode.com --verify
	# LEDGER_HD_PATH="$(hd)" forge script script/mainnet/UpgradeRewards.s.sol:ProposeUUPSUpgrade --broadcast --rpc-url https://polygon-bor-rpc.publicnode.com
	# Sonic
	# forge script script/mainnet/UpgradeRewards.s.sol:DeployUUPSImplementation --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://sonic-rpc.publicnode.com:443 --verify
	# LEDGER_HD_PATH="$(hd)" forge script script/mainnet/UpgradeRewards.s.sol:ProposeUUPSUpgrade --broadcast --rpc-url https://sonic-rpc.publicnode.com:443
	# Linea
	# forge script script/mainnet/UpgradeRewards.s.sol:DeployUUPSImplementation --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://linea-rpc.publicnode.com --verify
	# LEDGER_HD_PATH="$(hd)" forge script script/mainnet/UpgradeRewards.s.sol:ProposeUUPSUpgrade --broadcast --rpc-url https://linea-rpc.publicnode.com

upgrade-rewards-mainnet-no-safe:
	forge cache clean && forge clean
	forge compile
	forge script script/mainnet/UpgradeRewards.s.sol:UpgradeRewards --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://rpc.plume.org --verify --verifier blockscout --verifier-url https://explorer.plume.org/api

deploy-rewards-testnet:
	forge cache clean && forge clean
	forge compile
	forge script script/testnet/DeployRewards.s.sol:DeployRewardsTestnet --slow --broadcast --private-key $(pk) --verify

upgrade-rewards-testnet:
	forge cache clean && forge clean
	forge compile
	# Ethereum Sepolia (Glamsterdam: --skip-simulation, see upgrade-factory-testnet)
	forge script script/testnet/UpgradeRewards.s.sol:UpgradeRewards --slow --skip-simulation --broadcast --private-key $(pk) --rpc-url https://ethereum-sepolia-rpc.publicnode.com --verify
	# Arbitrum Sepolia
	# forge script script/testnet/UpgradeRewards.s.sol:UpgradeRewards --slow --broadcast --private-key $(pk) --rpc-url https://arbitrum-sepolia-rpc.publicnode.com --verify
	# Base Sepolia
	# forge script script/testnet/UpgradeRewards.s.sol:UpgradeRewards --slow --broadcast --private-key $(pk) --rpc-url https://base-sepolia-rpc.publicnode.com --verify
	# BSC Testnet
	# forge script script/testnet/UpgradeRewards.s.sol:UpgradeRewards --slow --broadcast --private-key $(pk) --rpc-url https://bsc-testnet-dataseed.bnbchain.org --verify
	# Polygon Amoy
	# forge script script/testnet/UpgradeRewards.s.sol:UpgradeRewards --slow --broadcast --private-key $(pk) --rpc-url https://polygon-amoy-bor-rpc.publicnode.com --verify

deploy-restitution-mainnet:
	forge cache clean && forge clean
	forge script script/mainnet/DeployRestitution.s.sol:DeployRestitution --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://ethereum-rpc.publicnode.com --verify

upgrade-restitution-mainnet:
	forge cache clean && forge clean
	forge compile
	forge script script/mainnet/UpgradeRestitution.s.sol:DeployUUPSImplementation --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://ethereum-rpc.publicnode.com --verify
	LEDGER_HD_PATH="$(hd)" forge script script/mainnet/UpgradeRestitution.s.sol:ProposeUUPSUpgrade --broadcast --rpc-url https://ethereum-rpc.publicnode.com

upgrade-restitution-mainnet-no-safe:
	forge cache clean && forge clean
	forge compile
	forge script script/mainnet/UpgradeRestitution.s.sol:UpgradeRestitution --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://ethereum-rpc.publicnode.com --verify

deploy-restitution-testnet:
	forge cache clean && forge clean
	forge compile
	forge script script/testnet/DeployRestitution.s.sol:DeployRestitutionTestnet --slow --broadcast --private-key $(pk) --verify

upgrade-restitution-testnet:
	forge cache clean && forge clean
	forge compile
	forge script script/testnet/UpgradeRestitution.s.sol:UpgradeRestitution --slow --broadcast --private-key $(pk) --rpc-url https://ethereum-sepolia-rpc.publicnode.com --verify

deploy-oracle-mainnet:
	forge cache clean && forge clean
	forge script script/mainnet/DeployOracle.s.sol:DeployOracle --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://ethereum-rpc.publicnode.com --verify

upgrade-oracle-mainnet:
	forge cache clean && forge clean
	forge compile
	forge script script/mainnet/UpgradeOracle.s.sol:DeployUUPSImplementation --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://ethereum-rpc.publicnode.com --verify
	LEDGER_HD_PATH="$(hd)" forge script script/mainnet/UpgradeOracle.s.sol:ProposeUUPSUpgrade --broadcast --rpc-url https://ethereum-rpc.publicnode.com

upgrade-oracle-mainnet-no-safe:
	forge cache clean && forge clean
	forge compile
	forge script script/mainnet/UpgradeOracle.s.sol:UpgradeOracle --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://ethereum-rpc.publicnode.com --verify

deploy-oracle-testnet:
	forge cache clean && forge clean
	forge compile
	forge script script/testnet/DeployOracle.s.sol:DeployOracleTestnet --slow --broadcast --private-key $(pk) --verify

upgrade-oracle-testnet:
	forge cache clean && forge clean
	forge compile
	forge script script/testnet/UpgradeOracle.s.sol:UpgradeOracle --slow --broadcast --private-key $(pk) --rpc-url https://ethereum-sepolia-rpc.publicnode.com --verify

deploy-oplend-wallet-mainnet:
	forge cache clean && forge clean
	forge script script/mainnet/DeployOpLendWallet.s.sol:DeployOpLendWallet --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://ethereum-rpc.publicnode.com --verify

upgrade-oplend-wallet-mainnet:
	forge cache clean && forge clean
	forge compile
	forge script script/mainnet/UpgradeOpLendWallet.s.sol:DeployUUPSImplementation --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://ethereum-rpc.publicnode.com --verify
	LEDGER_HD_PATH="$(hd)" forge script script/mainnet/UpgradeOpLendWallet.s.sol:ProposeUUPSUpgrade --broadcast --rpc-url https://ethereum-rpc.publicnode.com

upgrade-oplend-wallet-mainnet-no-safe:
	forge cache clean && forge clean
	forge compile
	forge script script/mainnet/UpgradeOpLendWallet.s.sol:UpgradeOpLendWallet --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://ethereum-rpc.publicnode.com --verify

deploy-oplend-wallet-testnet:
	forge cache clean && forge clean
	forge compile
	forge script script/testnet/DeployOpLendWallet.s.sol:DeployOpLendWalletTestnet --slow --broadcast --private-key $(pk) --verify

upgrade-oplend-wallet-testnet:
	forge cache clean && forge clean
	forge compile
	# Sepolia runs Glamsterdam: --skip-simulation, see upgrade-factory-testnet
	forge script script/testnet/UpgradeOpLendWallet.s.sol:UpgradeOpLendWallet --slow --skip-simulation --broadcast --private-key $(pk) --rpc-url https://ethereum-sepolia-rpc.publicnode.com --verify

set-peer-factory:
	forge script script/SetOpLendPeerFactory.s.sol:SetOpLendPeerFactory --slow --broadcast --private-key $(pk)

set-peer-oft-mainnet:
	forge script script/SetOpLendPeerOft.s.sol:SetOpLendPeerOft --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://rpc.plume.org

set-peer-oft:
	forge script script/SetOpLendPeerOft.s.sol:SetOpLendPeerOft --slow --broadcast --private-key $(pk)

deploy-faucet:
	forge script script/testnet/DeployFaucet.s.sol:DeployFaucet --slow --broadcast --private-key $(pk) --verify

deploy-usdc:
	forge script script/testnet/DeployDummyUSDC.s.sol:DeployDummyUSDC --slow --broadcast --private-key $(pk) --verify

deploy-adapter-mainnet:
	forge script script/mainnet/Deploy1InchAdapter.s.sol:Deploy1InchAdapter --slow --broadcast --ledger --hd-paths "$(hd)" --rpc-url https://ethereum-rpc.publicnode.com --verify

deploy-adapter-testnet:
	forge script script/testnet/Deploy1InchAdapter.s.sol:Deploy1InchAdapter --slow --broadcast --private-key $(pk) --verify

playground:
	forge script script/pg.s.sol:Playground

abi:
	mkdir -p abis
	forge inspect src/Factory/interfaces/IFactory.sol:ILendFactory abi --json > ./abis/IFactory.json
	forge inspect src/opLend.sol:LendOperation abi --json > ./abis/opLend.json
	forge inspect src/Rewards.sol:LendRewards abi --json > ./abis/Rewards.json
	forge inspect src/Restitution.sol:LendRestitution abi --json > ./abis/Restitution.json
	forge inspect src/PriceOracle.sol:PriceOracle abi --json > ./abis/PriceOracle.json
	forge inspect src/OpLendWallet.sol:OpLendWallet abi --json > ./abis/OpLendWallet.json
	forge inspect src/testnet/Faucet.sol:LendFaucet abi --json > ./abis/Faucet.json
