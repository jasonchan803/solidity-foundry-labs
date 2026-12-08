// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./Vulnerable.sol";
import "./ECDSA.sol";

// 预防措施
// 消息签名的时候在合约中附带nonce和address

contract MultiSigWallet2 {
    using ECDSA for bytes32;

    address[2] public owners;
    mapping(bytes32 => bool) public executed;

    constructor(address[2] memory _owners) payable {
        owners = _owners;
    }

    function deposit() external payable {}

    function transfer(
        address _to,
        uint256 _amount,
        uint256 _nonce,
        bytes[2] memory _sigs
    ) external {
        bytes32 txHash = getTxHash(_to, _amount, _nonce);
        // 由于 txHash 包含合约地址、接收地址、金额和 nonce，同一组签名对应的同一笔交易成功执行后，不能再次执行。
        // 因此，nonce 没有强制递增，不代表同一笔签名可以直接重复执行。 
        require(!executed[txHash], "tx executed");
        require(_checkSigs(_sigs, txHash), "invalid sig");

        executed[txHash] = true;

        (bool sent, ) = _to.call{value: _amount}("");
        require(sent, "Failed to send Ether");
    }

    function getTxHash(address _to, uint256 _amount, uint256 _nonce)
        public 
        view 
        returns (bytes32)
    {
        // 增加了地址和nonce作为参数进行拼接
        return keccak256(abi.encodePacked(address(this), _to, _amount, _nonce));
    } 

    function _checkSigs(bytes[2] memory _sigs, bytes32 _txHash)
        private 
        view
        returns (bool)
    {
        bytes32 ethSignedHash = _txHash.toEthSignedMessageHash();

        for (uint256 i = 0; i < _sigs.length; i++) {
            address signer = ethSignedHash.recover(_sigs[i]);
            bool valid = signer == owners[i];

            if (!valid) {
                return false;
            }
        }

        return true;
    }
}
/* 
虽然当前的 executed 映射已经阻止了完全相同的交易哈希再次执行。
不过，它仍有可以改进的地方：
    没有绑定 block.chainid，同一地址、相同交易参数的签名可能在另一条链或分叉链上被重放。
    nonce 没有顺序管理，无法表达严格的交易序列。
    更标准的做法是使用 EIP-712，绑定 chainId、verifyingContract 和结构化交易数据。
*/ 
