// SPDX-License-Identifier: MIT
pragma solidity 0.8.27;

struct AppStorage {
    // ERC721
    string name;
    string symbol;
    uint256 totalSupply;
    mapping(uint256 => address) owners;
    mapping(address => uint256) balances;
    mapping(uint256 => address) tokenApprovals;
    mapping(address => mapping(address => bool)) operatorApprovals;
    mapping(uint256 => string) tokenURIs;

    // ERC2020
    string erc20Name;
    string erc20Symbol;
    uint8 erc20Decimals;
    uint256 erc20TotalSupply;
    mapping(address => uint256) erc20Balances;
    mapping(address => mapping(address => uint256)) erc20Allowances;

    // Multisig
    address[] multisigOwners;
    uint256 multisigThreshold;
    uint256 txCount;
    mapping (address => bool) isMultisigOwner;
    mapping (uint256 => MultisigTx) transactions;
    mapping (uint256 => mapping (address => bool)) confirmations;

    // Staking
    mapping (uint256 => address) stakedBy;
    mapping (uint256 => uint256) stakedAt;
    mapping (address => uint256[]) stakedTokens;
    mapping (uint256 => bool) isStaked;

    // Borrowing
    mapping (uint256 => BorrowRecord) borrowRecords;

    // Marketplace
    mapping (uint256 => Listing) listings;

}

struct MultisigTx {
    address to;
    bytes data;
    bool executed;
    uint256 confirmationCount;
}

struct BorrowRecord {
    address lender;
    address borrower;
    uint256 expiry;
    bool active;
}

struct Listing {
    address seller;
    uint256 price;
    bool active;
}

library LibAppStorage {
    
    function appStorage() internal pure returns (AppStorage storage ds) {
        
        assembly {
            ds.slot := 0
        }
    }
}