// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Diamond} from "../contracts/Diamond.sol";
import {DiamondCutFacet} from "../contracts/facets/DiamondCutFacet.sol";
import {MultisigFacet} from "../contracts/facets/MultisigFacet.sol";
import {ERC721Facet} from "../contracts/facets/ERC721Facet.sol";
import {IDiamondCut} from "../contracts/interfaces/IDiamondCut.sol";
import "./helpers/DiamondUpgradeHelper.sol";

contract MultisigFacetTest is DiamondUpgradeHelper {
    Diamond diamond;
    DiamondCutFacet dCutFacet;
    MultisigFacet multisigFacet;
    ERC721Facet erc721Facet;
    
    address owner;
    address signer1 = address(0x111);
    address signer2 = address(0x222);
    address signer3 = address(0x333);
    address nonSigner = address(0x444);

    function setUp() public {
        owner = address(this);
        
        dCutFacet = new DiamondCutFacet();
        diamond = new Diamond(owner, address(dCutFacet));
        
        erc721Facet = new ERC721Facet();
        multisigFacet = new MultisigFacet();
        
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](2);
        cuts[0] = buildAddCutByName(address(erc721Facet), "ERC721Facet");
        cuts[1] = buildAddCutByName(address(multisigFacet), "MultisigFacet");
        executeDiamondCut(IDiamondCut(address(diamond)), cuts, address(0), "");
        
        address[] memory owners = new address[](3);
        owners[0] = signer1;
        owners[1] = signer2;
        owners[2] = signer3;
        
        vm.prank(owner);
        MultisigFacet(address(diamond)).initMultisig(owners, 2);
        
        ERC721Facet(address(diamond)).initERC721("Multisig NFT", "MNFT");
    }

    function testInitMultisig() public {
        address[] memory owners = MultisigFacet(address(diamond)).getOwners();
        assertEq(owners.length, 3);
        assertEq(MultisigFacet(address(diamond)).getThreshold(), 2);
    }

    function testProposeUpgrade() public {
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](0);
        
        vm.prank(signer1);
        uint256 txId = MultisigFacet(address(diamond)).proposeUpgrade(cuts, address(0), "");
        
        assertEq(txId, 0);
    }

    function testConfirmUpgrade() public {
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](0);
        
        vm.prank(signer1);
        uint256 txId = MultisigFacet(address(diamond)).proposeUpgrade(cuts, address(0), "");
        
        vm.prank(signer1);
        MultisigFacet(address(diamond)).confirmUpgrade(txId);
        
        assertEq(MultisigFacet(address(diamond)).getConfirmationCount(txId), 1);
    }

    function testExecuteUpgradeWithThreshold() public {
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](0);
        
        vm.prank(signer1);
        uint256 txId = MultisigFacet(address(diamond)).proposeUpgrade(cuts, address(0), "");
        
        vm.prank(signer1);
        MultisigFacet(address(diamond)).confirmUpgrade(txId);
        
        vm.prank(signer2);
        MultisigFacet(address(diamond)).confirmUpgrade(txId);
        
        vm.prank(signer1);
        MultisigFacet(address(diamond)).executeUpgrade(cuts, address(0), "", txId);
        
        uint256 confirmations = MultisigFacet(address(diamond)).getConfirmationCount(txId);
        assertEq(confirmations, 2);
    }
}
