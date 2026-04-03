// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import "../libraries/LibAppStroage.sol";

contract BorrowerFacet {
    event NFTLent(address indexed lender, address indexed borrower, uint256 indexed tokenId, uint256 duration);
    event NFTReturned(address indexed borrower, uint256 indexed tokenId);
    event NFTReclaimed(address indexed lender, uint256 indexed tokenId);

    function lend(uint256 tokenId, address borrower, uint256 duration) external {
        AppStorage storage s = LibAppStorage.appStorage();
        
        require(borrower != address(0), "Invalid borrower");
        require(duration > 0, "Duration must be > 0");
        require(s.owners[tokenId] != address(0), "Token does not exist");
        require(s.owners[tokenId] == msg.sender, "Not the owner");
        require(!s.borrowRecords[tokenId].active, "Already borrowed");

        s.borrowRecords[tokenId] = BorrowRecord({
            lender: msg.sender,
            borrower: borrower,
            expiry: block.timestamp + duration,
            active: true
        });

        emit NFTLent(msg.sender, borrower, tokenId, duration);
    }

    function returnNFT(uint256 tokenId) external {
        AppStorage storage s = LibAppStorage.appStorage();
        BorrowRecord storage record = s.borrowRecords[tokenId];

        require(record.active, "Not borrowed");
        require(msg.sender == record.borrower, "Not the borrower");

        record.active = false;

        emit NFTReturned(msg.sender, tokenId);
    }

    function reclaim(uint256 tokenId) external {
        AppStorage storage s = LibAppStorage.appStorage();
        BorrowRecord storage record = s.borrowRecords[tokenId];

        require(record.active, "Not borrowed");
        require(msg.sender == record.lender, "Not the lender");
        require(block.timestamp >= record.expiry, "Loan not expired");

        record.active = false;

        emit NFTReclaimed(msg.sender, tokenId);
    }

    function getBorrowRecord(uint256 tokenId) external view returns (BorrowRecord memory) {
        return LibAppStorage.appStorage().borrowRecords[tokenId];
    }

    function isBorrowed(uint256 tokenId) external view returns (bool) {
        BorrowRecord storage record = LibAppStorage.appStorage().borrowRecords[tokenId];
        return record.active;
    }

    function getBorrower(uint256 tokenId) external view returns (address) {
        BorrowRecord storage record = LibAppStorage.appStorage().borrowRecords[tokenId];
        if (record.active) {
            return record.borrower;
        }
        return address(0);
    }

    function isLoanExpired(uint256 tokenId) external view returns (bool) {
        BorrowRecord storage record = LibAppStorage.appStorage().borrowRecords[tokenId];
        if (!record.active) return false;
        return block.timestamp >= record.expiry;
    }
}
