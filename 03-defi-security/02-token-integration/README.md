# Token Integration: Unsafe Permit Assumptions

## Overview

This example demonstrates an unsafe integration between an ERC-20 token, an ERC-20 permit interface, and a bank contract.

The bank assumes that a call to `permit` which does not revert has successfully established an allowance. However, ERC-20 does not define `permit` as part of its standard interface; permit is an optional extension supported by particular token implementations.

In this example, WETH does not implement `permit`. Instead, its payable `fallback` function is invoked when the bank calls the missing function selector. Since the fallback does not revert, the call appears successful even though no signature was verified and no allowance was changed.

## Contracts

- `IERC20`: the basic ERC-20 interface used by the example.
- `IERC20Permit`: an interface that adds the `permit` function; it is not part of the base ERC-20 standard.
- `WETH`: a simplified wrapped Ether token. It implements `deposit` and `withdraw`, and its fallback function calls `deposit()`. It does not implement `permit`.
- `ERC20Bank`: accepts token deposits, supports a `depositWithPermit` entry point, and tracks users' internal balances.

## Attack Scenario

The attack depends on Alice having already approved the bank to spend WETH, for example by granting it an unlimited allowance.

1. Alice approves `ERC20Bank` to spend her WETH.
2. Alice deposits 1 WETH into the bank. Her remaining WETH is still covered by the pre-existing allowance.
3. The attacker calls `depositWithPermit`, supplying Alice as `owner` and the attacker's own address as `recipient`. The attacker can provide empty or otherwise invalid signature fields because WETH does not implement `permit`.
4. The bank calls `token.permit(...)`. The call reaches WETH's fallback function, which calls `deposit()` with zero ETH. It does not validate a signature or update Alice's allowance, but it also does not revert.
5. The bank then calls `transferFrom(owner, address(this), amount)`. The existing allowance allows the bank to transfer Alice's remaining WETH.
6. The bank credits the transferred amount to `balanceOf[recipient]`, which is the attacker's address. The attacker can then withdraw the credited amount.

The important precondition is the existing allowance from Alice to the bank. The fallback call does not create that allowance; it merely fails to reject the unsupported permit call.

## Root Causes

### 1. Treating a non-reverting call as proof of permit authorization

A successful low-level or interface call only indicates that the external call did not revert. It does not prove that the target implemented the intended function or performed the expected state change. A permissive fallback function can accept an unknown function selector.

### 2. Crediting an arbitrary recipient

The function accepts `owner` and `recipient` independently, but the token allowance only authorizes the bank to transfer tokens from `owner`. It does not authorize the caller to assign the bank's internal deposit credit to an arbitrary `recipient`.

This is a separate authorization flaw in the bank's accounting logic.

## Mitigation Considerations

1. **Do not assume every ERC-20 supports permit**  
   Treat permit as an optional token capability. Use it only with assets whose implementation is known to support the expected permit standard.

2. **Validate the intended authorization flow**  
   Do not interpret a non-reverting permit call as proof that an allowance was granted by a valid signature. Where permit support is optional, design an explicit and safe fallback path rather than silently relying on an existing allowance.

3. **Bind the credited recipient to an authorized party**  
   A caller must not be able to transfer tokens from an owner and freely choose who receives the bank's internal credit. The recipient should be the owner, or a different recipient should be authorized through a separate signature or other explicit authorization mechanism.

4. **Handle ERC-20 return values safely**  
   Check the return values of `transfer` and `transferFrom`, or use a well-reviewed safe-transfer wrapper that handles tokens with non-standard return behavior. The example checks the boolean result in its deposit, depositWithPermit, and withdraw paths.

5. **Validate supported assets**  
   A production bank should define which token implementations it supports and account for non-standard token behavior. Merely casting an arbitrary address to an interface does not prove that the contract implements that interface.

## Key Takeaways

- `permit` is an extension and is not guaranteed to exist on every ERC-20 token.
- A fallback function may accept an unsupported function call without performing the expected operation.
- A call that does not revert is not proof that a signature was verified or an allowance was updated.
- Token-level allowance and protocol-level accounting authorization are different things.
- The bank must independently authorize who receives internal credit for tokens transferred from an owner.

## Disclaimer

This is a deliberately simplified educational example. The WETH and ERC-20 implementations are included to demonstrate the integration issue and should not be used as production token contracts.
