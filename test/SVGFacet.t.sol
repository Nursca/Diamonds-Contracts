// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.0;

import {Diamond} from "../contracts/Diamond.sol";
import {DiamondCutFacet} from "../contracts/facets/DiamondCutFacet.sol";
import {SVGFacet} from "../contracts/facets/SVGFacet.sol";
import {ERC721Facet} from "../contracts/facets/ERC721Facet.sol";
import {IDiamondCut} from "../contracts/interfaces/IDiamondCut.sol";
import {IDiamondLoupe} from "../contracts/interfaces/IDiamondLoupe.sol";
import "./helpers/DiamondUpgradeHelper.sol";

contract SVGFacetTest is DiamondUpgradeHelper {
    Diamond diamond;
    DiamondCutFacet dCutFacet;
    SVGFacet svgFacet;
    ERC721Facet erc721Facet;
    
    address owner;
    address user = address(0x456);

    function setUp() public {
        owner = address(this);
        
        dCutFacet = new DiamondCutFacet();
        diamond = new Diamond(owner, address(dCutFacet));
        
        erc721Facet = new ERC721Facet();
        svgFacet = new SVGFacet();
        
        IDiamondCut.FacetCut[] memory cuts1 = new IDiamondCut.FacetCut[](1);
        cuts1[0] = buildAddCutByName(address(erc721Facet), "ERC721Facet");
        executeDiamondCut(IDiamondCut(address(diamond)), cuts1, address(0), "");
        
        ERC721Facet(address(diamond)).initERC721("Diamond NFT", "SVGNFT");
        
        vm.prank(owner);
        ERC721Facet(address(diamond)).mint(owner, 1, "");
        
        bytes4[] memory tokenURISelector = new bytes4[](1);
        tokenURISelector[0] = bytes4(keccak256("tokenURI(uint256)"));
        
        IDiamondCut.FacetCut[] memory cuts2 = new IDiamondCut.FacetCut[](1);
        cuts2[0] = IDiamondCut.FacetCut({
            facetAddress: address(svgFacet),
            action: IDiamondCut.FacetCutAction.Replace,
            functionSelectors: tokenURISelector
        });
        executeDiamondCut(IDiamondCut(address(diamond)), cuts2, address(0), "");
    }

    function testTokenURIExists() public view {
        string memory uri = SVGFacet(address(diamond)).tokenURI(1);
        require(bytes(uri).length > 0, "URI should not be empty");
    }

    function testTokenURIContainsBase64Prefix() public {
        string memory uri = SVGFacet(address(diamond)).tokenURI(1);
        assertTrue(_contains(uri, "data:application/json;base64,"));
    }

    function _contains(string memory str, string memory substr) internal pure returns (bool) {
        bytes memory strBytes = bytes(str);
        bytes memory substrBytes = bytes(substr);
        
        if (substrBytes.length > strBytes.length) return false;
        
        for (uint i = 0; i <= strBytes.length - substrBytes.length; i++) {
            bool found = true;
            for (uint j = 0; j < substrBytes.length; j++) {
                if (strBytes[i + j] != substrBytes[j]) {
                    found = false;
                    break;
                }
            }
            if (found) return true;
        }
        return false;
    }
}
