// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

// 使用Create部署合约的计算方法如下：
// contract address = last 20 bytes of sha3(sender, nonce)
// 完全去取决于发送者的地址和发送者交易的nonce决定，自动生成
// 所以，如果我们可以重置nonce，使用相同的发送者地址部署我们可以部署不同的合约
// 下面演示 DAO 是如何被攻击的

/*
Alice 调用
0、部署 DAO合约

攻击者调用
1、部署 DeployerDeployer合约(Create2工厂合约)
2、调用 DeployerDeployer.deploy()，使用Create2部署了 Deployer合约
3、调用 Deployer.deployProposal()，使用Create部署了 Proposal合约

Alice 调用
4、通过 DAO批准攻击者的Proposal合约(因为该提案看起来是没问题的)

攻击者调用
5、删除 Proposal合约 和 Deployer合约
6、重新使用Create2部署 Deployer合约（因为所有参数相同，所以地址和原来的 Deployer合约一致）
7、调用 Deployer.deployAttack()，使用Create部署了 Attack合约（因为nonce被重置了，所以地址和原来的Proposal合约一致）
8、调用 DAO.execute()
9、Attack合约被执行，DAO使用delegatecall调用Attack合约的executeProposal()
10、DAO.owner()被修改为调用DAO.execute()的调用者，也就是攻击者的地址

DAO -- approved --> Proposal
DeployerDeployer -- create2 --> Deployer -- create --> Proposal
DeplouerDeployer -- create2 --> Deployer -- create --> Attack
*/

contract DAO {
    struct Proposals {
        address target;
        bool approved;
        bool executed;
    }

    address public owner = msg.sender;
    Proposals[] public proposals;

    function approve(address target) external {
        require(msg.sender == owner, "Not authorized");

        proposals.push(
            Proposals(
                {
                target: target,
                approved: true,
                executed: false
                }
            )
        );
    }

    function execute(uint256 proposalID) external payable {
        Proposals storage proposal = proposals[proposalID];
        require(proposal.approved, "Not approved");
        require(!proposal.executed, "Already executed");

        proposal.executed = true;

        // DAO 使用 delegatecall 执行目标代码，因此目标代码可以修改 DAO 自己的存储。
        (bool ok, ) = proposal.target.delegatecall(abi.encodeWithSignature("executeProposal()"));
        require(ok, "delegatecall failed");
    }
}

contract Proposal {
    event Log(string message);

    function executeProposal() external {
        emit Log("Executed code approved by DAO");
    }

    // 自毁并将所有的ether发送至黑洞地址
    function emergencyStop() external {
        selfdestruct(payable(address(0)));
    }
}
