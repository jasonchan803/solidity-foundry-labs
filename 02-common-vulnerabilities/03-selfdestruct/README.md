# Forced ETH Transfer with SELFDESTRUCT

## Overview

本案例演示通过 `SELFDESTRUCT` 将 ETH 强制转入目标合约，破坏目标合约对自身 ETH 余额的假设。

EtherGame 希望玩家每次存入 1 ETH，当合约余额达到 7 ETH 时设置赢家。但合约使用 `address(this).balance` 判断游戏进度。攻击者可以不调用游戏的 `deposit()`，而是通过 `SELFDESTRUCT` 将 ETH 直接转入游戏合约，使实际余额达到目标值，却没有设置赢家。

## Files

- `Vulnerable.sol`：使用合约实际 ETH 余额判断游戏进度的 EtherGame。
- `Attack.sol`：调用 `SELFDESTRUCT`，将攻击合约持有的 ETH 强制转给目标合约。
- `Fixed.sol`：使用内部记账变量 `balance` 记录通过 `deposit()` 存入的金额。

## Vulnerability

漏洞的关键在于将 `address(this).balance` 当作唯一的业务记账依据。

目标合约无法保证所有 ETH 都只能通过自己的 payable 函数进入。ETH 可以通过协议允许的其他路径被转入，因此实际余额可能与合约内部业务记录不一致。

## Attack flow

1. 部署 EtherGame。
2. Alice 和 Bob 分别通过 `deposit()` 存入 1 ETH。
3. 部署 Attack，并向其提供用于强制转账的 ETH。
4. 调用 `Attack.attack()`，将 Attack 合约的 ETH 通过 `SELFDESTRUCT` 转移到 EtherGame。
5. EtherGame 的实际余额可能达到 7 ETH，但没有任何一次正常的存款调用把 `winner` 设置为玩家。
6. 后续玩家再尝试存款时，游戏可能因余额已超过目标金额而 revert，形成无法正常完成的状态。

## Mitigation

`Fixed.sol` 使用内部变量 `balance` 记录通过 `deposit()` 函数进入的金额，并用该变量判断游戏进度，而不是直接使用 `address(this).balance`。

这能避免强制转入的 ETH 改变游戏的业务记账结果。

需要注意：内部记账变量并不意味着合约可以忽略实际 ETH 余额。提款时仍要确保合约有足够 ETH，并处理账面余额与实际余额之间可能出现的差异。

## EIP-6780 and Cancun

从 Cancun 升级开始，EIP-6780 改变了 `SELFDESTRUCT` 的行为：

- 对于不是在当前交易中创建的合约，执行 `SELFDESTRUCT` 通常只转移 ETH，不再删除该合约的代码和存储。
- 如果合约在同一笔交易中创建并执行 `SELFDESTRUCT`，仍保留删除代码和存储的特殊行为。

本案例利用的是强制转移 ETH 的能力，不依赖删除目标合约代码。因此在 Cancun 之后，这类余额假设问题仍然值得防范。

## Key takeaways

- 不要假设合约的 ETH 余额只能通过预期的 payable 函数增加。
- 区分实际 ETH 余额和协议内部的业务记账余额。
- 对游戏、拍卖、金库等依赖余额阈值的逻辑，检查非预期 ETH 转入是否会破坏状态机。
- 理解 `SELFDESTRUCT` 的当前语义，不要沿用 Cancun 之前“必然删除合约”的旧描述。

## Compiler

示例合约使用 Solidity `^0.8.26`。执行结果还取决于测试网络或本地 EVM 是否启用 Cancun（或之后的）规则。
