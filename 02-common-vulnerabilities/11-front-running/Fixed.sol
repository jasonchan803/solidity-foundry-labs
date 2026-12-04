// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./Vulnerable.sol";

// 预防措施
// 1、使用 承诺-揭示方案
// 2、使用 潜艇发送方案

// 承诺-揭示方案
// 承诺方案是一个使用加密算法的设计，允许某人承诺一个值，通过加密算法，使这个值对其他人一直保持隐藏，留于日后再揭示
// 这个值在承诺方案中是绑定的，没有人可以改变这个承诺
// 这个方案有两个阶段：
// 在承诺阶段会选定并且明确一个值
// 在揭示阶段这个值会被揭示出来，并且检查是否与承诺的值一致

/*
    现在让我们来看下如何通过承诺-揭示方案来防止前置交易攻击的发生

1、Alice 使用10Ether 部署SecuredFindThisHash 合约
2、BOb 发现这个正确的字符("Ethereum")的哈希就是目标哈希
3、然后Bob 使用了keccak256(小写地址 + 正确答案字符 + 秘密字符)
   这个小写地址是他的钱包的小写地址，正确答案字符就是"Ethereum"，秘密字符就是像("mysecret")这样的密码
   因为这是Bob自己哈希的，哈希具有唯一和不可逆性，也只有Bob 知道里面的信息，且哈希后不可修改，所以这个哈希值可以用作承诺的提交和揭示
   keccak256("0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266Ethereummysecret") = '0xf95b1dd61edc3bd962cdea3987c6f55bcb714a02a2c3eb73bd960d6b4387fc36'

4、Bob 然后调用commitSolution("0xf95b1dd61edc3bd962cdea3987c6f55bcb714a02a2c3eb73bd960d6b4387fc36")
   他设置了15 gwei 的gas费去提交计算出来的这个哈希答案
5、Eva 在交易内存池监视是否有答案被提交
6、Eva 看到Bob的答案后他也调用commitSolution("0xf95b1dd61edc3bd962cdea3987c6f55bcb714a02a2c3eb73bd960d6b4387fc36")
   并且使用高于Bob 的gas费(100 gwei)
7、Eva 的交易比Bob的交易更早一步被确认，但Eve 仍然没有获取到奖励
   他需要调用 revealSolution() 并且传入额外的参数(秘密字符和正确答案字符)，假设他通过监视内存池前置交易，比Bob早一步操作
8、然后Bob 设置了15 gwei调用 revealSolution("mysecret", "Ethereum") 来揭示答案  
9、假设Eva 继续通过内存池发现Bob 的揭示答案，他同样也调用 revealSolution("mysecret", "Ethereum") 来揭示答案，并且使用高于Bob 的gas费(100 gwei)
10、假设这次Eva 的交易还是比Bob的交易早一步被确认，但Eva 会被回滚 "哈希不匹配" 的错误，因为 revealSolution() 这个函数会使用
    keccak256(msg.sender + solution + secret) == commitedHash 来检查是否匹配，但由于msg.sender地址不匹配，所以Eva 的交易会失败且不能获取奖励
11、但是Bob 的 revealSolution("mysecret", "Ethereum")会通过哈希检查，并且获得10 Ether的奖励
*/

contract SecureFindThisHash {
    // 使用结构体来存储承诺的细节
    struct Commit {
        bytes32 solutionHash;
        uint256 commitTime;
        bool revealed;
    }

    // 这个哈希需要被解答
    bytes32 public hash = 0x564ccaf7594d66b1eaaea24fe01f0585bf52ee70852af4eac0cc4b04711cd0e2;

    // 获胜的地址
    address public winner;

    // 奖励的金额
    uint256 public reward;

    // 游戏的阶段
    bool public ended;

    // 使用映射存储地址和承诺的细节
    mapping(address => Commit) commits;

    // 使用修饰符检查游戏是否在进行当中
    modifier gameActive() {
        require(!ended, "Already ended");
        _;
    }

    constructor() payable {
        reward = msg.value;
    }

    /*
        承诺函数用作存储哈希值，而这个哈希值是使用keccak256(abi.encode(address in lowercase + solution + secret))计算出来的
        用户在游戏进行过程中只能承诺一次
    */
    function commitSolution(bytes32 _solutionHash) public gameActive {
        Commit storage commit =commits[msg.sender];
        require(commit.commitTime == 0, "Already commited");
        commit.solutionHash = _solutionHash;
        commit.commitTime = block.timestamp;
        commit.revealed = false;
    }

    /*
        获取承诺细节的函数，这会返回一个元组包括(solutionHash, commitTime, reavalStatus);
        用户可以获取自己的信息，如果游戏还在进行中并且他们已经提交了承诺的哈希值
    */
    function getMySolution()
        public 
        view
        gameActive
        returns (bytes32, uint256, bool)
    {
        Commit storage commit = commits[msg.sender];
        require(commit.commitTime != 0, "Not yet commited");
        return (commit.solutionHash, commit.commitTime, commit.revealed);
    }

    /*
        揭示承诺和获取奖励的函数
        用户可以揭示承诺，如果游戏还在进行中，然后他们在这个区块之前已经提交了承诺并且还没有揭示的话
        这会生成一个由keccak256(abi.encode(address in lowercase + solution + secret))的哈希并且和你之前已经提交的承诺哈希做检查对比
        假设这个承诺已经在链上确认了，前置交易者并不会通过检查，因为msg.sender是不一样的
        然后真正的答案会使用keccak256(solution)检查，如果承诺的哈希匹配并且答案正确，那么胜利者就会被宣布出来
        这个游戏会结束并且奖励会被发送给胜利者。
    */

    function revealSolution(string memory _solution, string memory _secret)
        public 
        gameActive
    {
        Commit storage commit = commits[msg.sender];
        require(commit.commitTime != 0, "Not committed yet");
        require(
            commit.commitTime < block.timestamp,
            "Cannot reveal in the same time"
        );
        require(!commit.revealed, "Already commited and revealed");

        bytes32 solutionHash = 
            keccak256(abi.encode(msg.sender, _solution, _secret));
        require(commit.solutionHash == solutionHash, "Hash does not match");

        require(
            keccak256(abi.encodePacked(_solution)) == hash, "Incorrect answer"
        );

        winner = msg.sender;
        ended = true;

        (bool sent, ) = payable(msg.sender).call{value: reward}("");
        if(!sent) {
            winner = address(0);
            ended = false;
            revert("Failed to send ether");
        }
    }
}
/*这个游戏并不适合潜艇发射方案

适合潜艇发送的场景：
密封式竞拍​ - 出价保密，最后统一揭示
公平启动销售​ - 防止机器人抢购
隐私投票​ - 投票选择保密
随机数提交​ - 提交随机数种子

不适合潜艇发送的场景：
猜谜游戏​ - 答案在揭示时暴露
简单的状态验证​ - 不需要复杂承诺
实时交易​ - 需要立即执行
低价值交互​ - 不值得复杂设计
*/
