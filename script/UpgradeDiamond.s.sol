// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Script.sol";
import "../src/facets/SwapFacet.sol";
import "../src/facets/MultisigFacet.sol";
import "../src/facets/ERC20MetaURIFacet.sol";
import "../src/interfaces/IDiamondCut.sol";

contract UpgradeDiamond is Script {
    // TODO: Replace with your deployed diamond address
    address public constant DIAMOND_ADDRESS = 0x5D3e606631753efF74dB5B787f360E8a24eB23Ae;

    function run() external {
        vm.startBroadcast();

        // Deploy new facets
        SwapFacet swapFacet = new SwapFacet();
        MultisigFacet multisigFacet = new MultisigFacet();
        ERC20MetaURIFacet erc20MetaURIFacet = new ERC20MetaURIFacet();

        console.log("SwapFacet deployed at:", address(swapFacet));
        console.log("MultisigFacet deployed at:", address(multisigFacet));
        console.log("ERC20MetaURIFacet deployed at:", address(erc20MetaURIFacet));

        // Prepare the diamond cut
        IDiamondCut.FacetCut[] memory cut = new IDiamondCut.FacetCut[](3);

        // Add SwapFacet
        bytes4[] memory swapSelectors = new bytes4[](1);
        swapSelectors[0] = SwapFacet.swapEthForTokens.selector;
        cut[0] = IDiamondCut.FacetCut({
            facetAddress: address(swapFacet),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: swapSelectors
        });

        // Add MultisigFacet
        bytes4[] memory multisigSelectors = new bytes4[](5);
        multisigSelectors[0] = MultisigFacet.addOwner.selector;
        multisigSelectors[1] = MultisigFacet.removeOwner.selector;
        multisigSelectors[2] = MultisigFacet.submitTransaction.selector;
        multisigSelectors[3] = MultisigFacet.confirmTransaction.selector;
        multisigSelectors[4] = MultisigFacet.executeTransaction.selector;
        cut[1] = IDiamondCut.FacetCut({
            facetAddress: address(multisigFacet),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: multisigSelectors
        });

        // Add ERC20MetaURIFacet
        bytes4[] memory metaUriSelectors = new bytes4[](1);
        metaUriSelectors[0] = ERC20MetaURIFacet.tokenURI.selector;
        cut[2] = IDiamondCut.FacetCut({
            facetAddress: address(erc20MetaURIFacet),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: metaUriSelectors
        });

        // Prepare initialization call
        address[] memory owners = new address[](1);
        owners[0] = msg.sender;
        bytes memory initCalldata = abi.encodeWithSelector(
            bytes4(keccak256("init(address[],uint256)")),
            owners,
            1 // required confirmations
        );

        // Execute the diamond cut
        IDiamondCut(DIAMOND_ADDRESS).diamondCut(cut, address(multisigFacet), initCalldata);

        console.log("Diamond upgrade complete!");

        vm.stopBroadcast();
    }
}