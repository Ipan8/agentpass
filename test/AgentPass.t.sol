// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/AgentPass.sol";
import "../src/MockAgentID.sol";

contract AgentPassTest is Test {
    AgentPass public pass;
    MockAgentID public registry;

    address alice = address(0xA11CE);
    address bob = address(0xB0B);
    address carol = address(0xCA901);
    address dave = address(0xDA9E); // no Agent ID

    string constant ALICE_HANDLE = "alice01";
    string constant BOB_HANDLE = "bob99";
    string constant CAROL_HANDLE = "carol7";

    function setUp() public {
        registry = new MockAgentID();
        pass = new AgentPass(address(registry));
        registry.mint(ALICE_HANDLE, alice);
        registry.mint(BOB_HANDLE, bob);
        registry.mint(CAROL_HANDLE, carol);
    }

    // ------------------------------------------------------------------
    // registerProfile
    // ------------------------------------------------------------------

    function test_register_succeedsForHolder() public {
        vm.prank(alice);
        pass.registerProfile(ALICE_HANDLE);
        assertTrue(pass.isRegistered(alice));
        assertEq(pass.totalProfiles(), 1);
        (string memory handle, address owner,,, ) = pass.getProfile(alice);
        assertEq(handle, ALICE_HANDLE);
        assertEq(owner, alice);
    }

    function test_register_emitsEvent() public {
        uint256 tokenId = uint256(keccak256(bytes(ALICE_HANDLE)));
        vm.expectEmit(true, false, true, true, address(pass));
        emit AgentPass.ProfileRegistered(alice, ALICE_HANDLE, tokenId);
        vm.prank(alice);
        pass.registerProfile(ALICE_HANDLE);
    }

    function test_register_revertsForNonHolder() public {
        vm.prank(dave);
        vm.expectRevert(AgentPass.NotAgentIdHolder.selector);
        pass.registerProfile("dave01");
    }

    function test_register_revertsWhenHandleNotOwned() public {
        // Alice owns "alice01", not "bob99".
        vm.prank(alice);
        vm.expectRevert(AgentPass.NotAgentIdHolder.selector);
        pass.registerProfile(BOB_HANDLE);
    }

    function test_register_revertsWhenHandleDoesNotExist() public {
        // "ghost1" was never minted to anyone; ownerOf would revert.
        vm.prank(alice);
        vm.expectRevert(AgentPass.NotAgentIdHolder.selector);
        pass.registerProfile("ghost1");
    }

    function test_register_revertsOnInvalidHandle() public {
        vm.startPrank(alice);
        vm.expectRevert(AgentPass.InvalidHandle.selector);
        pass.registerProfile("ab"); // too short
        vm.expectRevert(AgentPass.InvalidHandle.selector);
        pass.registerProfile("abcdefghijklmnop"); // 16 chars, too long
        vm.expectRevert(AgentPass.InvalidHandle.selector);
        pass.registerProfile("Alice01"); // uppercase
        vm.expectRevert(AgentPass.InvalidHandle.selector);
        pass.registerProfile("alice-01"); // hyphen
        vm.expectRevert(AgentPass.InvalidHandle.selector);
        pass.registerProfile("alice_01"); // underscore
        vm.expectRevert(AgentPass.InvalidHandle.selector);
        pass.registerProfile(""); // empty
        vm.stopPrank();
    }

    function test_register_revertsOnDuplicateHandle() public {
        vm.prank(alice);
        pass.registerProfile(ALICE_HANDLE);
        // Bob mints nothing new; try to take Alice's handle with a second
        // wallet that also owns it is impossible — instead, a fresh holder
        // with a different Agent ID cannot take the same handle.
        address eve = address(0xE9E);
        registry.mint("eve01", eve);
        vm.prank(eve);
        vm.expectRevert(AgentPass.HandleTaken.selector);
        pass.registerProfile(ALICE_HANDLE);
    }

    function test_register_revertsOnSecondProfileSameAddress() public {
        vm.prank(alice);
        pass.registerProfile(ALICE_HANDLE);
        // Alice also mints a second Agent ID is impossible (one per user),
        // but the contract must still reject a second profile attempt.
        vm.prank(alice);
        vm.expectRevert(AgentPass.AlreadyRegistered.selector);
        pass.registerProfile("alice02");
    }

    function test_getProfile_revertsWhenNotRegistered() public {
        vm.expectRevert(AgentPass.NotRegistered.selector);
        pass.getProfile(dave);
    }

    // ------------------------------------------------------------------
    // attest
    // ------------------------------------------------------------------

    function _registered() internal {
        vm.prank(alice);
        pass.registerProfile(ALICE_HANDLE);
        vm.prank(bob);
        pass.registerProfile(BOB_HANDLE);
        vm.prank(carol);
        pass.registerProfile(CAROL_HANDLE);
    }

    function test_attest_succeeds() public {
        _registered();
        vm.prank(alice);
        pass.attest(bob, "code", "https://example.com/evidence/1");
        (uint256 count, uint256 unique) = pass.reputation(bob);
        assertEq(count, 1);
        assertEq(unique, 1);
        assertEq(pass.totalAttestations(), 1);
    }

    function test_attest_emitsEvent() public {
        _registered();
        vm.expectEmit(true, true, true, true, address(pass));
        emit AgentPass.AttestationGiven(0, alice, bob, "code", "https://example.com/evidence/1");
        vm.prank(alice);
        pass.attest(bob, "code", "https://example.com/evidence/1");
    }

    function test_attest_revertsWhenAttesterNotRegistered() public {
        vm.prank(bob);
        pass.registerProfile(BOB_HANDLE);
        vm.prank(dave);
        vm.expectRevert(AgentPass.NotRegistered.selector);
        pass.attest(bob, "code", "https://example.com/e");
    }

    function test_attest_revertsWhenSubjectNotRegistered() public {
        vm.prank(alice);
        pass.registerProfile(ALICE_HANDLE);
        vm.prank(alice);
        vm.expectRevert(AgentPass.NotRegistered.selector);
        pass.attest(dave, "code", "https://example.com/e");
    }

    function test_attest_revertsOnSelfAttestation() public {
        _registered();
        vm.prank(alice);
        vm.expectRevert(AgentPass.SelfAttestation.selector);
        pass.attest(alice, "code", "https://example.com/e");
    }

    function test_attest_revertsOnDuplicateTag() public {
        _registered();
        vm.prank(alice);
        pass.attest(bob, "code", "https://example.com/e1");
        vm.prank(alice);
        vm.expectRevert(AgentPass.DuplicateAttestation.selector);
        pass.attest(bob, "code", "https://example.com/e2");
    }

    function test_attest_allowsDifferentTagSameSubject() public {
        _registered();
        vm.prank(alice);
        pass.attest(bob, "code", "https://example.com/e1");
        vm.prank(alice);
        pass.attest(bob, "audit", "https://example.com/e2");
        (uint256 count, uint256 unique) = pass.reputation(bob);
        assertEq(count, 2);
        assertEq(unique, 1); // same attester
    }

    function test_attest_revertsOnInvalidTagOrEvidence() public {
        _registered();
        vm.startPrank(alice);
        vm.expectRevert(AgentPass.InvalidTag.selector);
        pass.attest(bob, "", "https://example.com/e");
        vm.expectRevert(AgentPass.InvalidTag.selector);
        pass.attest(bob, "123456789012345678901234567890123", "https://example.com/e"); // 33 bytes
        vm.expectRevert(AgentPass.InvalidEvidenceURI.selector);
        pass.attest(bob, "code", "");
        vm.expectRevert(AgentPass.InvalidEvidenceURI.selector);
        pass.attest(bob, "code", string(abi.encodePacked("https://example.com/", _longString())));
        vm.stopPrank();
    }

    function test_reputation_countsUniqueAttesters() public {
        _registered();
        vm.prank(alice);
        pass.attest(bob, "code", "https://example.com/e1");
        vm.prank(carol);
        pass.attest(bob, "code", "https://example.com/e2");
        vm.prank(carol);
        pass.attest(bob, "delivery", "https://example.com/e3");
        (uint256 count, uint256 unique) = pass.reputation(bob);
        assertEq(count, 3);
        assertEq(unique, 2);
    }

    // ------------------------------------------------------------------
    // revokeAttestation
    // ------------------------------------------------------------------

    function test_revoke_succeedsAndCountersDrop() public {
        _registered();
        vm.prank(alice);
        pass.attest(bob, "code", "https://example.com/e1");
        vm.prank(carol);
        pass.attest(bob, "code", "https://example.com/e2");
        vm.prank(alice);
        pass.revokeAttestation(0);
        (uint256 count, uint256 unique) = pass.reputation(bob);
        assertEq(count, 1);
        assertEq(unique, 1);
        // Alice can now attest the same tag again (slot freed).
        vm.prank(alice);
        pass.attest(bob, "code", "https://example.com/e3");
        (count, unique) = pass.reputation(bob);
        assertEq(count, 2);
        assertEq(unique, 2);
    }

    function test_revoke_revertsWhenNotAttester() public {
        _registered();
        vm.prank(alice);
        pass.attest(bob, "code", "https://example.com/e1");
        vm.prank(carol);
        vm.expectRevert(AgentPass.NotAttester.selector);
        pass.revokeAttestation(0);
    }

    function test_revoke_revertsWhenAlreadyRevoked() public {
        _registered();
        vm.prank(alice);
        pass.attest(bob, "code", "https://example.com/e1");
        vm.prank(alice);
        pass.revokeAttestation(0);
        vm.prank(alice);
        vm.expectRevert(AgentPass.AlreadyRevoked.selector);
        pass.revokeAttestation(0);
    }

    function test_revoke_revertsWhenIdDoesNotExist() public {
        vm.expectRevert(AgentPass.AttestationNotFound.selector);
        pass.revokeAttestation(99);
    }

    // ------------------------------------------------------------------
    // views
    // ------------------------------------------------------------------

    function test_getAttestationsBySubjectAndAttester() public {
        _registered();
        vm.prank(alice);
        pass.attest(bob, "code", "https://example.com/e1");
        vm.prank(alice);
        pass.attest(carol, "audit", "https://example.com/e2");
        AgentPass.Attestation[] memory bySubject = pass.getAttestationsBySubject(bob);
        assertEq(bySubject.length, 1);
        assertEq(bySubject[0].tag, "code");
        AgentPass.Attestation[] memory byAttester = pass.getAttestationsByAttester(alice);
        assertEq(byAttester.length, 2);
        assertEq(byAttester[1].subject, carol);
    }

    // ------------------------------------------------------------------
    // helpers
    // ------------------------------------------------------------------

    function _longString() internal pure returns (string memory) {
        // 260 bytes -> evidenceURI > 256 bytes limit.
        bytes memory b = new bytes(260);
        for (uint256 i = 0; i < 260; i++) b[i] = "a";
        return string(b);
    }
}
