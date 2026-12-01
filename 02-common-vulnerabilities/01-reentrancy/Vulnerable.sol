// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

/*
EtherStore 是一个可以让你存入和提取ETH的合约
这个合约容易收到重入攻击
让我们看为什么

1、部署 EtherStore
2、分别从 Account1（Alice） 和 Account2（Bob） 各存入1个ETH到 EtherStore 合约
3、在实例化的 EtherStore 合约中部署 Attack 合约
4、调用 Attack.attack() 发送1个ETH（使用Account3（Eve）），你会获得3个ETH回来（2个ETH从Alice和Bob账户中，加上1个你发送的ETH）

到底发生了什么？
attack() 会多次调用 EtherStore.withdraw() 在EtherStore.withdraw() 完成执行之前

下面是函数之间是如何调用的
Attack.attack => EtherStore.deposit() => EtherStore.withdraw() => Attack.fallback()（收到1个ETH） => 
EtherStore.withdraw() => Attack.fallback()（收到1个ETH） => EtherStore.withdraw() => Attack.fallback()（收到1个ETH）   
*/

contract EtherStore {
    mapping ( address => uint ) public balances;

    function deposit() public payable {
        balances[msg.sender] += msg.value;
    }

    function withdraw() public {
        uint bal = balances[msg.sender];
        require(bal > 0); // 确保用户的余额大于0
        (bool sent, ) = msg.sender.call{value: bal}("");// 发送全部ETH
        require(sent, "Failed to send Ether");
        balances[msg.sender] = 0; // 更新余额
    }
    
    function getBalance() public view returns (uint256) {
        return balances[msg.sender];
    }
}
