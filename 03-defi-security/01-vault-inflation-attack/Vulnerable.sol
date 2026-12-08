// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

// 漏洞
// 金库份额会被ERC20的代币的捐赠导致通货膨胀
// 攻击者可以利用这种行为去盗取其他用户的存款

/*
例子：
用户0抢先在用户1之前存款
    1、用户0存入1个最小单位（1），用户0获得1份额，当前金库总额为1，份额为1
    2、用户0捐赠100个（ERC20代币） * 1e18（增加精度），这会使得金库通货膨胀到每一个份额，因为捐赠不会增加份额，但会增加总额，所以当前金库总额为101，份额仍然为1
    3、用户1存入100个（ERC20代币） * 1e18（增加精度），由于当前金库总额为100 * 1e18 + 1，份额为1，所以用户1获得的份额为：
    shares = (100 * 1e18 * 1) / (100 * 1e18 + 1) = 0
    由于 Solidity 的整数除法会向下取整，所以用户1最终获得0份额，当前金库总额增加到200 * 1e18 + 1，但份额仍然为1。
    4、用户0取出1份额，可以取回金库中的全部资产，也就是200 * 1e18 + 1个最小单位。用户1没有获得任何份额，因此损失了自己的存款。
*/


//IERC20.sol​ (标准 ERC20 接口):
interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address recipient, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address sender, address recipient, uint256 amount) external returns (bool);
    
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
}

//Token.sol​ (简单的 ERC20 代币):
contract Token is IERC20 {
    string public constant name = "Test Token";
    string public constant symbol = "TEST";
    uint8 public constant decimals = 18;
    
    uint256 private _totalSupply;
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    
    constructor() {
        _totalSupply = 0;
    }
    
    function totalSupply() external view override returns (uint256) {
        return _totalSupply;
    }
    
    function balanceOf(address account) external view override returns (uint256) {
        return _balances[account];
    }
    
    function transfer(address recipient, uint256 amount) external override returns (bool) {
        require(_balances[msg.sender] >= amount, "Insufficient balance");
        _balances[msg.sender] -= amount;
        _balances[recipient] += amount;
        emit Transfer(msg.sender, recipient, amount);
        return true;
    }
    
    function allowance(address owner, address spender) external view override returns (uint256) {
        return _allowances[owner][spender];
    }
    
    function approve(address spender, uint256 amount) external override returns (bool) {
        _allowances[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }
    
    function transferFrom(address sender, address recipient, uint256 amount) external override returns (bool) {
        require(_balances[sender] >= amount, "Insufficient balance");
        require(_allowances[sender][msg.sender] >= amount, "Insufficient allowance");
        
        _balances[sender] -= amount;
        _balances[recipient] += amount;
        _allowances[sender][msg.sender] -= amount;
        
        emit Transfer(sender, recipient, amount);
        return true;
    }
    
    // 用于测试的铸币函数
    function mint(address to, uint256 amount) external {
        _balances[to] += amount;
        _totalSupply += amount;
        emit Transfer(address(0), to, amount);
    }
}

//Vault.sol​ (存在漏洞的 Vault 合约):
contract Vault {
    IERC20 public token;
    uint256 public totalSupply;
    mapping(address => uint256) public balanceOf;

    constructor(address _token) {
        token = IERC20(_token);
    }
    
    // 返回合约的总资产
    function totalAssets() public view returns (uint256) {
            return token.balanceOf(address(this));
    }
    
    // 存款函数 - 存在漏洞的版本
    function deposit(uint256 amount) external returns (uint256 shares) {
        // 错误的份额计算：shares = amount * totalSupply / balance
        // 当 balance 为 0 时，会除以 0 的错误，这里我们简化处理
        if (totalSupply == 0) {
            shares = amount;
        } else {
            // 问题在这里：使用当前代币余额计算份额
            uint256 balance = token.balanceOf(address(this));
            shares = (amount * totalSupply) / balance;
        }
        
        // 转账代币
        require(token.transferFrom(msg.sender, address(this), amount), "transfer failed");
        
        // 铸造份额
        balanceOf[msg.sender] += shares;
        totalSupply += shares;
    }
    
    // 提款函数
    function withdraw(uint256 shares) external returns (uint256 amount) {
        // 计算可提取的代币数量
        uint256 balance = token.balanceOf(address(this));
        amount = (shares * balance) / totalSupply;
        
        // 检查金额是否大于 0
        require(amount > 0, "amount = 0");
        
        // 销毁份额
        balanceOf[msg.sender] -= shares;
        totalSupply -= shares;
        
        // 转账代币
        require(token.transfer(msg.sender, amount), "transfer failed");
    }
    
    // 查看可赎回金额
    function previewRedeem(uint256 shares) external view returns (uint256) {
        uint256 balance = token.balanceOf(address(this));
        return (shares * balance) / totalSupply;
    }
}

/*
预防措施：
    1、设置最小份额 -> 预防抢先交易
    2、内部余额记账 -> 预防通过捐赠使得份额通货膨胀
    3、死份额保护 -> 合约是第一个存款者
    4、小数偏移保护（OpenZeppelin ERC4626）

总结：
    其实我看了这4个方法，只有内部余额记账是可以避免捐赠使得价格抬高的，而设置最小份额和死份额需要结合一起用才最好，
单独使用效果并不好，如果只设置最小份额，那么一开始还是可以通过很少的金额获取少的份额在通过捐赠抬高份额，
如果结合上死份额，那么相当于一开始就稀释了你投入的份额，你再通过捐赠抬高价格就要付出更高的成本才行，
不然你的捐赠毫无意义，不过也还是可以抬高的，但是因为设置了最小份额，相当于你也必须提高你存款的金额才可以获得相对多一点的份额，
不然你连存都存不进去，这两个方法是通过稀释份额来减弱攻击效果，但是如果存入的金额都大额的话，攻击还是有效果的，
最后一个则是通过扩大精度和舍入问题处理所有的边界，这可以保护合约避免溢出或出现异常，但是不能保护合约不受攻击，
所以我认为这里保护攻击最好的还是方法2，其他方法都属于锦上添花，没有方法2，攻击者还是可以通过捐赠提高份额

*/
