// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import { Diamond }           from "../contracts/Diamond.sol";
import { DiamondCutFacet }   from "../contracts/facets/DiamondCutFacet.sol";
import { DiamondLoupeFacet } from "../contracts/facets/DiamondLoupeFacet.sol";
import { IDiamondCut }       from "../contracts/interfaces/IDiamondCut.sol";
import { ERC20Facet }        from "../contracts/facets/ERC20Facet.sol";
import "./helpers/DiamondUpgradeHelper.sol";


contract ERC20FacetTest is DiamondUpgradeHelper {

    address internal deployer = address(0xDEAD);
    address internal alice    = address(0xA11CE);
    address internal bob      = address(0xB0B);
    address internal carol    = address(0xCA501);

    Diamond           internal diamond;
    DiamondCutFacet   internal cutFacet;
    DiamondLoupeFacet internal loupeFacet;
    ERC20Facet        internal token;

    function setUp() public {
        vm.startPrank(deployer);

        cutFacet   = new DiamondCutFacet();
        loupeFacet = new DiamondLoupeFacet();

        IDiamondCut.FacetCut[] memory initCuts = new IDiamondCut.FacetCut[](2);
        initCuts[0] = IDiamondCut.FacetCut({
            facetAddress:      address(cutFacet),
            action:            IDiamondCut.FacetCutAction.Add,
            functionSelectors: generateSelectors("DiamondCutFacet")
        });
        initCuts[1] = IDiamondCut.FacetCut({
            facetAddress:      address(loupeFacet),
            action:            IDiamondCut.FacetCutAction.Add,
            functionSelectors: generateSelectors("DiamondLoupeFacet")
        });

        diamond = new Diamond(deployer, address(cutFacet));

        ERC20Facet erc20Impl = new ERC20Facet();

        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](1);
        cuts[0] = IDiamondCut.FacetCut({
            facetAddress:      address(erc20Impl),
            action:            IDiamondCut.FacetCutAction.Add,
            functionSelectors: generateSelectors("ERC20Facet")
        });

        IDiamondCut(address(diamond)).diamondCut(cuts, address(0), "");

        token = ERC20Facet(address(diamond));
        token.initERC20("DiamondToken", "DTKN", uint8(18));

        vm.stopPrank();
    }

    function test_Initialisation() public {
        assertEq(token.erc20Name(),        "DiamondToken");
        assertEq(token.erc20Symbol(),      "DTKN");
        assertEq(token.decimals(),         18);
        assertEq(token.erc20TotalSupply(), 0);
    }

    function test_Mint_IncreasesBalanceAndSupply() public {
        token.mint(alice, 1000e18);
        assertEq(token.erc20BalanceOf(alice), 1000e18);
        assertEq(token.erc20TotalSupply(),    1000e18);
    }

    function test_Mint_ToMultipleAccounts() public {
        token.mint(alice, 500e18);
        token.mint(bob,   300e18);
        assertEq(token.erc20BalanceOf(alice), 500e18);
        assertEq(token.erc20BalanceOf(bob),   300e18);
        assertEq(token.erc20TotalSupply(),    800e18);
    }

    function test_Transfer_MovesTokens() public {
        token.mint(alice, 1000e18);

        vm.prank(alice);
        token.erc20Transfer(bob, 250e18);

        assertEq(token.erc20BalanceOf(alice), 750e18);
        assertEq(token.erc20BalanceOf(bob),   250e18);
    }

    function test_Approve_SetsAllowance() public {
        vm.prank(alice);
        token.erc20Approve(bob, 500e18);
        assertEq(token.allowance(alice, bob), 500e18);
    }

    function test_TransferFrom_UsesAllowance() public {
        token.mint(alice, 1000e18);

        vm.prank(alice);
        token.erc20Approve(bob, 300e18);

        vm.prank(bob);
        token.erc20TransferFrom(alice, carol, 200e18);

        assertEq(token.erc20BalanceOf(alice), 800e18);
        assertEq(token.erc20BalanceOf(carol), 200e18);
        assertEq(token.allowance(alice, bob), 100e18);
    }

}