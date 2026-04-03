// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Diamond} from "../contracts/Diamond.sol";
import {DiamondCutFacet} from "../contracts/facets/DiamondCutFacet.sol";
import {MarketplaceFacet} from "../contracts/facets/MarketplaceFacet.sol";
import {ERC20Facet} from "../contracts/facets/ERC20Facet.sol";
import {ERC721Facet} from "../contracts/facets/ERC721Facet.sol";
import {IDiamondCut} from "../contracts/interfaces/IDiamondCut.sol";
import "./helpers/DiamondUpgradeHelper.sol";

contract MarketplaceFacetTest is DiamondUpgradeHelper {
    Diamond diamond;
    DiamondCutFacet dCutFacet;
    MarketplaceFacet marketplaceFacet;
    ERC721Facet erc721Facet;
    ERC20Facet erc20Facet;
    
    address owner;
    address seller = address(0x456);
    address buyer = address(0x789);
    address other = address(0xABC);

    function setUp() public {
        owner = address(this);
        
        dCutFacet = new DiamondCutFacet();
        diamond = new Diamond(owner, address(dCutFacet));
        
        erc721Facet = new ERC721Facet();
        marketplaceFacet = new MarketplaceFacet();
        erc20Facet = new ERC20Facet();
        
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](3);
        cuts[0] = buildAddCutByName(address(erc721Facet), "ERC721Facet");
        cuts[1] = buildAddCutByName(address(marketplaceFacet), "MarketplaceFacet");
        cuts[2] = buildAddCutByName(address(erc20Facet), "ERC20Facet");
        executeDiamondCut(IDiamondCut(address(diamond)), cuts, address(0), "");
        
        ERC721Facet(address(diamond)).initERC721("Marketplace NFT", "MNFT");
        
        vm.prank(owner);
        ERC721Facet(address(diamond)).mint(seller, 1, "");
        
        vm.prank(owner);
        ERC20Facet(address(diamond)).mint(buyer, 1000 ether);
    }

    function testListNFT() public {
        vm.prank(seller);
        MarketplaceFacet(address(diamond)).listNFT(1, 100 ether);
        
        assertTrue(MarketplaceFacet(address(diamond)).isListed(1));
    }

    function testBuyNFT() public {
        vm.prank(seller);
        MarketplaceFacet(address(diamond)).listNFT(1, 100 ether);
        
        vm.prank(buyer);
        ERC20Facet(address(diamond)).erc20Approve(address(diamond), 100 ether);
        
        vm.prank(buyer);
        MarketplaceFacet(address(diamond)).buyNFT(1);
        
        assertEq(ERC721Facet(address(diamond)).ownerOf(1), buyer);
        
        assertFalse(MarketplaceFacet(address(diamond)).getListing(1).active);
    }

    function testCancelListing() public {
        vm.prank(seller);
        MarketplaceFacet(address(diamond)).listNFT(1, 100 ether);
        
        vm.prank(seller);
        MarketplaceFacet(address(diamond)).cancelListing(1);
        
        assertFalse(MarketplaceFacet(address(diamond)).getListing(1).active);
    }

    function testIsListed() public {
        assertFalse(MarketplaceFacet(address(diamond)).isListed(1));
        
        vm.prank(seller);
        MarketplaceFacet(address(diamond)).listNFT(1, 100 ether);
        
        assertTrue(MarketplaceFacet(address(diamond)).isListed(1));
    }
}
