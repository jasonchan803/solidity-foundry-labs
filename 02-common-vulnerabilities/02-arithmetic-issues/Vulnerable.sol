// SPDX-License-Identifier: MIT
pragma solidity ^0.7.6;
/*
Solidity < 0.8 版本
    整数溢出不会抛出任何错误

Solidity > 0.8 版本
    默认行为是整数溢出会抛出错误，除非使用 uncheck{}
*/

// 这个合约设计用于时间锁保险库
// 用户可以存款到这个合约但至少一周时间才可能提出来
// 用户同样可以延长这个等待时间，让存款时间超过1周的等待期

/*
1、部署 TimeLock 合约
2、部署 实例化的 TimeLock 和 Attack 合约
3、调用 Attack.attack() 发送1个ETH，你将会立刻可以提出你的ETH

发生了什么？
Attack 导致 TimeLock.lockTime 溢出为0，因此能够不需要等待1周就马上提现
*/
contract TimeLock {
    mapping (address => uint256) public balances;
    mapping (address => uint256) public lockTime;

    function deposit() external payable {
        balances[msg.sender] += msg.value;
        lockTime[msg.sender] = block.timestamp + 1 weeks;
    }

    function increaseLockTime(uint256 _secondsToIncrease) public {
        lockTime[msg.sender] += _secondsToIncrease;
    }

    function withdraw() public {
        require(balances[msg.sender] > 0, "Insufficient funds");
        require(block.timestamp > lockTime[msg.sender], "Lock time not expired");

        uint256 amount = balances[msg.sender];
        balances[msg.sender] = 0;

        (bool success, ) = msg.sender.call{value: amount}("");
        require(success, "Fail to send Ether");
    }
}
