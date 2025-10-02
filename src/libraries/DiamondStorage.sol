// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/**
 * @title Diamond Storage Library
 * @dev Library for managing diamond storage layout
 */
library DiamondStorage {
        struct Transaction {
        address destination;
        uint256 value;
        bytes data;
        bool executed;
    }

    struct DiamondState {
        // maps function selector to the facet address
        mapping(bytes4 => address) selectorToFacet;
        // maps facet address to function selectors
        mapping(address => bytes4[]) facetToSelectors;
        // facet addresses
        address[] facetAddresses;
        // ERC20 state variables
        string name;
        string symbol;
        uint256 totalSupply;
        mapping(address => uint256) balances; // Changed from balanceOf to balances
        mapping(address => mapping(address => uint256)) allowance;
        // owner of the diamond
        address contractOwner;

        // Multisig state variables
        address[] owners;
        mapping(address => bool) isOwner;
        uint256 required;
        mapping(uint256 => Transaction) transactions;
        mapping(uint256 => mapping(address => bool)) confirmations;
        uint256 transactionCount;
    }

    // Storage position for the diamond state
    bytes32 constant DIAMOND_STORAGE_POSITION = keccak256("diamond.standard.diamond.storage");

    /// @notice Get the diamond state from storage
    /// @return ds Diamond state
    function diamondStorage() internal pure returns (DiamondState storage ds) {
        bytes32 position = DIAMOND_STORAGE_POSITION;
        assembly {
            ds.slot := position
        }
    }
}
