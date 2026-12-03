// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

/*
成为以太坊国王
通过发送比上一个国王更多的ETH成为新的以太坊国王，上一个国王的将会被退回他所发送的ETH
*/

/*
1、部署 KingOfEther
2、Alice 通过 claimThrone() 发送1个Ether成为国王
3、Bob 通过 claimThrone() 发送2个Ether成为新国王，Alice收到1个Ether的退款
4、通过 KingOfEther的地址 部署Attack
5、调用 attack() 发送3个Ether
6、当前的国王变成Attack，并且没有人能成为新的国王

发生了什么？
Attack成为国王，所有想成为新国王的而去调用 claimThrone() 发送更多的Ether都会被拒绝
由于Attack没有receive和fallback函数，无法接受Ether，所以在设置新国王前，就会拒绝Ether的退款，导致交易回滚，永远无法设置新国王
*/

contract KingOfEther {
    address public king;
    uint256 public balance;

    event NewChallenge(address challenger, uint256 amount);
    event RefundAttempt(address oldKing, uint256 amount, bool success);
    event NewKingCrowned(address newKing, uint256 newBalance);

    function claimThrone() external payable {
        emit NewChallenge(msg.sender, msg.value);
        require(msg.value > balance, "Need to pay more to become the King");

        if (king != address(0)) {
            (bool sent,) = king.call{value: balance}("");
            emit RefundAttempt(king, balance, sent);
            require(sent, "Failed to send Ether");
        }

        king = msg.sender;
        balance = msg.value;
        emit NewKingCrowned(msg.sender, msg.value);
    }
}
