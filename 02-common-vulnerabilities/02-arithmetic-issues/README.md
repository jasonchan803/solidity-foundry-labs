# Arithmetic Overflow and Underflow

## Overview

整数溢出（Overflow）和下溢（Underflow）是整数运算结果超出类型可表示范围时发生的回绕行为。

本案例使用时间锁合约（TimeLock）演示旧版本 Solidity 中的整数溢出问题：用户可以增加自己的锁定时间，但在 Solidity 0.7.6 中，加法溢出不会自动 revert，攻击者可以让锁定时间回绕到较小的数值，从而绕过等待期。

## Files

- `Vulnerable.sol)：使用 Solidity `^0.7.6` 的 TimeLock，存在整数溢出问题。
- `Attack.sol)：计算需要增加的秒数，使 `lockTime` 溢出回绕。
- `Fixed.sol)：使用 Solidity `^0.8.26`，依赖默认算术溢出检查阻止回绕。

## Vulnerability

`increaseLockTime()` 对用户提供的秒数直接执行加法：

```solidity
lockTime[msg.sender] += _secondsToIncrease;
```

在 Solidity 0.7.6 中，`uint256` 运算按模 (2^{256}) 回绕。攻击合约利用这一点，把锁定时间增加到溢出后的小值（本例中为 0），使后续的时间检查不再要求等待一周。

## Attack flow

1. 部署 Solidity 0.7.6 编译的 TimeLock。
2. 部署 Attack，并传入 TimeLock 地址。
3. 调用 `Attack.attack()` 并发送 ETH。
4. Attack 先调用 `deposit()`，为自身建立余额和一周锁定时间。
5. Attack 计算使 `lockTime` 回绕的增量，并调用 `increaseLockTime()`。
6. 再调用 `withdraw()`；锁定时间已回绕为较小值，满足时间检查后即可提款。

攻击计算依赖 Solidity 0.7.6 的 unchecked 默认算术行为，不应将该攻击代码直接视为 Solidity 0.8.x 下可用的攻击实现。

## Mitigation

`Fixed.sol` 使用 Solidity `^0.8.26`。从 Solidity 0.8.0 起，普通整数算术默认进行溢出和下溢检查；发生溢出时交易会 revert，因此本例中的回绕攻击无法按原方式完成。

仍需注意：

- `unchecked` 块会显式关闭其中的溢出和下溢检查。
- 使用 0.8.x 并不代表所有算术和业务逻辑都自动安全；仍需检查精度损失、除法取整、边界条件和单位换算。
- 时间锁还应审查时间比较边界、更新权限和业务规则。

## Key takeaways

- 确认合约使用的 Solidity 编译器版本及算术语义。
- 审查用户可控输入参与的加法、减法、乘法和类型转换。
- 对有意使用 `unchecked` 的代码，证明其输入范围和边界条件安全。
- 版本升级可以消除旧式整数回绕，但不能代替完整的业务逻辑审计。

## Compiler

- `Vulnerable.sol` / `Attack.sol`：Solidity `^0.7.6`
- `Fixed.sol`：Solidity `^0.8.26`

不同 pragma 的示例应分别使用兼容的编译器版本编译。
