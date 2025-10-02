// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Strings} from "@openzeppelin/contracts/utils/Strings.sol";
import {Base64} from "@openzeppelin/contracts/utils/Base64.sol";

contract ERC20MetaURIFacet {
    function tokenURI(uint256 /*_tokenId*/) external pure returns (string memory) {
        string memory name = "MOSAS Token";
        string memory description = "A token with an on-chain SVG logo.";
        string memory image = svgLogo();

        return
            string(
                abi.encodePacked(
                    'data:application/json;base64,',
                    Base64.encode(
                        bytes(
                            abi.encodePacked(
                                '{"name":"', name, '", "description":"', description, '", "image": "', image, '"}'
                            )
                        )
                    )
                )
            );
    }

    function svgLogo() internal pure returns (string memory) {
        string memory svg = '<svg width="100" height="100" xmlns="http://www.w3.org/2000/svg"><rect width="100" height="100" style="fill:rgb(255,0,255);stroke-width:3;stroke:rgb(0,0,0)" /></svg>';
        return string(abi.encodePacked('data:image/svg+xml;base64,', Base64.encode(bytes(svg))));
    }
}
