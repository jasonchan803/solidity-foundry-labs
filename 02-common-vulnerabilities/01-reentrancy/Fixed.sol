// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

/*
预防措施
    确保所有状态变量在调用外部函数之前完成更新
    使用防重锁修饰符
*/

contract EtherStoreFixed is ReentrancyGuard {
    mapping(address => uint256) public balances;

    function deposit() external payable {
        balances[msg.sender] += msg.value;
    }

    function withdraw() external noReentrant {
        uint256 bal = balances[msg.sender];
        require(bal > 0, "Insufficient balance");

        balances[msg.sender] = 0;

        (bool sent, ) = msg.sender.call{value: bal}("");
        require(sent, "Failed to send Ether");
    }
}

contract ReentrancyGuard {
    bool internal locked;

    modifier noReentrant() {
        require(!locked, "No reentrancy");
        locked = true;
        _;
        locked = false;
    }
}

// 这里同时使用了 Checks-Effects-Interactions（CEI） 和 Reentrancy Guard。
// 实际项目中要根据具体场景决定防护措施，不是每个函数都必须同时使用两者。
