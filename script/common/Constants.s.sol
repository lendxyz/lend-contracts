// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.27;

import {LendMultisig} from "script/common/LendMultisig.s.sol";
import {ILendFactory} from "src/Factory/interfaces/IFactory.sol";

contract Constants {
    address public tnOwner = address(0x5Ea84Ad53887CFc467D27e14B6F9EEb5a1C8a283);
    address public multisigAddress = LendMultisig.SAFE;
    address public aymAddress = address(0xa036e0f94689B7Bbe514527482EA3D9B412Db9Cf);

    struct FactoryConstructorArgs {
        address eurUsdOracle;
        address lzEndpoint;
        address usdc;
        address backendSigner;
        address admin;
        address eurc;
    }

    FactoryConstructorArgs public mnFactArgs = FactoryConstructorArgs(
        address(0xb49f677943BC038e9857d61E7d053CaA2C1734C1), // chainlink EUR/USD oracle
        address(0x1a44076050125825900e736c501f859c50fE728c), // lzEndpoint - Ethereum mainnet
        address(0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48), // usdc - Ethereum mainnet address
        address(0x499603A70DC410c50A435D0Cd40C656bef4685FD), // backendSigner
        aymAddress,
        address(0x1aBaEA1f7C830bD89Acc67eC4af516284b1bC33c) // eurc - Ethereum mainnet address
    );

    FactoryConstructorArgs public tnFactArgs = FactoryConstructorArgs(
        address(0x1a81afB8146aeFfCFc5E50e8479e826E7D55b910), // chainlink EUR/USD oracle
        address(0x6EDCE65403992e310A62460808c4b910D972f10f), // lzEndpoint - Sepolia
        address(0x73DC60bb3f14852fF727C6C67B187e61A7BB26E8), // usdc - DummyUSDC address
        tnOwner, // backendSigner - Sepolia testnet deployer address
        tnOwner, // admin - Sepolia testnet deployer address
        address(0x08210F9170F89Ab7658F0B5E3fF39b0E03C594D4) // eurc - Circle EURC on Sepolia
    );

    function getLzEndpointMainnet() public view returns (address) {
        // Sonic
        if (block.chainid == 146) {
            return address(0x6F475642a6e85809B1c36Fa62763669b1b48DD5B);
        }

        // Plume
        if (block.chainid == 98866) {
            return address(0xC1b15d3B262bEeC0e3565C11C9e0F6134BdaCB36);
        }

        return address(0x1a44076050125825900e736c501f859c50fE728c);
    }

    function getMainnetUsdcAddress() public view returns (address) {
        // Ethereum
        if (block.chainid == 1) {
            return address(0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48);
        }

        // Arbitrum
        if (block.chainid == 42161) {
            return address(0xaf88d065e77c8cC2239327C5EDb3A432268e5831);
        }

        // Base
        if (block.chainid == 8453) {
            return address(0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913);
        }

        // BSC
        if (block.chainid == 56) {
            return address(0x8AC76a51cc950d9822D68b83fE1Ad97B32Cd580d);
        }

        // Polygon
        if (block.chainid == 137) {
            return address(0x3c499c542cEF5E3811e1192ce70d8cC03d5c3359);
        }

        // Sonic
        if (block.chainid == 146) {
            return address(0x29219dd400f2Bf60E5a23d13Be72B486D4038894);
        }

        // Plume
        if (block.chainid == 98866) {
            return address(0x222365EF19F7947e5484218551B56bb3965Aa7aF);
        }

        // Linea
        if (block.chainid == 59144) {
            return address(0x176211869cA2b568f2A7D4EE941E073a821EE1ff);
        }

        revert("Unknown chain id");
    }

    function getTestnetUsdcAddress() public view returns (address) {
        // Sepolia
        if (block.chainid == 11155111) {
            return address(0x73DC60bb3f14852fF727C6C67B187e61A7BB26E8);
        }

        // Base Sepolia
        if (block.chainid == 84532) {
            return address(0x8cE18070660B07e5392E6072463710BFEd16f92f);
        }

        // Arbitrum Sepolia
        if (block.chainid == 421614) {
            return address(0xd960fbD1217EF083bf1F56719515d5eDC89832E6);
        }

        // Amoy
        if (block.chainid == 80002) {
            return address(0x3eC9eAE6c5965c814f47B562Ac10b64cf428d71A);
        }

        // BSC Testnet
        if (block.chainid == 97) {
            return address(0x7101aE81F8EBfa0ecAA806033aae64BdC0817c35);
        }

        revert("Unknown chain id");
    }

    function getMainnetRewardsAddress() public view returns (address) {
        // Ethereum
        if (block.chainid == 1) {
            return address(0xEf4e73216356f10Ebf0E0061187e0fb8ADfAa3c6);
        }

        // Arbitrum
        if (block.chainid == 42161) {
            return address(0x31272a2028619A916BAfBB46028F0D51bb865973);
        }

        // Base
        if (block.chainid == 8453) {
            return address(0xAe55602E0bf8A7364baF518956069d8d3E4aA16B);
        }

        // BSC
        if (block.chainid == 56) {
            return address(0xa0Dc88318eCa43cc2a0c3c2f46a8FF7860fC8D4c);
        }

        // Polygon
        if (block.chainid == 137) {
            return address(0xDF4aACF64675298b3a4de0109b63A598a5Bb42F2);
        }

        // Sonic
        if (block.chainid == 146) {
            return address(0xAC3FC66A4BfA086B9f888cDb6e5f46bA7459E517);
        }

        // Plume
        if (block.chainid == 98866) {
            return address(0xDF4aACF64675298b3a4de0109b63A598a5Bb42F2);
        }

        // Linea
        if (block.chainid == 59144) {
            return address(0xAC3FC66A4BfA086B9f888cDb6e5f46bA7459E517);
        }

        revert("Unknown chain id");
    }

    function getTestnetRewardsAddress() public view returns (address) {
        // Sepolia
        if (block.chainid == 11155111) {
            return address(0xaF01B9B350D3b27f70F383eBC7dA1b5F96cF57Aa);
        }

        // Arbitrum Sepolia
        if (block.chainid == 421614) {
            return address(0xA4ba6Ce1eBA10cE307D5695e671E2d4883429F6D);
        }

        // Base Sepolia
        if (block.chainid == 84532) {
            return address(0x1bEfF2A64780c0946B008436f68189707C51A9be);
        }

        // BSC Testnet
        if (block.chainid == 97) {
            return address(0x9291075065379d044A99306028Db70f0A24C9706);
        }

        // Amoy
        if (block.chainid == 80002) {
            return address(0x8cE18070660B07e5392E6072463710BFEd16f92f);
        }

        revert("Unknown chain id");
    }

    address internal constant MAINNET_RESTITUTION = address(0x3F74caB9C259C8F7F797A3F50beCC913E86175B2);
    address internal constant TESTNET_RESTITUTION = address(0x47570B8b52c462e6D0b4Dc832A96268E95E36999);

    function getMainnetRestitutionAddress() public pure returns (address) {
        return MAINNET_RESTITUTION;
    }

    function getTestnetRestitutionAddress() public pure returns (address) {
        return TESTNET_RESTITUTION;
    }

    address internal constant MAINNET_FACTORY = address(0xbfbAff7afE2beA4fD130C4965B6eb28bd1DA4061);
    address internal constant TESTNET_FACTORY = address(0x2d5B2288b0Ec1A817ACb9DEe318A9089aAF26511);

    address internal constant MAINNET_ORACLE = address(0xf67800302318D0B4f34dCAE98F3aAb129D76856C);
    address internal constant MAINNET_OPLEND_WALLET = address(0x5Be7FF28AE03FD76e0765b758205A3fA20347424);
    address internal constant TESTNET_OPLEND_WALLET = address(0xfC12466C33cFfD651dF352C815CDD9CC5aCc6D59);

    /// @dev OZ upgrades validation of the opLEND implementation, LayerZero upgradeable OApp by-design exceptions:
    ///      - its constructor sets the endpoint and decimal conversion rate as implementation immutables.
    ///      - `__OFTCore_init` initializes OAppSender/OAppReceiver through their `_unchained` initializers, which the
    ///        validator reports as missing and out of order.
    string internal constant OPLEND_UNSAFE_ALLOW =
        "constructor,state-variable-immutable,missing-initializer-call,incorrect-initializer-order";

    /// @notice Beacon of the upgradeable opLEND: owned by the factory on Ethereum, by the Lend Safe elsewhere.
    function getOpLendBeaconAddress() public view returns (address) {
        // Ethereum: created by the factory on its first `updateOpLendImplementation`.
        if (block.chainid == 1) {
            address beacon = ILendFactory(MAINNET_FACTORY).opLendBeacon();
            require(beacon != address(0), "Factory opLEND implementation not set");
            return beacon;
        }

        if (block.chainid == 11155111) {
            address beacon = ILendFactory(TESTNET_FACTORY).opLendBeacon();
            require(beacon != address(0), "Factory opLEND implementation not set");
            return beacon;
        }

        // ************ TESTNET ************

        // Arbitrum Sepolia
        if (block.chainid == 421614) {
            return address(0x1bdF013470Da7bFAfDecF46BD03c3825291852F7);
        }

        // Base Sepolia
        if (block.chainid == 84532) {
            return address(0xfdFB888F604A4cAa2B33a7B441ec6A63daD5E00D);
        }

        // BSC Testnet
        if (block.chainid == 97) {
            return address(0x889C6f70b7DFd9186e47800A1b2302429eE5640f);
        }

        // Amoy
        if (block.chainid == 80002) {
            return address(0x1886d482CB570CcB59Fb3FDC83499cBBF806c371);
        }

        // ************ MAINNET ************

        // Arbitrum
        if (block.chainid == 42161) {
            return address(0x3Aac1DB1683E68115EB586691bC8Fd033535e3fA);
        }

        // Base
        if (block.chainid == 8453) {
            return address(0x65B2fF557c84B555acEd50a4bAa7cF011C7ad682);
        }

        // BSC
        if (block.chainid == 56) {
            return address(0x389DD16eBd2788601aF3e56C4CB382e066E5f551);
        }

        // Polygon
        if (block.chainid == 137) {
            return address(0x678B42A61223bAe39b531B3f61d54b7Ecbd4Ab45);
        }

        // Sonic
        if (block.chainid == 146) {
            return address(0xA5e01F032E309B7dF53745f87176AC352B76f90d);
        }

        // Linea
        if (block.chainid == 59144) {
            return address(0x389DD16eBd2788601aF3e56C4CB382e066E5f551);
        }

        // Other chains: deployed by `DeployOpLendBeacon`, add them here.
        revert("No opLEND beacon on this chain: run DeployOpLendBeacon and add it to Constants");
    }
}
