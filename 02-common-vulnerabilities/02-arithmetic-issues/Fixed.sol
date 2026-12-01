// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

contract TimeLockFixed {
    mapping(address => uint256) public balances;
    mapping(address => uint256) public lockTime;

    function deposit() external payable {
        balances[msg.sender] += msg.value;
        lockTime[msg.sender] = block.timestamp + 1 weeks;
    }

    function increaseLockTime(uint256 _secondsToIncrease) external {
        lockTime[msg.sender] += _secondsToIncrease;
    }

    function withdraw() external {
        require(balances[msg.sender] > 0, "Insufficient funds");
        require(block.timestamp > lockTime[msg.sender], "Lock time not expired");

        uint256 amount = balances[msg.sender];
        balances[msg.sender] = 0;

        (bool success, ) = msg.sender.call{value: amount}("");
        require(success, "Failed to send Ether");
    }
}

// 在 0.8.x 下，攻击者试图让 lockTime 溢出时，交易会因为算术溢出而 revert。
