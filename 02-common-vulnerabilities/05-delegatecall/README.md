# Delegatecall

## Overview

These examples demonstrate how an unsafe use of `delegatecall` can allow an attacker to modify the caller's storage. The key risk is that code from another contract executes in the context of the calling contract.

When using `delegatecall`, the execution context preserves the caller's storage, address, and `msg.sender`. As a result, the code being executed can read and write the caller's state.

## Files

- `Vulnerable1.sol`: Demonstrates a fallback function that forwards calldata to a library contract using `delegatecall`.
- `Attack1.sol`: Calls the vulnerable contract with the encoded `pwn()` function selector.
- `Vulnerable2.sol`: Demonstrates how a delegatecall target stored in a state variable can be overwritten.
- `Attack2.sol`: Uses the storage-layout mismatch to replace the library address and then execute attacker-controlled code.

## Attack 1: Overwriting the Owner

### Vulnerability

Both `Lib` and `HackMe` declare `owner` in storage slot 0. The `HackMe` fallback function delegates the incoming calldata to `Lib`.

The `Lib.pwn()` function writes `msg.sender` into slot 0. Because it runs through `delegatecall`, that write changes `HackMe.owner`, not `Lib.owner`.

### Attack Flow

1. Deploy `Lib`.
2. Deploy `HackMe` with the `Lib` address.
3. Deploy `Attack` with the `HackMe` address.
4. Call `Attack.attack()`, which makes a regular call to `HackMe` with the `pwn()` selector.
5. `HackMe`'s fallback delegates the call to `Lib.pwn()`.
6. The `owner` stored in `HackMe` becomes the `Attack` contract address.

In this call chain, `HackMe` is called by `Attack`, so `msg.sender` during the delegated execution is the `Attack` contract.

## Attack 2: Overwriting the Delegatecall Target

### Vulnerability

In `HackMe2`, the `lib` address is stored in slot 0, followed by `owner` in slot 1. In `Lib2`, `someNumber` is stored in slot 0.

The first delegated call writes the supplied number into slot 0 of `HackMe2`. By passing the numeric representation of the `Attack2` address, the attacker overwrites `HackMe2.lib`.

### Attack Flow

1. Deploy `Lib2`.
2. Deploy `HackMe2` with the `Lib2` address.
3. Deploy `Attack2` with the `HackMe2` address.
4. Call `Attack2.attack()`.
5. The first call overwrites `HackMe2.lib` with the `Attack2` address.
6. The second call delegates to `Attack2.doSomething()`.
7. That function writes `msg.sender` into slot 1, changing `HackMe2.owner` to the `Attack2` contract address.

## Mitigation

- Avoid using `delegatecall` with untrusted or user-controlled targets.
- Carefully validate and protect any address used as a delegatecall target.
- Understand and verify storage layout compatibility whenever delegatecalled code accesses state.
- Prefer safer library patterns and designs that do not allow untrusted code to execute in the caller's storage context.

## Key Takeaways

- `delegatecall` executes another contract's code using the caller's storage context.
- Storage slot alignment matters more than variable names.
- A storage-layout mismatch can overwrite critical state, including ownership and implementation addresses.
- A delegatecall target that can be overwritten may turn the caller into an execution context for attacker-controlled code.

## Compiler

- Solidity: `^0.8.26`
