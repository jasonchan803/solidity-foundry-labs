# Reentrancy

## Overview

A reentrancy vulnerability occurs when a contract makes an external call and the called contract re-enters the original contract before the initial function execution has completed. If critical state variables have not yet been updated, the attacker may execute the same logic multiple times, potentially withdrawing funds repeatedly or causing unexpected state changes.

This example uses `EtherStore`. Users can deposit and withdraw ETH, but `withdraw()` transfers ETH before setting the user's balance to zero, leaving a reentrancy window.

## Files

- `Vulnerable.sol`: The vulnerable `EtherStore` contract.
- `Attack.sol`: Uses a payable fallback function to call `withdraw()` again when it receives ETH.
- `Fixed.sol`: Demonstrates the Checks-Effects-Interactions (CEI) pattern and a reentrancy guard.

## Vulnerability

The vulnerable function performs these steps:

1. Reads the caller's balance.
2. Transfers ETH to the caller using `call`, which can execute the recipient's code.
3. Sets the caller's balance to zero only after the transfer succeeds.

Because step 2 executes external code, the attack contract's fallback function can call `withdraw()` again before step 3 occurs. The recorded balance has not yet been cleared, so the withdrawal can be repeated.

## Attack Flow

1. Alice and Bob each deposit 1 ETH into `EtherStore`.
2. Deploy `Attack` and pass the `EtherStore` address to its constructor.
3. The attacker calls `Attack.attack()` and sends at least 1 ETH.
4. `Attack` deposits 1 ETH into `EtherStore` and calls `withdraw()`.
5. `EtherStore` transfers ETH to `Attack`, triggering its fallback function. If `EtherStore` still has at least 1 ETH, the fallback calls `withdraw()` again.
6. Reentrancy continues until the stopping condition is met or the target contract no longer has enough ETH to complete another transfer.

Under the example's initial funding and call conditions, the attack contract can recover the 1 ETH it deposited and withdraw additional ETH deposited by other users. The amount that can actually be extracted depends on the target's balance, the attack condition, and transaction execution.

## Mitigation

`Fixed.sol` demonstrates two defensive measures:

- **Checks-Effects-Interactions (CEI):** Update the contract state (set the user's balance to zero) before making the external ETH transfer.
- **Reentrancy Guard:** Use a lock to prevent a protected function from being entered again while it is executing.

CEI is the primary fix in this example; a reentrancy guard provides an additional layer of protection. In real-world contracts, defenses should be designed around the call graph, state transitions, and external interactions rather than relying on a modifier alone.

## Key Takeaways

- External calls, including ETH transfers, can execute recipient code.
- Do not postpone critical state updates until after an external call.
- Review all external interactions that may trigger callbacks, not only explicit function calls.
- After applying a fix, test that normal withdrawals succeed, balances are deducted only once, and reentrant attempts fail.

## Compiler

The example contracts use Solidity `^0.8.26`.
