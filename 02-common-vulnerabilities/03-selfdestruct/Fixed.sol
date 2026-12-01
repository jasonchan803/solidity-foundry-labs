// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

// 预防措施
// 永远不要依赖和相信 Address(this).balance 

contract EtherGame2 {
    uint256 public constant TARGET_AMOUNT = 7 ether;
    uint256 public balance;
    address public winner;

    function deposit() public payable {
        require(msg.value == 1 ether, "You can only send 1 Ether");

        balance += msg.value;
        require(balance <= TARGET_AMOUNT, "Game over");

        if (balance == TARGET_AMOUNT) {
            winner = msg.sender;
        }
    }

    function claimReward() public {
        require(msg.sender == winner, "Not winner");
        uint256 bal = balance;
        balance = 0;
        (bool sent, ) = msg.sender.call{value:bal}("");
        require(sent, "Fail to send Ether");
    }
}
