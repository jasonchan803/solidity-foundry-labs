// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./ECDSA.sol";

/* 链下消息签名和部署一个需要签名才可以执行其函数的合约，是一个非常有点方法
这个方法可以有用于：
1、减少链上链上的交易数量
2、用户不需要支付gas的交易，也称为元交易

漏洞
相同的签名可以被使用多次去执行一个函数，这会有损于签名者的本意，如果他只是希望批准这个交易一次
*/
contract MultiSigWallet {
    using ECDSA for bytes32;

    address[2] public owners;

    // 部署合约的时候要传入一个包含2个地址的数组
    constructor(address[2] memory _owners) payable {
        owners = _owners;
    }

    function deposit() external payable {}

    function transfer(address _to, uint256 _amount, bytes[2] memory _sigs)
        external 
    {   
        bytes32 txHash = getTxHash(_to, _amount);
        require(_checkSigs(_sigs, txHash), "invalid sig");

        (bool sent, ) = _to.call{value: _amount}("");
        require(sent, "Failed to send");
    }

    // 将两个参数拼接到一起哈希作为需要被签名的消息（第一次哈希）
    function getTxHash(address _to, uint256 _amount)
        public 
        pure
        returns (bytes32)
    {
        return keccak256(abi.encodePacked(_to, _amount));
    }

    function _checkSigs(bytes[2] memory _sigs, bytes32 _txHash)
        private 
        view 
        returns (bool)
    {
        bytes32 ethSignedHash = _txHash.toEthSignedMessageHash();

        for (uint256 i = 0; i < _sigs.length; i++) {
            // 通过原有参数通过ETH格式的哈希（第二次哈希）后，与签名一同传入recover函数中恢复原来的公钥地址
            address signer = ethSignedHash.recover(_sigs[i]);
            bool valid = signer == owners[i];

            // 只要有一个恢复后的地址不一致，交易就会回滚
            if (!valid) {
                return false;
            }
        }
        return true;
    }
}
