// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

// 漏洞
// 区块哈希值 和 区块时间戳 并不是可以可信的随机数来源

/*
如果 Remix 当前使用的环境无法方便地模拟所需区块上下文，可以使用 Ganache 等本地链环境进行测试。
npm i -g ganache-cli
ganache-cli
在 Remix 中切换环境到 Web3 provider
*/

/*
猜随机数是一个可以让你赢得1个ETH的游戏，如果你可以猜到通过 blockhash 和 timestamp 生成的伪随机数

乍眼一看，这看起来不可能猜到正确的数字，但让我们来看看这多容易获胜

1、Alice 部署 GuessTheRandomNumber合约 并附带了1个ETH
2、Eve 部署了 Attack合约
3、Eve 调用了 Attack.attack() 并赢得了1个ETH

发生了什么？
Attack() 计算出正确的答案，通过简单的复制代码计算出来的随机数
*/

contract GuessTheRandomNumber {
    constructor() payable {}
    bool public sended;

    function guess(uint256 _guess) public {
        uint256 answer = uint256(
            keccak256(
            abi.encodePacked(blockhash(block.number - 1), block.timestamp)
            )
        );

        if (_guess == answer && sended == false) {
            bool sended = true;
            (bool sent,) = msg.sender.call{value: 1 ether}("");
            require(sent, "Fail to send Ether");
        }
    }
}
