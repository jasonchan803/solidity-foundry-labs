// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

// 漏洞
// 如果一个地址它是合约地址，那么存储在地址里面代码大小一定会大于0对吗？
// 让我们来看看，如何创造一个有代码的合约地址并且它的真实大小为0

contract Target {
    function isContract(address account) public view returns (bool) {
    // 因为代码只会在合约构造结束后被存储，这个方法依赖 extcodesize（当时的大小）
    // 所以在合约的构造阶段，它会返回大小为0
        uint256 size;
        assembly {
            size := extcodesize(account)
        }
        return size > 0;
    }

    bool public pwned = false;

    function protected() external {
        require(!isContract(msg.sender), "no contract allowed");
        pwned = true;
    }
}
