// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

// 根据 63/64 Gas规则，外部调用的函数最多只能从被调用的合约获取到63/64的剩余gas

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

    // Send 9000000000000000000 gas to drain ETH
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
g1 <= 63/64 g* <= g0
g1/63 <= 1/64 g* <= g0/63
g0 - g1 - g1/63 >= g0 - g1 - 1/64 g* >= g0 - g1 - 1/63 g0 = 62/63 g0 - g1
                                     >= 0

Refund g0 - g1 - g1/63
*/

/* 结论
实际上官方给的这个返还公式 g0 - g1 - g1/63 仍然存在多退的可能，实际应退Gas为 g0 - g1 - 1/64 g*
因为 g1/63 <= 1/64 g*，所以 g0 - g1 - g1/63 >= g0 - g1 - 1/64 g* ，所以如果直接按 g0 - g1 - g1/63
公式去退，仍然多退1/64 g* - g1/63，从最保守的角度，完全不会多退的公式应该是 g0 - g1 - 1/64 g0
因为1/64 g* <= 1/64 g0，所以g0 - g1 - 1/64 g* >= g0 - g1 - 1/64 g0，这才是不会完全多退的公式
其次影响攻击者收益的有两个因素，一个就是g1，g1越小，甚至等于0，攻击者获得返还的gas最多，但还有另一个因素
影响这个收益，就是gas价格，你攻击时的gas价格和返还是的gas价格，如果是相差不大，那么g1越小，利润越大，如果
攻击时的gas价格 > 返还是的gas价格，当大于一定的程度，攻击者不但不会赚，还会亏，
攻击时的gas价格 < 返还是的gas价格，这种情况攻击者就是爆赚，怎么都不会亏，而且这个差价越大，攻击者赚越多
*/
