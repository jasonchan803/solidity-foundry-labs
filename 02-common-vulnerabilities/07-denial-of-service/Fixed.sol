// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

// 预防措施
// 一个可以避免这种情况的方法就是允许用户自己提回自己的Ether代替直接发送Ether

contract KingOfEther2 {
    address public king;
    uint256 public balance;
    mapping(address => uint256) public balances;

    function claimThrone() external payable {
        require(msg.value > balance, "Need to pay more to become the King");

        balances[king] += balance;

        balance = msg.value;
        king = msg.sender;
    }

    function withdraw() public {
        require(msg.sender != king, "Current king cannot witherdraw");

        uint256 amount = balances[msg.sender];
        balances[msg.sender] = 0;
        (bool sent, ) = payable(msg.sender).call{value: amount}("");
        require(sent, "Failed to send Ether");
    }
}
