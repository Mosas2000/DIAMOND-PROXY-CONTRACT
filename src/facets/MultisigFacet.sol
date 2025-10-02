// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {DiamondStorage} from "../libraries/DiamondStorage.sol";

contract MultisigFacet {

    event Submission(uint256 indexed transactionId);
    event Confirmation(address indexed sender, uint256 indexed transactionId);
    event Execution(uint256 indexed transactionId);
    event ExecutionFailure(uint256 indexed transactionId);

    modifier onlyWallet() {
        require(msg.sender == address(this), "Not wallet");
        _;
    }

    modifier ownerDoesNotExist(address owner) {
        DiamondStorage.DiamondState storage ds = DiamondStorage.diamondStorage();
        require(!ds.isOwner[owner], "Owner exists");
        _;
    }

    modifier ownerExists(address owner) {
        DiamondStorage.DiamondState storage ds = DiamondStorage.diamondStorage();
        require(ds.isOwner[owner], "Owner does not exist");
        _;
    }

    modifier transactionExists(uint256 transactionId) {
        DiamondStorage.DiamondState storage ds = DiamondStorage.diamondStorage();
        require(transactionId < ds.transactionCount, "Transaction does not exist");
        _;
    }

    modifier notConfirmed(uint256 transactionId, address sender) {
        DiamondStorage.DiamondState storage ds = DiamondStorage.diamondStorage();
        require(!ds.confirmations[transactionId][sender], "Already confirmed");
        _;
    }

    modifier notExecuted(uint256 transactionId) {
        DiamondStorage.DiamondState storage ds = DiamondStorage.diamondStorage();
        require(!ds.transactions[transactionId].executed, "Already executed");
        _;
    }

    function init(address[] memory _owners, uint256 _required) external {
        DiamondStorage.DiamondState storage ds = DiamondStorage.diamondStorage();
        require(ds.owners.length == 0, "Already initialized");
        require(_owners.length > 0, "Owners required");
        require(_required > 0 && _required <= _owners.length, "Invalid required confirmations");

        for (uint256 i = 0; i < _owners.length; i++) {
            address owner = _owners[i];
            require(owner != address(0), "Invalid owner");
            require(!ds.isOwner[owner], "Duplicate owner");
            ds.isOwner[owner] = true;
            ds.owners.push(owner);
        }
        ds.required = _required;
    }

    function addOwner(address owner) external onlyWallet ownerDoesNotExist(owner) {
        DiamondStorage.DiamondState storage ds = DiamondStorage.diamondStorage();
        ds.isOwner[owner] = true;
        ds.owners.push(owner);
    }

    function removeOwner(address owner) external onlyWallet ownerExists(owner) {
        DiamondStorage.DiamondState storage ds = DiamondStorage.diamondStorage();
        ds.isOwner[owner] = false;
        for (uint256 i = 0; i < ds.owners.length - 1; i++) {
            if (ds.owners[i] == owner) {
                ds.owners[i] = ds.owners[ds.owners.length - 1];
                break;
            }
        }
        ds.owners.pop();
    }

    function submitTransaction(address destination, uint256 value, bytes calldata data) external returns (uint256 transactionId) {
        DiamondStorage.DiamondState storage ds = DiamondStorage.diamondStorage();
        transactionId = ds.transactionCount;
        ds.transactions[transactionId] = DiamondStorage.Transaction({
            destination: destination,
            value: value,
            data: data,
            executed: false
        });
        ds.transactionCount++;
        emit Submission(transactionId);
    }

    function confirmTransaction(uint256 transactionId) external ownerExists(msg.sender) transactionExists(transactionId) notConfirmed(transactionId, msg.sender) {
        DiamondStorage.DiamondState storage ds = DiamondStorage.diamondStorage();
        ds.confirmations[transactionId][msg.sender] = true;
        emit Confirmation(msg.sender, transactionId);
    }

    function executeTransaction(uint256 transactionId) external ownerExists(msg.sender) transactionExists(transactionId) notExecuted(transactionId) {
        DiamondStorage.DiamondState storage ds = DiamondStorage.diamondStorage();
        uint256 confirmationCount = 0;
        for (uint256 i = 0; i < ds.owners.length; i++) {
            if (ds.confirmations[transactionId][ds.owners[i]]) {
                confirmationCount++;
            }
        }

        require(confirmationCount >= ds.required, "Not enough confirmations");

        DiamondStorage.Transaction storage t = ds.transactions[transactionId];
        t.executed = true;

        (bool success, ) = t.destination.call{value: t.value}(t.data);
        if (success) {
            emit Execution(transactionId);
        } else {
            emit ExecutionFailure(transactionId);
        }
    }
}