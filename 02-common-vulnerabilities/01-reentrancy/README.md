# Reentrancy

## Overview

重入攻击（Reentrancy）发生在合约向外部地址执行调用后，外部合约在原函数尚未完成时再次进入目标合约。若关键状态尚未更新，攻击者可能重复执行同一段逻辑，造成重复提款或状态被异常修改。

本案例使用 EtherStore 演示：用户存入 ETH 后可以提取余额，但 `withdraw()` 在向用户发送 ETH 之后才把用户余额清零，因此存在重入窗口。

## Files

- `Vulnerable.sol)：存在重入问题的 EtherStore。
- `Attack.sol)：通过 payable fallback 在收到 ETH 时再次调用 `withdraw()`。
- `Fixed.sol)：展示 Checks-Effects-Interactions（CEI）与 Reentrancy Guard 的修复方式。

## Vulnerability

漏洞代码的关键顺序：

1. 读取调用者余额。
2. 使用 `call` 向调用者转账，触发对方合约代码。
3. 转账成功后才将调用者余额设为 0。

由于第 2 步会执行外部代码，攻击合约的 fallback 可以在第 3 步发生前再次调用 `withdraw()`。此时账面余额仍未清零，因此可以重复提取。

## Attack flow

1. Alice 和 Bob 分别向 EtherStore 存入 1 ETH。
2. 部署 Attack，并将 EtherStore 地址传入构造函数。
3. 由攻击者调用 `Attack.attack()`，发送至少 1 ETH。
4. Attack 将 1 ETH 存入 EtherStore 并调用 `withdraw()`。
5. EtherStore 向 Attack 转账，触发 Attack 的 fallback；fallback 在 EtherStore 仍有至少 1 ETH 时再次调用 `withdraw()`。
6. 重入持续发生，直到满足停止条件或目标合约余额不足以继续支付。

在示例初始资金和调用条件下，攻击合约可以取回自身存入的 1 ETH，并额外提取其他用户存入的 ETH。实际可提取金额受目标合约余额、调用条件和交易执行结果限制。

## Mitigation

`Fixed.sol` 展示两层防护：

- **CEI**：先完成状态更新（将用户余额清零），再进行外部 ETH 转账。
- **Reentrancy Guard**：通过锁阻止受保护函数在执行期间再次进入。

CEI 是本例的核心修复；重入锁可作为额外防线。实际项目应根据调用关系、状态变化和外部交互设计防护，不能仅依赖某一个修饰符。

## Key takeaways

- 外部调用（包括 ETH 转账）可能执行接收方代码。
- 不要在外部调用之后才更新关键状态。
- 检查所有可能触发回调的外部交互，而不只检查显式的函数调用。
- 修复后应测试：正常提款成功、余额只扣减一次、重入尝试失败。

## Compiler

示例合约使用 Solidity `^0.8.26`。
