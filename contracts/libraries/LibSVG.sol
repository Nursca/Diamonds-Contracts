// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

library LibSVG {
    function buildSVG(uint256 tokenId, address owner) internal pure returns (string memory) {
        string memory tokenIdStr = _uint2str(tokenId);
        string memory ownerStr = _addressToString(owner);
        
        return string(
            abi.encodePacked(
                '<svg xmlns="http://www.w3.org/2000/svg" width="400" height="400" viewBox="0 0 400 400">',
                '<defs><style>text { font-family: Arial, sans-serif; font-size: 16px; fill: #000; }</style></defs>',
                '<rect width="400" height="400" fill="#e6f3ff"/>',
                '<circle cx="200" cy="100" r="60" fill="#4da6ff" opacity="0.8"/>',
                '<rect x="80" y="180" width="240" height="120" fill="#ffcc99" opacity="0.8"/>',
                '<polygon points="200,280 280,340 120,340" fill="#99ff99" opacity="0.8"/>',
                '<text x="200" y="40" text-anchor="middle" font-weight="bold">Diamond NFT #',
                tokenIdStr,
                '</text>',
                '<text x="200" y="370" text-anchor="middle" font-size="12px">',
                ownerStr,
                '</text>',
                '</svg>'
            )
        );
    }

    function _uint2str(uint256 value) private pure returns (string memory) {
        if (value == 0) return "0";
        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits--;
            buffer[digits] = bytes1(uint8(48 + (value % 10)));
            value /= 10;
        }
        return string(buffer);
    }

    function _addressToString(address _addr) private pure returns (string memory) {
        bytes32 value = bytes32(uint256(uint160(_addr)));
        bytes memory alphabet = "0123456789abcdef";
        bytes memory str = new bytes(8);
        for (uint256 i = 0; i < 4; i++) {
            str[i * 2] = alphabet[uint8(value[i] >> 4)];
            str[1 + i * 2] = alphabet[uint8(value[i] & 0x0f)];
        }
        return string(abi.encodePacked("0x", string(str), "..."));
    }
}
