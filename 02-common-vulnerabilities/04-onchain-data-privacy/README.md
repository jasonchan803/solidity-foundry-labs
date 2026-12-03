# On-Chain Data Privacy

## Overview

This example demonstrates why Solidity's `private` visibility does not make on-chain data confidential. Contract storage is publicly observable, and a reader can inspect storage slots directly rather than relying on the contract's public getter functions.

The example also introduces Solidity storage layout: slot allocation, variable packing, fixed-size arrays, dynamic arrays, mappings, and reading storage with inline assembly.

## Files

- `Vulnerable.sol`: Defines a `Vault` contract with public and private state variables, a fixed-size array, a dynamic array, and a mapping. It includes helper functions for calculating storage locations and reading slots with `sload`.

## Key Concepts

### 1. Private Does Not Mean Secret

The `private` keyword restricts access from other Solidity contracts at the language level. It does not encrypt the value or prevent someone from reading the contract's storage directly.

Do not store passwords, private keys, or other secrets in plaintext in contract storage, even if the variable is declared `private`.

### 2. Storage Layout

Solidity assigns state variables to 32-byte storage slots. Variables are generally laid out in declaration order, and adjacent value types may share a slot when they fit.

In this example:

| Slot | Contents |
| --- | --- |
| 0 | `count` |
| 1 | `owner`, `isTrue`, and `u16` (packed together) |
| 2 | `password` |
| 3–5 | The three elements of `datas` |
| 6 | The length of the dynamic array `users` |
| 7 | The mapping declaration slot for `idToUser` |

The constant `someConst` does not occupy a storage slot.

### 3. Dynamic Arrays

For a dynamic array whose declaration slot is `p`, its data begins at:

```solidity
keccak256(abi.encode(p))
```

The location of an element depends on its index and storage footprint. The helper `getArrayLocation` illustrates the calculation for elements that occupy a known number of full slots; it is not a general-purpose layout calculator for packed values or every possible type.

### 4. Mappings

For a mapping with key `k` declared at slot `p`, the value location is derived from:

```solidity
keccak256(abi.encode(k, p))
```

For a mapping whose value is a struct, fields are located relative to that value's base slot. Field offsets depend on the struct's actual storage layout, including any packing.

### 5. Reading Storage

The example uses inline assembly and `sload` to read a specified storage slot:

```solidity
assembly {
    data := sload(slot)
}
```

The returned 32-byte word may need to be decoded or cast according to the type and packing of the stored value.

## Key Takeaways

- `private` controls Solidity-level access; it does not provide on-chain confidentiality.
- Storage layout follows Solidity's slot allocation and packing rules.
- Dynamic arrays and mappings derive data locations using keccak256-based calculations.
- Struct fields and packed values require attention to their actual storage layout.
- Never put plaintext secrets in public blockchain storage.

## Compiler

- Solidity: `^0.8.26`
