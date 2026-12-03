// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "../src/AgentPass.sol";
import "../src/MockAgentID.sol";

/// @notice Deploy AgentPass.
/// @dev Usage:
///   Testnet (deploys MockAgentID + AgentPass):
///     forge script script/Deploy.s.sol --rpc-url bsc_testnet --broadcast
///   Mainnet (uses the OFFICIAL registry — DO NOT run without Ivan's go-ahead):
///     forge script script/Deploy.s.sol --rpc-url bsc_mainnet --broadcast
///   The script picks the registry automatically by chain id:
///     97  -> deploys MockAgentID first (testnet only)
///     56  -> official registry 0x60b9262456de011f7d15a54cdd8c48baaa8b022f
contract Deploy is Script {
    address constant OFFICIAL_AGENT_ID = 0x60B9262456dE011F7d15a54CdD8c48bAaa8B022F; // EIP-55 checksum of 0x60b9262456de011f7d15a54cdd8c48baaa8b022f

    function run() external {
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");
        address registry;
        vm.startBroadcast(deployerKey);
        if (block.chainid == 56) {
            registry = OFFICIAL_AGENT_ID;
        } else {
            MockAgentID mock = new MockAgentID();
            registry = address(mock);
            console.log("MockAgentID deployed at:", registry);
        }
        AgentPass agentPass = new AgentPass(registry);
        vm.stopBroadcast();
        console.log("AgentPass deployed at:", address(agentPass));
        console.log("Agent ID registry:", registry);
    }
}
