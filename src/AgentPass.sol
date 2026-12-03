// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title AgentPass — on-chain reputation registry for AI agents
/// @notice Only Binance Agent ID holders can register a profile and
///         give/receive attestations. One human = one Agent ID = one profile.
/// @dev No owner, no admin, no pause, no funds held, no upgrade.
///      Agent ID ownership is verified against the official registry:
///      tokenId = uint256(keccak256(bytes(handle))), ownerOf(tokenId) must
///      equal msg.sender. Interaction is gas-only for holders.
interface IAgentID {
    function balanceOf(address owner) external view returns (uint256);
    function ownerOf(uint256 tokenId) external view returns (address);
}

contract AgentPass {
    // ------------------------------------------------------------------
    // Errors
    // ------------------------------------------------------------------
    error NotAgentIdHolder();
    error AlreadyRegistered();
    error HandleTaken();
    error InvalidHandle();
    error NotRegistered();
    error SelfAttestation();
    error DuplicateAttestation();
    error InvalidTag();
    error InvalidEvidenceURI();
    error AttestationNotFound();
    error NotAttester();
    error AlreadyRevoked();

    // ------------------------------------------------------------------
    // Events
    // ------------------------------------------------------------------
    event ProfileRegistered(address indexed agent, string handle, uint256 indexed tokenId);
    event AttestationGiven(
        uint256 indexed attestationId, address indexed attester, address indexed subject, string tag, string evidenceURI
    );
    event AttestationRevoked(uint256 indexed attestationId, address indexed attester, address indexed subject);

    // ------------------------------------------------------------------
    // Structs
    // ------------------------------------------------------------------
    struct Profile {
        string handle;
        address owner;
        uint64 registeredAt;
        uint256 attestationCount;
        uint256 uniqueAttesterCount;
    }

    struct Attestation {
        address attester;
        address subject;
        string tag;
        string evidenceURI;
        uint64 createdAt;
        bool revoked;
    }

    // ------------------------------------------------------------------
    // Storage
    // ------------------------------------------------------------------
    /// @notice Official Agent ID registry (BSC mainnet: 0x60b9262456de011f7d15a54cdd8c48baaa8b022f).
    address public immutable agentIdRegistry;

    mapping(address => Profile) private _profiles;
    mapping(bytes32 => address) private _handleOwner;
    Attestation[] private _attestations;
    mapping(address => uint256[]) private _bySubject;
    mapping(address => uint256[]) private _byAttester;
    mapping(address => mapping(address => uint256)) private _activeCount;
    mapping(address => mapping(address => mapping(bytes32 => bool))) private _hasActiveTag;

    uint256 public totalProfiles;
    uint256 public totalAttestations;

    // ------------------------------------------------------------------
    // Constructor
    // ------------------------------------------------------------------
    constructor(address _agentIdRegistry) {
        agentIdRegistry = _agentIdRegistry;
    }

    // ------------------------------------------------------------------
    // Registration
    // ------------------------------------------------------------------
    /// @notice Register a profile bound to the caller's Agent ID handle.
    function registerProfile(string calldata handle) external {
        if (!_isValidHandle(handle)) revert InvalidHandle();
        if (_profiles[msg.sender].owner != address(0)) revert AlreadyRegistered();

        bytes32 handleHash = keccak256(bytes(handle));
        if (_handleOwner[handleHash] != address(0)) revert HandleTaken();

        // Verify Agent ID ownership: balance first, then ownerOf (try/catch
        // because ERC-721 ownerOf reverts for a nonexistent token).
        IAgentID registry = IAgentID(agentIdRegistry);
        if (registry.balanceOf(msg.sender) == 0) revert NotAgentIdHolder();
        uint256 tokenId = uint256(handleHash);
        try registry.ownerOf(tokenId) returns (address owner) {
            if (owner != msg.sender) revert NotAgentIdHolder();
        } catch {
            revert NotAgentIdHolder();
        }

        _profiles[msg.sender] = Profile({
            handle: handle,
            owner: msg.sender,
            registeredAt: uint64(block.timestamp),
            attestationCount: 0,
            uniqueAttesterCount: 0
        });
        _handleOwner[handleHash] = msg.sender;
        totalProfiles += 1;

        emit ProfileRegistered(msg.sender, handle, tokenId);
    }

    // ------------------------------------------------------------------
    // Attestations
    // ------------------------------------------------------------------
    /// @notice Give an attestation to another registered holder.
    function attest(address subject, string calldata tag, string calldata evidenceURI) external {
        if (_profiles[msg.sender].owner == address(0)) revert NotRegistered();
        if (_profiles[subject].owner == address(0)) revert NotRegistered();
        if (subject == msg.sender) revert SelfAttestation();
        if (!_isValidTag(tag)) revert InvalidTag();
        if (!_isValidEvidenceURI(evidenceURI)) revert InvalidEvidenceURI();

        bytes32 tagHash = keccak256(bytes(tag));
        if (_hasActiveTag[msg.sender][subject][tagHash]) revert DuplicateAttestation();

        uint256 attestationId = _attestations.length;
        _attestations.push(
            Attestation({
                attester: msg.sender,
                subject: subject,
                tag: tag,
                evidenceURI: evidenceURI,
                createdAt: uint64(block.timestamp),
                revoked: false
            })
        );
        _bySubject[subject].push(attestationId);
        _byAttester[msg.sender].push(attestationId);
        _hasActiveTag[msg.sender][subject][tagHash] = true;

        if (_activeCount[msg.sender][subject] == 0) {
            _profiles[subject].uniqueAttesterCount += 1;
        }
        _activeCount[msg.sender][subject] += 1;
        _profiles[subject].attestationCount += 1;
        totalAttestations += 1;

        emit AttestationGiven(attestationId, msg.sender, subject, tag, evidenceURI);
    }

    /// @notice Revoke one of your own attestations. Content is immutable;
    ///         only the original attester can revoke, and only once.
    function revokeAttestation(uint256 attestationId) external {
        if (attestationId >= _attestations.length) revert AttestationNotFound();
        Attestation storage a = _attestations[attestationId];
        if (a.attester != msg.sender) revert NotAttester();
        if (a.revoked) revert AlreadyRevoked();

        a.revoked = true;
        _hasActiveTag[a.attester][a.subject][keccak256(bytes(a.tag))] = false;
        _activeCount[a.attester][a.subject] -= 1;
        _profiles[a.subject].attestationCount -= 1;
        if (_activeCount[a.attester][a.subject] == 0) {
            _profiles[a.subject].uniqueAttesterCount -= 1;
        }

        emit AttestationRevoked(attestationId, a.attester, a.subject);
    }

    // ------------------------------------------------------------------
    // Views
    // ------------------------------------------------------------------
    /// @notice Reputation of an agent: (active attestations, unique active attesters).
    function reputation(address agent) external view returns (uint256 attestationCount, uint256 uniqueAttesterCount) {
        Profile storage p = _profiles[agent];
        return (p.attestationCount, p.uniqueAttesterCount);
    }

    function isRegistered(address agent) external view returns (bool) {
        return _profiles[agent].owner != address(0);
    }

    function getProfile(address agent)
        external
        view
        returns (string memory handle, address owner, uint64 registeredAt, uint256 attestationCount, uint256 uniqueAttesterCount)
    {
        Profile storage p = _profiles[agent];
        if (p.owner == address(0)) revert NotRegistered();
        return (p.handle, p.owner, p.registeredAt, p.attestationCount, p.uniqueAttesterCount);
    }

    function getAttestationsBySubject(address subject) external view returns (Attestation[] memory) {
        uint256[] storage ids = _bySubject[subject];
        Attestation[] memory out = new Attestation[](ids.length);
        for (uint256 i = 0; i < ids.length; i++) {
            out[i] = _attestations[ids[i]];
        }
        return out;
    }

    function getAttestationsByAttester(address attester) external view returns (Attestation[] memory) {
        uint256[] storage ids = _byAttester[attester];
        Attestation[] memory out = new Attestation[](ids.length);
        for (uint256 i = 0; i < ids.length; i++) {
            out[i] = _attestations[ids[i]];
        }
        return out;
    }

    // ------------------------------------------------------------------
    // Validation (internal)
    // ------------------------------------------------------------------
    /// @dev Agent ID handle rules: 3-15 chars, lowercase a-z and digits 0-9 only.
    function _isValidHandle(string calldata handle) internal pure returns (bool) {
        bytes calldata b = bytes(handle);
        if (b.length < 3 || b.length > 15) return false;
        for (uint256 i = 0; i < b.length; i++) {
            bytes1 c = b[i];
            if (!(c >= 0x61 && c <= 0x7a) && !(c >= 0x30 && c <= 0x39)) return false;
        }
        return true;
    }

    /// @dev Tag: 1-32 bytes.
    function _isValidTag(string calldata tag) internal pure returns (bool) {
        uint256 len = bytes(tag).length;
        return len >= 1 && len <= 32;
    }

    /// @dev Evidence URI: 1-256 bytes, must be non-empty.
    function _isValidEvidenceURI(string calldata evidenceURI) internal pure returns (bool) {
        uint256 len = bytes(evidenceURI).length;
        return len >= 1 && len <= 256;
    }
}
