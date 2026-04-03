// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import {Diamond} from "../contracts/Diamond.sol";
import {DiamondCutFacet} from "../contracts/facets/DiamondCutFacet.sol";
import {StakingFacet} from "../contracts/facets/StakingFacet.sol";
import {ERC721Facet} from "../contracts/facets/ERC721Facet.sol";
import {IDiamondCut} from "../contracts/interfaces/IDiamondCut.sol";
import "./helpers/DiamondUpgradeHelper.sol";

contract StakingFacetTest is DiamondUpgradeHelper {
    Diamond diamond;
    DiamondCutFacet dCutFacet;
    StakingFacet stakingFacet;
    ERC721Facet erc721Facet;
    
    address owner;
    address staker = address(0x456);
    address other = address(0x789);

    function setUp() public {
        owner = address(this);
        
        dCutFacet = new DiamondCutFacet();
        diamond = new Diamond(owner, address(dCutFacet));
        
        erc721Facet = new ERC721Facet();
        stakingFacet = new StakingFacet();
        
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](2);
        cuts[0] = buildAddCutByName(address(erc721Facet), "ERC721Facet");
        cuts[1] = buildAddCutByName(address(stakingFacet), "StakingFacet");
        executeDiamondCut(IDiamondCut(address(diamond)), cuts, address(0), "");
        
        ERC721Facet(address(diamond)).initERC721("Staking NFT", "SNFT");
        
        vm.prank(owner);
        ERC721Facet(address(diamond)).mint(staker, 1, "");
    }

    function testStake() public {
        vm.prank(staker);
        StakingFacet(address(diamond)).stake(1);
        
        (address stakerAddr, uint256 timeStaked) = StakingFacet(address(diamond)).getStakeInfo(1);
        assertEq(stakerAddr, staker);
        assertEq(timeStaked, block.timestamp);
        assertTrue(StakingFacet(address(diamond)).isTokenStaked(1));
    }

    function testUnstake() public {
        vm.prank(staker);
        StakingFacet(address(diamond)).stake(1);
        
        vm.prank(staker);
        StakingFacet(address(diamond)).unstake(1);
        
        assertFalse(StakingFacet(address(diamond)).isTokenStaked(1));
    }

    function testGetStakedTokens() public {
        vm.prank(owner);
        ERC721Facet(address(diamond)).mint(staker, 2, "");
        
        vm.prank(staker);
        StakingFacet(address(diamond)).stake(1);
        
        vm.prank(staker);
        StakingFacet(address(diamond)).stake(2);
        
        uint256[] memory stakedTokens = StakingFacet(address(diamond)).getStakedTokens(staker);
        assertEq(stakedTokens.length, 2);
        assertTrue(stakedTokens[0] == 1 || stakedTokens[0] == 2);
    }

}
