// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

// 漏洞
// 在Solidity中，任何地址都可以被强制转换为特定的合约类型，即使这个地址根本不是这个合约类型也可以转换
// 利用这个漏洞可以隐藏恶意的代码，让我们来看看

/*
假设Alice 可以看到 Foo 和 Bar 的合约代码，但看不到Mal 的合约代码
这让Alice 看起来就是在执行 Foo.callBar() 里面的 Bar.log()
但Eve 在部署 Foo的时候使用了 Mal的地址，所以当Alice 调用 Foo.callBar()时，
实际在执行 Mal里面的代码
*/

/*
1、Eve 部署了 Mal
2、Eve 使用 Mal 的地址部署了 Foo
3、Alice 阅读完代码并判断这是安全的后调用 Foo.callBar() 
4、虽然 Alice 预计Bar.log() 被执行，但实际是 Mal.log() 被执行了
*/

contract Foo {
    Bar public bar;

    constructor(Bar _bar) {
        bar = _bar;
    }

    function callBar() public {
        bar.log();
    }
}

contract Bar {
    event Log(string message);

    function log() public {
        emit Log("Bar was called");
    }
}

// 这个代码隐藏在单独的文件中
contract Mal {
    event Log(string message);

/*  
    老的写法，现代写法使用receive和fallback
    function () external {
        emit Log("Mal was called");
    }

    事实上我们会执行相同的漏洞程序，即使这个函数不存在，也通过使用fallback函数去执行
*/

    function log() public {
        emit Log("Mal was called");
    }
}

/*
预防措施
    使用初始化一个新的合约代替构造函数
    让这个外部合约地址声明为public，你就可以通过外部合约的代码去评估这个合约是否恶意

Bar public bar;

constructor() {
    bar = new Bar();
}

*/

/*
总结：
    以上面这个方法是建立在已经部署在测试网和主网的合约，可以直接通过输入地址查到经验证过的源代码，通过这点去确认Bar合约的源代码是已知且可信的
    其次这个方法没有外部地址传入，避免中间人攻击，可以确保调用的是这个合约，而不是其他恶意的合约
    对外部合约地址建立可信来源或白名单。
    部署前验证合约代码和地址。
    不要仅凭变量声明为 Bar 类型，就认为调用目标一定是可信的 Bar。

但本质是用再精细的检查，再高级的方法，如果一开始就导入了一个恶意的合约，后面做的都是无用功，问题的核心是要确保导入的合约或者地址是安全的，那么才是最安全的
所以除非能看到并且经过验证是安全的，否则不要相信一切未经验证的外部来源
*/
