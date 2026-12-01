// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

/*
预防措施
    确保所有状态变量在调用外部函数之前完成更新
    使用防重锁修饰符
*/
contract ReentrancyGuard {
    bool internal locked;

    modifier noReentrant() {
        require(!locked, "No reentrancy");
        locked = true;
        _;
        locked = false;
    }
}
