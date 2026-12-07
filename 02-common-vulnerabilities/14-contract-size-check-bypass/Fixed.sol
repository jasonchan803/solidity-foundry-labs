/*预防措施
方法1：结合tx.origin检查
// 更可靠的合约检测
function isContract(address addr) internal view returns (bool) {
    // 方法1: 检查代码长度 (Solidity >= 0.8.0)
    if (addr.code.length > 0) {
        return true;
    }
    
    // 方法2: 结合tx.origin检查
    // 如果tx.origin != msg.sender，说明中间经过了合约
    return tx.origin != addr;
}
方法2：使用状态变量标记
contract SafeContract {
    mapping(address => bool) private _hasInitialized;
    
    function protectedFunction() external {
        // 检查是否已经初始化
        require(!_hasInitialized[msg.sender], "Already initialized");
        _hasInitialized[msg.sender] = true;
        
        // 你的逻辑
    }
}
 方法3：使用OpenZeppelin的Address库
*/
