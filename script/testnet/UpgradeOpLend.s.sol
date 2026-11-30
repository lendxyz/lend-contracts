// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Script, console} from "forge-std/Script.sol";
import {Upgrades, Options} from "@openzeppelin/foundry-upgrades/Upgrades.sol";
import {UpgradeableBeacon} from "@openzeppelin/contracts/proxy/beacon/UpgradeableBeacon.sol";
import {Constants} from "script/common/Constants.s.sol";
import {ILendFactory} from "src/Factory/interfaces/IFactory.sol";
import {LendOperation} from "src/opLend.sol";

/// @notice Upgrades every opLEND of a testnet chain: validates and deploys the new implementation, built for the
///         LayerZero endpoint of the chain's current implementation, then points the chain's beacon at it: through the
///         factory on Sepolia (factory-owned beacon), directly elsewhere. Run from the testnet owner.
contract UpgradeOpLendTestnet is Script, Constants {
    function run() external {
        address beacon = getOpLendBeaconAddress();
        address endpoint = address(LendOperation(UpgradeableBeacon(beacon).implementation()).endpoint());

        Options memory opts;
        opts.constructorData = abi.encode(endpoint);
        opts.unsafeAllow = OPLEND_UNSAFE_ALLOW;

        vm.startBroadcast();

        (, address sender,) = vm.readCallers();
        address owner =
            block.chainid == 11155111 ? ILendFactory(TESTNET_FACTORY).owner() : UpgradeableBeacon(beacon).owner();
        require(sender == owner, string.concat("Broadcaster is not the owner ", vm.toString(owner)));

        address implementation = Upgrades.prepareUpgrade("opLend.sol:LendOperation", opts);
        if (block.chainid == 11155111) {
            ILendFactory(TESTNET_FACTORY).updateOpLendImplementation(implementation);
        } else {
            UpgradeableBeacon(beacon).upgradeTo(implementation);
        }

        vm.stopBroadcast();

        require(UpgradeableBeacon(beacon).implementation() == implementation, "Beacon not upgraded");

        console.log("opLEND beacon:", beacon);
        console.log("LayerZero endpoint:", endpoint);
        console.log("New opLEND implementation:", implementation);
    }
}
