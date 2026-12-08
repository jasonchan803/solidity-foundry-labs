// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

// EIP-150 规定：在满足调用条件时，外部 CALL 最多只能转发当前可用 Gas 的 63/64。
// 剩余的至少 1/64 Gas 会留在发起调用的合约中。
// 因此，被调用合约实际收到的 Gas 可能少于发起调用时可用的 Gas。

// 漏洞
// 合约在计算Gas返还的时候必须把没有花的1/64的gas算上
// 这是一个简单的Gas返还的合约例子

contract B {
    event Log(uint256 gas);

    mapping(address => bool) public authorized;

    constructor() {
        authorized[msg.sender] = true;
    }

    receive() external payable {}

    function setAuth(address addr, bool auth) external {
        require(authorized[msg.sender], "not authorized");
        authorized[addr] = auth;
    }

    // gasStart 应由可信的调用方在调用 B 之前记录。
    // 注意：gasStart 是外部传入的参数，不能直接信任任意调用方提供的值。
    // gasUsed 在这里被当作 wei 发送给 receiver，
    // 这是一个演示 Gas 计算错误导致 ETH 返还过多的简化例子，
    // 并不是真正按照 Gas 消耗量和 Gas Price 计算交易手续费。
    function g(address receiver, uint256 gasStart) external {
        require(authorized[msg.sender], "not authorized");

        uint256 gasNow = gasleft();
        uint256 gasUsed = gasStart - gasNow;
        // Fix
        //uint256 gasUsed = gasStart - (gasNow / 63) - gasNow;
        (bool ok,) = receiver.call{value: gasUsed}("");
        require(ok, "send failed");

        emit Log(gasUsed);
    }
}

/*
# 63 / 64 gas rule
External calls receive max 63 / 64 of gas left in current contract
1 / 64 gas is kept in the current contract

g0 = call to gasleft() somewhere in A
g1 = call to gasleft() somewhere in B
g* = Actual gas left immediately before call to B

  g*    63/64 g*
A |---->| B
|         |
g0        g1

# Gas used
dg = gas used between g0 and g1
   = g0 - g* + 63/64 g* - g1
   = g0 - g1 - 1/64 g* >= 0

# Problem
- Refund of g0 - g1 over pays by 1/64 g*
- g* can be large by sending large amount of gas

# Fix
g1 <= 63/64 g*

g1/63 <= 1/64 g*

Therefore:
g0 - g1 - g1/63 >= g0 - g1 - 1/64 g*

Refund g0 - g1 - g1/63
*/

/*
结论：

1. 实际 Gas 消耗量

根据上面的推导：

实际 Gas 消耗量 = g0 - g1 - 1/64 * g*

其中：
- g0：在合约 A 中记录的初始 Gas。
- g1：在合约 B 中记录的剩余 Gas。
- g*：CALL 转发 Gas 时，用于计算 63/64 限制的可用 Gas。

2. 教程中的修正公式

教程使用的返还公式是：

refund = g0 - g1 - g1 / 63

因为：

g1 / 63 <= g* / 64

所以：

g0 - g1 - g1 / 63 >= g0 - g1 - g* / 64

这意味着该公式计算出的返还量可能大于实际 Gas 消耗量，
因此仍然存在多退的可能。

3. 更保守的返还公式

由于 g* <= g0，因此：

g* / 64 <= g0 / 64

所以：

g0 - g1 - g* / 64 >= g0 - g1 - g0 / 64

因此，可以使用下面的公式作为一个更保守的下界：

refund = g0 - g1 - g0 / 64

这个公式不会因为 EIP-150 保留的 1/64 Gas 而多退，
但它可能少退。它是基于上述简化模型的保守计算，
并不代表完整、通用的 Gas 退款实现。

4. 攻击收益的影响因素

攻击者的收益还受到 Gas Price 的影响：

- 如果攻击交易的 Gas Price 高于返还时对应的 Gas Price，
  攻击者可能因为手续费成本较高而亏损。
- 如果攻击交易的 Gas Price 低于返还时对应的 Gas Price，
  攻击者可能获得更高的收益。
- g1 越小，按照上述返还公式计算的返还量通常越大。

注意：本合约把 gasUsed 直接作为 wei 发送，
这里只是演示返还计算错误的经济效果，
并没有实现真实的 Gas 费用结算。
*/
