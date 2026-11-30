// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Script} from "forge-std/Script.sol";
import {Upgrades, Options} from "@openzeppelin/foundry-upgrades/Upgrades.sol";
import {Constants} from "script/common/Constants.s.sol";

contract UpgradeOpLendWallet is Script, Constants {
    function run() external {
        vm.startBroadcast();

        Upgrades.upgradeProxy(TESTNET_OPLEND_WALLET, "OpLendWallet.sol:OpLendWallet", "");

        vm.stopBroadcast();
    }
}
