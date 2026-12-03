// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title MockAgentID — testnet-only stand-in for the official SPACE ID Agent ID registry
/// @notice Minimal non-transferable ERC-721 with the same tokenId rule:
///         tokenId = uint256(keccak256(bytes(handle))).
/// @dev NEVER deploy to mainnet. The `mint` function exists ONLY for testing.
///      The production contract uses the official registry at
///      0x60b9262456de011f7d15a54cdd8c48baaa8b022f.
contract MockAgentID {
    string public name = "SPACE ID Agent ID (MOCK)";
    string public symbol = "AI";

    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;

    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);

    /// @notice Mint an Agent ID to `to`. Test-only.
    function mint(string calldata handle, address to) external {
        uint256 tokenId = uint256(keccak256(bytes(handle)));
        require(_owners[tokenId] == address(0), "already minted");
        require(to != address(0), "zero address");
        _owners[tokenId] = to;
        _balances[to] += 1;
        emit Transfer(address(0), to, tokenId);
    }

    function balanceOf(address owner) external view returns (uint256) {
        require(owner != address(0), "zero address");
        return _balances[owner];
    }

    function ownerOf(uint256 tokenId) external view returns (address) {
        address owner = _owners[tokenId];
        require(owner != address(0), "nonexistent token");
        return owner;
    }

    function tokenURI(uint256 tokenId) external view returns (string memory) {
        require(_owners[tokenId] != address(0), "nonexistent token");
        return string(abi.encodePacked("https://agentid.mock/metadata/", _toHex(tokenId), ".json"));
    }

    function _toHex(uint256 value) internal pure returns (string memory) {
        bytes16 hexDigits = "0123456789abcdef";
        bytes memory out = new bytes(64);
        for (uint256 i = 0; i < 32; i++) {
            out[62 - i * 2] = hexDigits[(value >> 4) & 0xf];
            out[63 - i * 2] = hexDigits[value & 0xf];
            value >>= 8;
        }
        return string(out);
    }
}
