// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Diamond} from "../contracts/Diamond.sol";
import {DiamondCutFacet} from "../contracts/facets/DiamondCutFacet.sol";
import {BorrowerFacet} from "../contracts/facets/BorrowerFacet.sol";
import {ERC721Facet} from "../contracts/facets/ERC721Facet.sol";
import {IDiamondCut} from "../contracts/interfaces/IDiamondCut.sol";
import "./helpers/DiamondUpgradeHelper.sol";

contract BorrowerFacetTest is DiamondUpgradeHelper {
    Diamond diamond;
    DiamondCutFacet dCutFacet;
    BorrowerFacet borrowerFacet;
    ERC721Facet erc721Facet;
    
    address owner;
    address lender = address(0x456);
    address borrower = address(0x789);
    address other = address(0xABC);

    function setUp() public {
        owner = address(this);
        
        dCutFacet = new DiamondCutFacet();
        diamond = new Diamond(owner, address(dCutFacet));
        
        erc721Facet = new ERC721Facet();
        borrowerFacet = new BorrowerFacet();
        
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](2);
        cuts[0] = buildAddCutByName(address(erc721Facet), "ERC721Facet");
        cuts[1] = buildAddCutByName(address(borrowerFacet), "BorrowerFacet");
        executeDiamondCut(IDiamondCut(address(diamond)), cuts, address(0), "");
        
        ERC721Facet(address(diamond)).initERC721("Borrow NFT", "BNFT");
        
        vm.prank(owner);
        ERC721Facet(address(diamond)).mint(lender, 1, "");
    }

    function testLendNFT() public {
        vm.prank(lender);
        BorrowerFacet(address(diamond)).lend(1, borrower, 7 days);
        
        // BorrowRecord is a struct in LibAppStorage, not accessible from facet interface
        // So will just test the view functions instead
        assertEq(BorrowerFacet(address(diamond)).getBorrower(1), borrower);
        assertTrue(BorrowerFacet(address(diamond)).isBorrowed(1));
    }

    function testReturnNFT() public {
        vm.prank(lender);
        BorrowerFacet(address(diamond)).lend(1, borrower, 7 days);
        
        vm.prank(borrower);
        BorrowerFacet(address(diamond)).returnNFT(1);
        
        assertFalse(BorrowerFacet(address(diamond)).isBorrowed(1));
    }

    function testReclaimAfterExpiry() public {
        vm.prank(lender);
        BorrowerFacet(address(diamond)).lend(1, borrower, 1 days);
        
        vm.warp(block.timestamp + 2 days);
        
        vm.prank(lender);
        BorrowerFacet(address(diamond)).reclaim(1);
        
        assertFalse(BorrowerFacet(address(diamond)).isBorrowed(1));
    }

    function testIsLoanExpired() public {
        vm.prank(lender);
        BorrowerFacet(address(diamond)).lend(1, borrower, 1 days);
        
        assertFalse(BorrowerFacet(address(diamond)).isLoanExpired(1));
        
        vm.warp(block.timestamp + 2 days);
        assertTrue(BorrowerFacet(address(diamond)).isLoanExpired(1));
    }
}
