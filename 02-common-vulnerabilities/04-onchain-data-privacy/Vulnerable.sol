// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

// 所有合约都容受到攻击
// 所有在智能合约上的数据都能被读取
// 让我们看看我们如果去读取 private 数据，在这个过程中你会学到Solidity是如何存储状态变量的

/*
    Storage（存储）
    一个合约有个2**256个slot(存储槽)
    每个存储槽是32字节
    数据会按照声明顺序，按顺序从0开始逐一存入存储槽（Solidity自动分配）
    存储会自动优化空间，如果相邻的数据合并后少于32字节，他们会打包一起放进相同的存储槽，从右往左存放
*/

contract Vault {
    // slot 0
    uint256 public count = 123;
    // slot 1   
    address public owner = msg.sender;  // 约20字节
    bool public isTrue = true;  // 1字节
    uint16 public u16 = 31;  // 2字节
    // 总共 23 字节 < 32 字节，所以可以打包

    // slot 2
    bytes32 private password;

    // 常量不占用存储空间，在编译时直接替换值
    uint256 public constant someConst = 123;

    // slot 3, 4, 5（固定长度数组，每个元素占用一个存储槽）
    bytes32[3] public datas;

    struct User {
        uint256 id;
        bytes32 password;
    }
    // slot 6 (动态数组，存储的是动态数组的长度数据)
    // 数组元素存储在从 keccak256(6) 开始的位置
    // 元素存储位置 = keccak256（数组长度槽（slot）） + (索引（index） * 元素长度（elementSize））
    // 结构体字段位置 = keccak256（数组长度槽（slot）） + (索引（index） * 元素长度（elementSize）） + 字段偏移
    // 这个运算出来的只是这个元素的slot，还需要通过汇编传入slot才可以读取里面的数据
    // 读取出来的数据都是bytes，你还需要转换相应的数据才可以
    User[] private users;

    // slot 7（映射不存储具体数据，所以槽7为空，但会有映射标识符）
    // 映射值位置 = keccak256（键（key）,映射声明槽（slot））
    // 结构体映射字段位置 = keccak256（键（key）,映射声明槽（slot））+ 字段偏移
    // 这个运算出来的只是这个元素的slot，还需要通过汇编传入slot才可以读取里面的数据
    // 读取出来的数据都是bytes，你还需要转换相应的数据才可以
    mapping(uint256 => User) private idToUser;

    constructor(bytes32 _password) {
        password = _password;
    }

    function addUser(bytes32 _password) public {
        User memory user = User({id: users.length, password: _password});

        users.push(user);
        idToUser[user.id] = user;
    }

    function getArrayLocation(uint256 slot, uint256 index, uint256 elementSize)
        public 
        pure 
        returns (uint256)
    {
        return
            uint256(keccak256(abi.encodePacked(slot))) + (index * elementSize);
    }

    function getMapLocation(uint256 slot, uint256 key)
        public 
        pure 
        returns (uint256)
    {
        return
            uint256(keccak256(abi.encodePacked(key, slot))); 
    }

     function readStorageSlot(uint256 slot) public view returns (bytes32 data) {
        assembly {
            // sload 指令从指定存储槽读取32字节数据
            data := sload(slot)
        }
        return data;
    }
    
    /**
     * 方法2: 读取并转换为具体类型
     */
    function readStorageAsUint(uint256 slot) public view returns (uint256) {
        bytes32 data;
        assembly {
            data := sload(slot)
        }
        return uint256(data);
    }
}
/*总结：不要把敏感的信息存入区块链中，因为即使是 private 数据也是可以访问的
    数组和映射之间的区别是数据是按顺序存储的，一个接一个，如果都是长度为1的元素，算出第一个元素的存储号，+1就是第二个，
    如此类推，但是映射只要键不一样，就全部完全不一样
    如果是数组中含有结构体或者是结构体映射，那么就要加上字段偏移，这时候就都是一样的，按顺序往后+1就是下一个元素
    其实各有各的优势，映射和结构体的结合既可以快速找到数据，也可以让数据按顺序排下去，但是映射和映射之间就没有关联了，
    而数组结构体则是所有数据都按顺序排序，统一性更好，但是查找起来相对会麻烦一点
*/
