// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import "../contracts/Diamond.sol";
import "../contracts/facets/DiamondCutFacet.sol";
import "../contracts/facets/DiamondLoupeFacet.sol";
import "../contracts/facets/OwnershipFacet.sol";
import "../contracts/interfaces/IDiamondCut.sol";
import "./helpers/DiamondUpgradeHelper.sol";
import "../contracts/facets/ERC721Facet.sol";
import "../contracts/upgradeInitializers/DiamondInit.sol";

contract DiamondERC721Test is DiamondUpgradeHelper {
    Diamond           internal diamond;
    DiamondCutFacet   internal cutFacet;
    DiamondLoupeFacet internal loupeFacet;
    OwnershipFacet    internal ownershipFacet;
    ERC721Facet       internal erc721Facet;
    DiamondInit       internal diamondInit;

    ERC721Facet internal nft;

    address internal owner  = address(0xA11CE);
    address internal alice  = address(0xA11CE1);
    address internal bob    = address(0xB0B);

    function setUp() public {
        vm.startPrank(owner);

        cutFacet      = new DiamondCutFacet();
        loupeFacet    = new DiamondLoupeFacet();
        ownershipFacet = new OwnershipFacet();

        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](3);

        cuts[0] = IDiamondCut.FacetCut({
            facetAddress: address(cutFacet),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: generateSelectors("DiamondCutFacet")
        });
        cuts[1] = IDiamondCut.FacetCut({
            facetAddress: address(loupeFacet),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: generateSelectors("DiamondLoupeFacet")
        });
        cuts[2] = IDiamondCut.FacetCut({
            facetAddress: address(ownershipFacet),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: generateSelectors("OwnershipFacet")
        });

        diamond = new Diamond(owner, address(cutFacet));

        vm.stopPrank();

        nft = ERC721Facet(address(diamond));
    }

    function test_UpgradeDiamondWithERC721Facet() public {
        _addERC721Facet();

        assertEq(nft.name(),   "DiamondNFT");
        assertEq(nft.symbol(), "DNFT");
    }

    function test_MintToken() public {
        _addERC721Facet();

        nft.mint(alice, 1, "ipfs://token1");

        assertEq(nft.ownerOf(1), alice);
        assertEq(nft.balanceOf(alice), 1);
        assertEq(nft.tokenURI(1), "ipfs://token1");
    }

    function test_TransferToken() public {
        _addERC721Facet();
        nft.mint(alice, 42, "");

        vm.prank(alice);
        nft.transferFrom(alice, bob, 42);

        assertEq(nft.ownerOf(42),      bob);
        assertEq(nft.balanceOf(alice), 0);
        assertEq(nft.balanceOf(bob),   1);
    }

    function test_ApproveAndTransfer() public {
        _addERC721Facet();
        nft.mint(alice, 7, "");

        vm.prank(alice);
        nft.approve(bob, 7);

        assertEq(nft.getApproved(7), bob);

        vm.prank(bob);
        nft.transferFrom(alice, bob, 7);

        assertEq(nft.ownerOf(7), bob);
    }

    function _addERC721Facet() internal {
        vm.startPrank(owner);

        erc721Facet = new ERC721Facet();
        diamondInit = new DiamondInit();

        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](1);
        cuts[0] = IDiamondCut.FacetCut({
            facetAddress: address(erc721Facet),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: generateSelectors("ERC721Facet")
        });

        bytes memory initCalldata = abi.encodeWithSelector(
            DiamondInit.initERC721.selector,
            "DiamondNFT",
            "DNFT"
        );

        IDiamondCut(address(diamond)).diamondCut(
            cuts,
            address(diamondInit),
            initCalldata
        );

        vm.stopPrank();
    }
}
