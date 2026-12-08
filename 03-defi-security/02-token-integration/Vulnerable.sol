// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

// 漏洞
// 大部份的ERC20代币都有 permit函数（授权功能）去批准支出方执行交易，如果它提供了一个合有效的签名
// 但是 WETH并没有这个函数，令人惊讶的是，当permit函数在WETH被调用的时候，该函数调用会顺利执行并且不会返回任何错误
// 这是因为在WETH里面的fallback函数会被执行，当permit被调用的时候

/*例子：
    0、Alice 授权了ERC20Bank合约无限额度去使用WETH
    1、Alice 调用了deposit()，存入1 WETH到 ERC20Bank合约
    2、攻击者调用depositWithPermit()，传入空的签名并且将Alice所有的代币转入ERC20Bank，然后将这笔存款记入到攻击者的账户中
    3、攻击者将所有存入其账户的代币提出
*/

// IERC20接口
interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function allowance(address owner, address spender)
        external
        view
        returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transfer(address dst, uint256 amount) external returns (bool);
    function transferFrom(address src, address dst, uint256 amount)
        external
        returns (bool);

    event Transfer(address indexed src, address indexed dst, uint256 amount);
    event Approval(
        address indexed owner, address indexed spender, uint256 amount
    );
}

// IERC20Permit接口
interface IERC20Permit is IERC20 {
    function permit(
        address owner,
        address spender,
        uint256 value,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external;
}

// ERC20合约
abstract contract ERC20 {
    event Transfer(address indexed from, address indexed to, uint256 amount);
    event Approval(
        address indexed owner, address indexed spender, uint256 amount
    );

    string public name;
    string public symbol;
    uint8 public immutable decimals;

    uint256 public totalSupply;
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    constructor(string memory _name, string memory _symbol, uint8 _decimals) {
        name = _name;
        symbol = _symbol;
        decimals = _decimals;
    }

    function approve(address spender, uint256 amount)
        public
        virtual
        returns (bool)
    {
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transfer(address to, uint256 amount)
        public
        virtual
        returns (bool)
    {
        balanceOf[msg.sender] -= amount;
        unchecked {
            balanceOf[to] += amount;
        }
        emit Transfer(msg.sender, to, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount)
        public
        virtual
        returns (bool)
    {
        uint256 allowed = allowance[from][msg.sender];
        if (allowed != type(uint256).max) {
            allowance[from][msg.sender] = allowed - amount;
        }
        balanceOf[from] -= amount;
        unchecked {
            balanceOf[to] += amount;
        }
        emit Transfer(from, to, amount);
        return true;
    }

    function _mint(address to, uint256 amount) internal virtual {
        totalSupply += amount;
        unchecked {
            balanceOf[to] += amount;
        }
        emit Transfer(address(0), to, amount);
    }

    function _burn(address from, uint256 amount) internal virtual {
        balanceOf[from] -= amount;
        unchecked {
            totalSupply -= amount;
        }
        emit Transfer(from, address(0), amount);
    }
}

//  WETH合约
contract WETH is ERC20 {
        event Deposit(address indexed account, uint256 amount);
        event Withdraw(address indexed account,uint256 amount);

        constructor() ERC20("Wrapped Ether", "WETH", 18) {}

        fallback() external payable {
            deposit();
        }

        function deposit() public payable {
            _mint(msg.sender, msg.value);
            emit Deposit(msg.sender, msg.value);
        }

        function withdraw(uint256 amount) external {
            _burn(msg.sender, amount);
            payable(msg.sender).transfer(amount);
            emit Withdraw(msg.sender, amount);
    }
}

// ERC20Bank合约
contract ERC20Bank {
    IERC20Permit public immutable token;
    mapping (address => uint256) public balanceOf;

    constructor(address _token) {
        token = IERC20Permit(_token);
    }

    function deposit(uint256 _amount) external {
        (bool success, ) = token.transferFrom(msg.sender, address(this), _amount);
        require(success, "Failed to transferFrom");
        balanceOf[msg.sender] += _amount;
    }

    function depositWithPermit(
        address owner,
        address recipient,
        uint256 amount,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external {
        // WETH 的 fallback 不会验证签名，也不会修改 allowance。这里的调用只是没有 revert，后面的 transferFrom() 仍然依赖原有授权。
        token.permit(owner, address(this), amount, deadline, v, r, s);
        (bool success, ) = token.transferFrom(owner, address(this), amount);
        require(success, "Failed to transferFrom");
        balanceOf[recipient] += amount;
    }

    function withdraw(uint256 _amount) external {
        balanceOf[msg.sender] -= _amount;
        (bool success, ) = token.transfer(msg.sender, _amount);
        require(success, "Failed to transfer");
    }
}
