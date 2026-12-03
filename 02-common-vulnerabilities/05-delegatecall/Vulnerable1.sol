// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

// delegatecall的使用非常让人难以捉摸，错误的使用或者错误的理解可能会导致毁灭性的结果
// 当你使用delegatecall你必须记住以下2点
// 1、delegatecall会保留上下文的信息（包括状态变量、调用者...）
// 2、调用delegatecall的合约必须和被调用的合约的存储布局一致（这里只存储槽位置，不是指变量名）

/*
Hack 是一个使用 delegatecall 执行的合约
在 Hack 的内部代码中并没有明显可以修改owner变量的函数
但是攻击者可以通过利用 delegatecall 函数劫持合约

1、Alice 部署了 Lib合约
2、Alice 通过Lib地址部署了 HackMe合约
3、Eve 通过HackMe的地址部署了 Attack合约
4、Eve 调用了 Attack.attack()
5、HackMe的owner地址现在变成了 Attack的地址

发生了什么？
Eve调用了 Attack.attack()
Attack的调用会触发HackMe合约的fallback函数，同时msg.data携带的信息是 pwn() 这个函数签名
HackMe会通过delegatecall调用符合msg.data中能匹配的函数
而msg.data中恰好有匹配Lib中的函数，就是pwn()函数
所以这就会告诉Solidity去调用Lib函数中的pwn()函数
pwn()这个函数会更新owner为msg.sender
delegatecall 保留的是当前调用上下文中的 msg.sender。
在这个攻击链中，HackMe 的 fallback 是由 Attack 合约调用的，所以执行 Lib.pwn() 时，msg.sender 是 Attack 合约地址。
*/

contract Lib {
    address public owner;

    function pwn() public {
        owner = msg.sender;
    }
}

contract HackMe {
    address public owner;
    Lib public lib;

    constructor(Lib _lib) {
        owner = msg.sender;
        lib = Lib(_lib);
    }

    fallback() external payable {
        (bool success,) = address(lib).delegatecall(msg.data);
        require(success, "Delegatecall failed");
    }
}
