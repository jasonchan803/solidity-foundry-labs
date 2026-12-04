// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

// 漏洞
// 交易在被确认之前需要一点时间，攻击者可以监视内存池，通过提高gas发送交易，使得他的交易可以被纳入同一区块中并且
// 早于区块原有的交易，这个机制可以使得攻击者打乱交易的顺序从而达到他的目的

/*
Alice设计了一个猜谜游戏
你可以赢得10个Ether，如果你可以找到正确的字符并且哈希为目标哈希值
让我们看看这个合约的前置交易漏洞
*/

/*
1、Alice 使用10 Ether部署了 FindThisHash合约
2、Bob 发现这个正确的字符("Ethereum")并将其哈希为目标哈希值
3、Bob 设置gas费(15 gwei)调用 sovle("Ethereum")
4、Eve 监视内存池，等待答案的提交
5、Eve 看见Bob 的答案然后设置比Bob更高的gas费(100 gwei)去调用 sovle("Ethereum")
6、Eve 的交易在Bob 的交易之前被确认，Eva 赢得10个Ether

这发生了什么？
交易在被确认之前需要一点时间
交易在没确认之前都会放进交易的内存池
使用更高的Gas费交易通常会优先打包确认
攻击者可以通过内存池获取答案，然后以更高的gas费发送交易，这样他的交易就可以被纳入同一区块中并且早于原有的交易
*/

contract FindThisHash {
    bytes32 public constant hash = 
    0x564ccaf7594d66b1eaaea24fe01f0585bf52ee70852af4eac0cc4b04711cd0e2;

    constructor() payable {}

    function solve(string memory solution) public {
        require(
            hash == keccak256(abi.encodePacked(solution)),"Incorrect answer"
        );

        (bool sent,) = msg.sender.call{value: 10 ether}("");
        require(sent, "Failed to send Ether");
    }
}
