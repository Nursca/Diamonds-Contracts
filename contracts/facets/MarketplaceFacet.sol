// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import "../libraries/LibAppStroage.sol";
import "../facets/ERC20Facet.sol";

contract MarketplaceFacet {
    event NFTListed(address indexed seller, uint256 indexed tokenId, uint256 price);
    event NFTSold(address indexed seller, address indexed buyer, uint256 indexed tokenId, uint256 price);
    event ListingCancelled(address indexed seller, uint256 indexed tokenId);

    function listNFT(uint256 tokenId, uint256 price) external {
        AppStorage storage s = LibAppStorage.appStorage();
        
        require(price > 0, "Price must be > 0");
        require(s.owners[tokenId] != address(0), "Token does not exist");
        require(s.owners[tokenId] == msg.sender, "Not the owner");
        require(!s.listings[tokenId].active, "Already listed");

        s.listings[tokenId] = Listing({
            seller: msg.sender,
            price: price,
            active: true
        });

        emit NFTListed(msg.sender, tokenId, price);
    }

    function buyNFT(uint256 tokenId) external {
        AppStorage storage s = LibAppStorage.appStorage();
        Listing storage listing = s.listings[tokenId];

        require(listing.active, "Not for sale");
        address seller = listing.seller;
        uint256 price = listing.price;

        require(s.erc20Balances[msg.sender] >= price, "Insufficient balance");

        LibERC20.transferFrom(s, msg.sender, seller, price);

        _transferNFT(s, seller, msg.sender, tokenId);

        listing.active = false;

        emit NFTSold(seller, msg.sender, tokenId, price);
    }

    function cancelListing(uint256 tokenId) external {
        AppStorage storage s = LibAppStorage.appStorage();
        Listing storage listing = s.listings[tokenId];

        require(listing.active, "Not listed");
        require(listing.seller == msg.sender, "Not the seller");

        listing.active = false;

        emit ListingCancelled(msg.sender, tokenId);
    }

    function getListing(uint256 tokenId) external view returns (Listing memory) {
        return LibAppStorage.appStorage().listings[tokenId];
    }

    function _transferNFT(AppStorage storage s, address from, address to, uint256 tokenId) internal {
        require(s.owners[tokenId] == from, "Wrong owner");
        require(to != address(0), "Transfer to zero");

        delete s.tokenApprovals[tokenId];

        s.balances[from]--;
        s.balances[to]++;
        s.owners[tokenId] = to;
    }

    function isListed(uint256 tokenId) external view returns (bool) {
        return LibAppStorage.appStorage().listings[tokenId].active;
    }
}
