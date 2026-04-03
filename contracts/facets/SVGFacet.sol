// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import "../libraries/LibAppStroage.sol";
import "../libraries/LibSVG.sol";

contract SVGFacet {
    function tokenURI(uint256 tokenId) external view returns (string memory) {
        AppStorage storage s = LibAppStorage.appStorage();
        require(s.owners[tokenId] != address(0), "Token does not exist");

        address owner = s.owners[tokenId];
        
        LibSVG.buildSVG(tokenId, owner);
                
        // Build JSON metadata
        string(
            abi.encodePacked(
                '{"name":"NFT #',
                tokenId,
                '","description":"On-chain SVG NFT","image":"data:image/svg+xml;base64,',
                '"image_data":"', LibSVG.buildSVG(tokenId, owner),
                '"}'
            )
        );
                
        return string(abi.encodePacked("data:application/json;base64,"));
    }
}
