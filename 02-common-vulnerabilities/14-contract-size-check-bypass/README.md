# Contract Size Check Bypass

## Overview

This example demonstrates why checking a caller's contract code size is not a reliable way to prevent smart contracts from calling a function.

The vulnerable contract uses `extcodesize` to determine whether the caller is a contract. During construction, however, a contract's runtime bytecode has not yet been stored at its address, so the code-size check returns zero. A contract can call the protected function from its constructor and bypass the check.

## Files

- `Vulnerable.sol` — Uses `extcodesize` to reject callers that appear to be contracts.
- `Attack.sol` — Compares a call made after deployment with a call made from another contract's constructor.
- `Fixed.sol` — Replaces caller-type detection with explicit owner-based authorization.

## Vulnerability

The `isContract()` function reads the caller's code size with the EVM `EXTCODESIZE` opcode:

```solidity
assembly {
    size := extcodesize(account)
}
return size > 0;
```

For a contract that has already been deployed, its runtime code is normally present and the function returns `true`.

During that contract's constructor, its runtime code has not yet been installed. Its code size is therefore zero, even though the address is in the process of creating a contract.

As a result, `require(!isContract(msg.sender))` does not reliably distinguish externally owned accounts from contract callers.

## Attack Flow

1. Deploy the `Target` contract.
2. Deploy `FailedAttack` and call its `pwn()` function.
3. The call to `Target.protected()` comes from an already deployed contract. Its code size is nonzero, so the check reverts.
4. Deploy `Hack` with the target address.
5. During the `Hack` constructor, call `Target.isContract(address(this))`. The result is `false` because the constructor's runtime code has not yet been deployed.
6. The constructor calls `Target.protected()`. The caller passes the code-size check and `pwned` becomes `true`.

## Mitigation

Do not use `extcodesize` or `address.code.length` as an authorization mechanism or as a reliable test for whether an address is a contract.

The `TargetFixed` example uses explicit access control:

- The deployer is stored as `owner` in the constructor.
- The `onlyOwner` modifier restricts the protected function to that address.
- Ownership can be transferred to a nonzero address.

A constructor-time call from `Hack` still fails because the caller is the new `Hack` contract address, not the owner of `TargetFixed`.

This approach controls **who is authorized**, rather than trying to infer **what kind of address** is calling. It also does not reject legitimate smart-contract wallets.

## Key Takeaways

- A contract's runtime code size is zero while its constructor is executing.
- `extcodesize` and `address.code.length` cannot reliably identify all contract callers.
- Caller-type checks should not be used as a substitute for access control.
- Prefer explicit authorization, such as roles, ownership, or another application-specific permission model.

## Compiler

Solidity `^0.8.19`.
