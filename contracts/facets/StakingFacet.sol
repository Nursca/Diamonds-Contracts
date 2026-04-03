// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import "../libraries/LibAppStroage.sol";

contract StakingFacet {
    event Staked(address indexed staker, uint256 indexed tokenId, uint256 timestamp);
    event Unstaked(address indexed staker, uint256 indexed tokenId, uint256 timestamp);

    function stake(uint256 tokenId) external {
        AppStorage storage s = LibAppStorage.appStorage();
        address staker = msg.sender;

        require(s.owners[tokenId] != address(0), "Token does not exist");
        require(s.owners[tokenId] == staker, "Not the token owner");
        require(!s.isStaked[tokenId], "Token already staked");

        s.stakedBy[tokenId] = staker;
        s.stakedAt[tokenId] = block.timestamp;
        s.isStaked[tokenId] = true;
        s.stakedTokens[staker].push(tokenId);

        emit Staked(staker, tokenId, block.timestamp);
    }

    function unstake(uint256 tokenId) external {
        AppStorage storage s = LibAppStorage.appStorage();
        require(s.isStaked[tokenId], "Token is not staked");
        require(s.stakedBy[tokenId] == msg.sender, "Not the original staker");

        s.isStaked[tokenId] = false;
        delete s.stakedBy[tokenId];
        delete s.stakedAt[tokenId];

        _removeFromStakedTokens(s, msg.sender, tokenId);

        emit Unstaked(msg.sender, tokenId, block.timestamp);
    }

    function getStakeInfo(uint256 tokenId) external view returns (address staker, uint256 timeStaked) {
        AppStorage storage s = LibAppStorage.appStorage();
        staker = s.stakedBy[tokenId];
        timeStaked = s.stakedAt[tokenId];
    }

    function getStakedTokens(address staker) external view returns (uint256[] memory) {
        return LibAppStorage.appStorage().stakedTokens[staker];
    }

    function isTokenStaked(uint256 tokenId) external view returns (bool) {
        return LibAppStorage.appStorage().isStaked[tokenId];
    }

    function _removeFromStakedTokens(AppStorage storage s, address staker, uint256 tokenId) internal {
        uint256[] storage tokens = s.stakedTokens[staker];
        for (uint256 i = 0; i < tokens.length; i++) {
            if (tokens[i] == tokenId) {
                tokens[i] = tokens[tokens.length - 1];
                tokens.pop();
                break;
            }
        }
    }
}
