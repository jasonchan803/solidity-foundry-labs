// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

// 漏洞
// 结合两种漏洞，重入漏洞和隐藏恶意代码漏洞，我们可以构建一个合约去识别那些恶意的用户

/*
Bank 是一个可以调用 Logger 中 log events 的合约
Bank.withdraw() 容易受到重入漏洞攻击
因此黑客可以通过这个漏洞尝试转走Bank 里面的Ether
但实际这个重入漏洞程序是给黑客的一个诱饵
通过使用Honeypot合约部署Bank，代替Logger合约，这个合约会成变针对黑客的一个陷阱，让我们来看看
*/

/*
1、Alice 部署了Honeypot
2、Alice 使用Honeypot 的地址部署了Bank
3、Alice 存入1个Ether 进入Bank
4、Eve 发现Bank.withdraw() 有重入漏洞并且决定入侵它
5、Eve 使用Bank 的地址部署了Attack
6、Eve 使用1个Ether 调用Attack.attack() 但交易失败了

发生了什么？
Eve 调用了Attack.attack() 并且开始从Bank中提取Ether
当最后一个Bank.withdraw() 即将完成时，它会调用logger.log()，因为它是最后一个函数
logger.log() 会调用Honeypot.log() 然后回滚，导致交易失败
*/

contract Bank {
    mapping (address => uint256) balances;
    Logger logger;
    constructor(Logger _logger){
        logger = _logger;
    }

    function deposit() public payable {
        balances[msg.sender] += msg.value;

        logger.log(msg.sender, msg.value, "Deposit");
    }

function withdraw(uint256 _amount) public {
        // 官方文档并没下面这行代码，这会导致最后递归返回时下溢，导致交易回滚
        uint256 available = balances[msg.sender];   // 捕获初始值

        require(_amount <= balances[msg.sender], "Insufficient funds");

        (bool sent,) = msg.sender.call{value: _amount}("");
        require(sent, "Failed to send Ether");

        // 原始（有问题）版本：
        // balances[msg.sender] -= _amount;  // ❌ 递归返回时下溢
        // 由于balance[msg.sender]是实时的，所以会一直减下去
        // 在Solidity 0.8.0之前是允许整数下溢，这也是为什么官方文档可以正常执行的原因
        // 但0.8.0之后，Solidity默认开启溢出检查，所以导致交易失败并回滚

        // 如果想要在新版本成功执行，第一种方法如下：
        balances[msg.sender] = available - _amount;    // ✅ 使用初始值快照

        // 第二种方法：使用unchecked免溢出检查运算
        // unchecked{balances[msg.sender] -= _amount;}

        logger.log(msg.sender, _amount, "Withdraw");
    }
}

contract Logger {
    event Log(address caller, uint256 amount, string action);

    function log(address _caller, uint256 _amount, string memory _action) 
        public 
    {
        emit Log(_caller, _amount, _action);        
    }
}
