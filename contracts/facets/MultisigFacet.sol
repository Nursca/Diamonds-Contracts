// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import "../libraries/LibAppStroage.sol";
import "../interfaces/IDiamondCut.sol";
import "../libraries/LibDiamond.sol";

contract MultisigFacet {
    event UpgradeProposed(uint256 indexed txId, address indexed proposer);
    event UpgradeConfirmed(uint256 indexed txId, address indexed signer);
    event UpgradeExecuted(uint256 indexed txId);
    event OwnerAdded(address indexed owner);
    event OwnerRemoved(address indexed owner);
    event ThresholdChanged(uint256 newThreshold);

    function initMultisig(address[] calldata owners, uint256 threshold) external {
        AppStorage storage s = LibAppStorage.appStorage();
        require(s.multisigOwners.length == 0, "Already initialized");
        require(owners.length > 0, "No owners");
        require(threshold > 0 && threshold <= owners.length, "Invalid threshold");

        for (uint256 i = 0; i < owners.length; i++) {
            address owner = owners[i];
            require(owner != address(0), "Invalid owner");
            require(!s.isMultisigOwner[owner], "Duplicate owner");
            
            s.multisigOwners.push(owner);
            s.isMultisigOwner[owner] = true;
        }
        s.multisigThreshold = threshold;
    }

    function proposeUpgrade(
        IDiamondCut.FacetCut[] calldata cuts,
        address init,
        bytes calldata initCalldata
    ) external returns (uint256 txId) {
        AppStorage storage s = LibAppStorage.appStorage();
        require(s.isMultisigOwner[msg.sender], "Not a multisig owner");

        txId = s.txCount;
        s.txCount++;

        bytes memory data = abi.encodeWithSignature(
            "diamondCut((address,uint8,bytes4[])[],address,bytes)",
            cuts,
            init,
            initCalldata
        );

        s.transactions[txId] = MultisigTx({
            to: address(this),
            data: data,
            executed: false,
            confirmationCount: 0
        });

        emit UpgradeProposed(txId, msg.sender);
    }

    function confirmUpgrade(uint256 txId) external {
        AppStorage storage s = LibAppStorage.appStorage();
        require(s.isMultisigOwner[msg.sender], "Not a multisig owner");
        require(!s.transactions[txId].executed, "Transaction already executed");
        require(!s.confirmations[txId][msg.sender], "Already confirmed");

        s.confirmations[txId][msg.sender] = true;
        s.transactions[txId].confirmationCount++;

        emit UpgradeConfirmed(txId, msg.sender);
    }

    function executeUpgrade(
        IDiamondCut.FacetCut[] calldata cuts,
        address init,
        bytes calldata initCalldata,
        uint256 txId
    ) external {
        AppStorage storage s = LibAppStorage.appStorage();
        require(s.isMultisigOwner[msg.sender], "Not a multisig owner");
        require(!s.transactions[txId].executed, "Already executed");
        require(s.transactions[txId].confirmationCount >= s.multisigThreshold, "Not enough confirmations");

        s.transactions[txId].executed = true;

        LibDiamond.diamondCut(cuts, init, initCalldata);

        emit UpgradeExecuted(txId);
    }

    function addOwner(address newOwner) external {
        AppStorage storage s = LibAppStorage.appStorage();
        require(s.isMultisigOwner[msg.sender], "Not authorized");
        require(newOwner != address(0), "Invalid owner");
        require(!s.isMultisigOwner[newOwner], "Already an owner");

        s.multisigOwners.push(newOwner);
        s.isMultisigOwner[newOwner] = true;

        emit OwnerAdded(newOwner);
    }

    function removeOwner(address ownerToRemove) external {
        AppStorage storage s = LibAppStorage.appStorage();
        require(s.isMultisigOwner[msg.sender], "Not authorized");
        require(s.isMultisigOwner[ownerToRemove], "Not an owner");
        require(s.multisigOwners.length > 1, "Cannot remove last owner");

        s.isMultisigOwner[ownerToRemove] = false;

        for (uint256 i = 0; i < s.multisigOwners.length; i++) {
            if (s.multisigOwners[i] == ownerToRemove) {
                s.multisigOwners[i] = s.multisigOwners[s.multisigOwners.length - 1];
                s.multisigOwners.pop();
                break;
            }
        }

        emit OwnerRemoved(ownerToRemove);
    }

    function changeThreshold(uint256 newThreshold) external {
        AppStorage storage s = LibAppStorage.appStorage();
        require(s.isMultisigOwner[msg.sender], "Not authorized");
        require(newThreshold > 0 && newThreshold <= s.multisigOwners.length, "Invalid threshold");

        s.multisigThreshold = newThreshold;

        emit ThresholdChanged(newThreshold);
    }
    function getOwners() external view returns (address[] memory) {
        return LibAppStorage.appStorage().multisigOwners;
    }

    function getThreshold() external view returns (uint256) {
        return LibAppStorage.appStorage().multisigThreshold;
    }

    function getTransaction(uint256 txId) external view returns (MultisigTx memory) {
        return LibAppStorage.appStorage().transactions[txId];
    }

    function getConfirmationCount(uint256 txId) external view returns (uint256) {
        return LibAppStorage.appStorage().transactions[txId].confirmationCount;
    }
}
