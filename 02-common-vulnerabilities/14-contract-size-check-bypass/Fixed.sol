// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

// 预防措施
/*
检查代码长度 (Solidity >= 0.8.0)
function isContract(address addr) internal view returns (bool) {
    if (addr.code.length > 0) {
        return true;
    }

使用状态变量标记
contract SafeContract {
    mapping(address => bool) private _hasInitialized;
    
    function protectedFunction() external {
        // 检查是否已经初始化
        require(!_hasInitialized[msg.sender], "Already initialized");
        _hasInitialized[msg.sender] = true;
        // 你的逻辑
    }
}
*/    
// 但不应该依赖 extcodesize 或 addr.code.length 判断调用者是否为合约
// 因为合约在构造阶段的代码长度为 0，仍然可以绕过检查
// 更好的方法是使用权限控制，明确哪些地址有权执行敏感操作

contract TargetFixed {
    address public owner;
    bool public pwned;

    constructor() {
        owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "Not authorized");
        _;
    }

    function protected() external onlyOwner {
        pwned = true;
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "Invalid address");
        owner = newOwner;
    }
}
