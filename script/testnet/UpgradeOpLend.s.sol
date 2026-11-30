// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Script, console} from "forge-std/Script.sol";
import {Upgrades, Options} from "@openzeppelin/foundry-upgrades/Upgrades.sol";
import {UpgradeableBeacon} from "@openzeppelin/contracts/proxy/beacon/UpgradeableBeacon.sol";
import {Constants} from "script/common/Constants.s.sol";
import {ILendFactory} from "src/Factory/interfaces/IFactory.sol";

/// @notice Upgrades every opLEND of the Sepolia factory, from its owner: validates and deploys the new implementation
///         (built for the Sepolia LayerZero endpoint), then points the factory-owned beacon at it.
contract UpgradeOpLendTestnet is Script, Constants {
    function run() external {
        require(block.chainid == 11155111, "Run on Sepolia");

        Options memory opts;
        opts.constructorData = abi.encode(tnFactArgs.lzEndpoint);
        opts.unsafeAllow = OPLEND_UNSAFE_ALLOW;

        address beacon = getOpLendBeaconAddress();

        vm.startBroadcast();

        address implementation = Upgrades.prepareUpgrade("opLend.sol:LendOperation", opts);
        ILendFactory(TESTNET_FACTORY).updateOpLendImplementation(implementation);

        vm.stopBroadcast();

        require(UpgradeableBeacon(beacon).implementation() == implementation, "Beacon not upgraded");

        console.log("opLEND beacon:", beacon);
        console.log("New opLEND implementation:", implementation);
    }
}
