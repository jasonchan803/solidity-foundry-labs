// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;
// msg.sender 和 tx.origin 之间有什么不一样？
// 如果合约A 调用合约B ，然后合约B 调用合约C，那么相对于合约C ,合约B 就是msg.sender，合约A 就是tx.oirgin

// 漏洞
// 一个恶意的合约可以欺骗合约的所有者去调用只有所有者可以调用的合约

/*
Wallet 是一个简单合约，且只有合约的所有者才能够发送Ether到其他的地址，Wallet.transfer()使用tx.origin去检查
调用者是否为所有者，让我们来看看怎么破解这个合约
*/

/*
1、Alice 使用10个Ether部署了 Wallet合约
2、Eve 使用Alice的Wallet地址部署了 Attack合约
3、Eve 欺骗Alice去调用 Attack.attack()
4、Eve 成功从Alice的钱包中盗取Ether

发生了什么？
Alice 被欺骗去调用 Attack.attack()，在Attack.attack()中，它要求Alice的钱包发送所有的资金到Eve的地址
由于 tx.origin是交易的原始发起者，也就是说，tx.origin在Wallet.transfer()等同于Alice的地址，所以他会批准这笔转账
把钱包中的所有Ether发送给Eve
*/

contract Wallet {
    address public owner;

    constructor() payable {
        owner = msg.sender;
    }

    function transfer(address payable _to, uint256 _amount) public {
    //  在权限验证的时候，使用 msg.sender 代替 tx.origin
        require(tx.origin == owner, "Not owner");

        (bool sent, ) = _to.call{value: _amount}("");
        require(sent, "Failed to send Ether");
    }
}
