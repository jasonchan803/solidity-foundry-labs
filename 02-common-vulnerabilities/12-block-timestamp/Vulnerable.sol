// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

// 漏洞
// block.timestamp 可以被矿工们通过以下的限制条件进行篡改
// 区块时间戳受到共识规则约束，它的时间不可以早于父块的时间，它的时间不可以太远于未来的时间
// 区块生产者在协议允许的范围内可能对时间戳产生一定影响，
// 但具体约束取决于所使用的区块链和共识机制。
// 因此，不应该把 block.timestamp 当作安全随机数来源。

/*
轮盘赌是一个游戏，在这个游戏里面，你可以赢取合约中所有的Ether
只要你能在一个特别的时间点提交交易
一个玩家需要发送10 Ether，赢这个游戏只需要这笔交易提交的时间和15之间余数为0
*/

/*
1、使用10 Ether 部署 Roulette
2、Eve 运行一个强大的矿工节点，因此它可以篡改区块时间戳
3、Eve 在未来设置一个与15余数为0的数作为区块时间戳，具有区块生产或排序影响力的参与者可能影响区块时间戳和交易包含，但不能简单保证任意指定时间戳一定被接受
4、Eve 的区块成功被打包上链，所以Eva的交易也成功在这个时间提交，Eva赢得这个轮盘赌游戏
*/

contract Roulette {
    uint256 public pastBlockTime;

    constructor() payable {}

    function spin() external payable {
        require(msg.value == 10 ether);    // 玩这个游戏必须发送10 ether
        require(block.timestamp != pastBlockTime);    // 防止相同时间戳下重复参与，并不等于限制每个区块只能执行一次。

        pastBlockTime = block.timestamp;

        if (block.timestamp % 15 == 0){
            (bool sent, ) = msg.sender.call{value: address(this).balance}("");
            require(sent, "Failed to send Ether");
        }
    }
}

// 预防措施
// 永远不要把 block.timestamp 用作随机性的来源和随机数生成器
// block.timestamp 是可预测的链上数据，即使受到共识规则约束，也不适合作为安全随机数来源。

/*
"entropy"（熵）的理解
在计算机科学和密码学中，熵指的是：
随机性的度量​ - 不确定性的程度
不可预测性​ - 无法预测下一个值的能力
信息熵​ - 数据的随机程度
简单比喻：
高熵：完美的骰子滚动（完全不可预测）
低熵：有规律的序列（可预测）
零熵：固定的数字（完全确定）
*/
