// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

// 合约可以通过调用 selfdestruct 使合约从区块链中删除
// selfdestruct 会将剩余所有的ETH发送到指定的地址
// 这个方法会导致合约容易收到攻击
// 一个恶意的合约可以利用 selfdestruct 强制把ETH发送到任意的地址（不会检查这个合约的是否能接受，绕过所有限制直接发送）

/*
这个游戏的目标是成为第7个存入1个ETH的玩家
玩家每次只能存入1个ETH
胜利者可以提现所有的ETH

1、部署游戏合约
2、玩家（Alice和Bob）决定参与这个游戏，并且各存入了1个ETH
3、部署实例化的 游戏合约 和 Attack合约
4、调用Attack.attack 发送5个ETH，这会中断游戏，导致没有人能成为赢家

这发生了什么？
Attack 会强制让游戏合约的账户金额去到7个ETH
现在没有人可以存款并且赢家也不能被设置
*/

contract EtherGame {
    uint256 public constant TARGET_AMOUNT = 7 ether;
    address public winner;

    function deposit() public payable {
        require(msg.value == 1 ether, "You can only send 1 Ether");

        uint256 balance = address(this).balance;
        require(balance <= TARGET_AMOUNT, "Game over");

        if (balance == TARGET_AMOUNT) {
            winner = msg.sender;
        }
    }

    function claimReward() public {
        require(msg.sender == winner, "Not winner");

        (bool sent,) = msg.sender.call{value:address(this).balance}("");
        require(sent, "Failed to send Ether");
    }
}
