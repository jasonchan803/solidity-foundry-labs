// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

// 这是另外一个例子
// 在了解这个漏洞利用程序之前，你需要明白Solidity是如何存储状态变量的

/*
这是一个比之前那个漏洞利用程序的更高级的版本

1、Alice 部署了 Lib2合约 和 通过Lib2地址部署了 HackMe2合约
2、Eve 通过了HackM2地址部署了 Attack合约
3、Eve 调用 Attack.attack()
4、HackMe的owner地址 现在变成 Attack的地址

发生了什么？
注意到 HackMe2合约 的状态变量和 Lib合约 布局并不一样
这代表调用 Lib2.doSomething() 会改变 HackeMe2合约 中的第一个状态变量，也就是改变 lib2的地址

在 attcak()中，第一次调用 doSomething() 改变 HackMe2 中的lib2地址，将该地址设为 Attack2地址
第二次调用 doSomething(),实际在调用Attack2.doSomething()，然后把 HackMe2的owner 更新，因为delegatecall保持上下文环境，
所以 HackMe2的msg.sender仍然是 Attack2的地址，所以 HackMe2的owner 会改为Attack2的地址
*/

contract Lib2 {
    uint256 public someNumber;

    function doSomething(uint256 _num) public {
        someNumber = _num;
    }
}

contract HackMe2 {
    address public lib;
    address public owner;
    uint256 public someNumber;

    constructor(address _lib) {
        lib = _lib;
        owner = msg.sender;
    }

    function doSomething(uint256 _num) public {
        (bool success,) = lib.delegatecall(abi.encodeWithSignature("doSomething(uint256)", _num));
        require(success, "Delegatecall failed");
    }
}
