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

        // 为了在 Solidity 0.8+ 中演示重入过程，使用初始余额快照，避免递归返回时发生下溢回滚。
        // 第一种方法：
        // 注意：这不是重入防护措施。
        balances[msg.sender] = available - _amount;

        // 第二种方法：
        // 这确实可以关闭 Solidity 0.8+ 的溢出检查，这是为了教学复现，不是推荐的实现方式。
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

// 假设下面这段代码单独存放在别的的文件中，其他人都无法查看

contract Honeypot {
    event Log(address caller, uint256 amount, string action);

    function log(address _caller, uint256 _amount, string memory _action)
        public 
    {   
        emit Log(_caller, _amount, _action);

        if (equal(_action, "Withdraw")) {
            revert("It's a trap");
        }
    }

// 用于比较字符串的函数，使用keccak256实现转换
/*3种字节转换的对比：
    编码方式        bytes("Hello")                      abi.encode("Hello")                      keccak256(abi.encodePacked("Hello"))
    总字节          64字节                              96字节                                     5字节
    实际结构        长度(32) + 数据(5) + 填充(27)       偏移(32) + 长度(32) + 数据+填充(32)        数据(5)
    gas消耗         贵                                  最贵                                      最便宜

    keccak256 会对传入的完整字节数据进行哈希，包括其中的长度、偏移和填充数据。

    bytes("Hello")、abi.encode("Hello") 和 abi.encodePacked("Hello")
    生成的字节序列不同，因此哈希结果也不同。
    
    注意：abi.encodePacked() 在同时编码多个动态类型参数时，
    可能产生不同参数组合对应相同编码结果的歧义。

最后总结一下什么时候用什么？
    abi.encodePacked()：✅ 字符串比较、哈希计算、Gas敏感操作
        if (keccak256(abi.encodePacked(role)) == keccak256(abi.encodePacked("admin"))) {
            // 最省Gas的选择  
        }

    bytes()：✅ 需要操作字符串内容、社区标准、可读性优先
        bytes memory nameBytes = bytes(name);
        for (uint i = 0; i < nameBytes.length; i++) {
            // 遍历字符串字符
        }

    abi.encode()：✅ 跨合约调用、需要完整ABI编码、外部交互
        (bool success, bytes memory data) = otherContract.call(
            abi.encodeWithSignature("someFunc(string)", myString)
        );
*/
    function equal(string memory _a, string memory _b)
        public 
        pure 
        returns(bool)
    {
        return keccak256(abi.encodePacked(_a)) == keccak256(abi.encodePacked(_b));
    }
}

/* 上面这个蜜罐合约会阻止所有提现的行为，因为当执行到最后一步 logger.log时，实际会执行 Honeypot.log
    if (equal(_action, "Withdraw")) {
                revert("It's a trap");
            }
    这会导致之前所有的交易回滚，不管之前重入提现了多少次，最后黑客会退回所有的Ether，损失了gas费
但正常用户提现也会失败，所以这只是一个教学例子，正常情况应该会去判断这个用户是否为恶意用户，从而有
选择性的阻止提现，而不是像这个合约一样阻止所有提现
*/
