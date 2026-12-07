# Honeypot

## Overview

This example demonstrates a honeypot that combines a reentrancy vulnerability with hidden malicious behavior.

The Bank contract allows users to deposit and withdraw Ether. Its withdraw() function transfers Ether to the caller before updating the caller's recorded balance, making it vulnerable to reentrancy.

The intended trap is the Honeypot contract, which is supplied as the bank's Logger. It behaves like an ordinary logger for deposits, but reverts when it receives a withdrawal log. As a result, the entire withdrawal transaction reverts, including the attacker's nested calls.

## Files

- `Vulnerable.sol`: Defines Bank, the ordinary Logger, and the malicious Honeypot.
- `Attack.sol`: Implements a reentrant caller that repeatedly invokes Bank.withdraw() from its fallback function.

## Vulnerability

The vulnerable withdrawal sequence in Bank is:

1. Read the caller's recorded balance.
2. Send Ether to the caller using call.
3. Update the caller's recorded balance.
4. Call the configured logger.

Because the external Ether transfer occurs before the balance update, a contract recipient can re-enter withdraw() from its fallback function while its recorded balance has not yet been updated.

The Attack contract demonstrates this behavior. Its fallback function calls bank.withdraw(1 ether) again whenever the bank still holds at least 1 Ether.

## Honeypot Mechanism

The bank accepts a logger contract through its constructor. The ordinary Logger.log() function only emits an event.

The Honeypot.log() function also emits an event, but reverts when the action is Withdraw. When the attacker's withdrawal reaches the logger call, the honeypot reverts. That revert propagates through the nested calls and rolls back the entire transaction, including Ether transfers and state changes made during that transaction.

This honeypot does not distinguish attackers from ordinary users. It blocks every withdrawal, so it is a teaching example rather than a practical selective defense.

## Attack Flow

1. Alice deploys Honeypot.
2. Alice deploys Bank, passing the honeypot address as its logger.
3. Alice deposits 1 Ether into the bank.
4. Eve identifies the reentrancy issue in Bank.withdraw().
5. Eve deploys Attack with the bank address.
6. Eve calls Attack.attack() with 1 Ether.
7. The attack contract deposits the Ether and starts withdrawing.
8. Its fallback function re-enters Bank.withdraw() while the bank still has enough Ether.
9. When a withdrawal call reaches Honeypot.log(), the honeypot reverts.
10. The complete attack transaction is rolled back. The attacker does not keep any Ether transferred during the reverted transaction, but still pays the transaction's gas cost.

## Solidity 0.8+ Demonstration Note

The original tutorial uses balances[msg.sender] -= _amount. With Solidity 0.8 and later, arithmetic underflow reverts by default. In a reentrant execution, nested calls can therefore cause the transaction to revert during balance updates, before the honeypot behavior is observed.

This example includes an initial-balance snapshot to allow the reentrant call sequence to reach the logger under Solidity 0.8+:

```solidity
uint256 available = balances[msg.sender];
// ...
balances[msg.sender] = available - _amount;
```

This snapshot is not a reentrancy defense and does not faithfully reproduce the accounting behavior of the original implementation. It is only a compatibility adjustment for this demonstration. The source also shows an unchecked alternative to illustrate pre-0.8 arithmetic behavior; it is not a recommended implementation.

## Mitigation

- Follow the Checks-Effects-Interactions pattern: update the user's balance before making the external Ether transfer.
- Consider using a reentrancy guard when appropriate.
- Treat external calls, including calls to logging or callback contracts, as potentially untrusted interactions.
- Do not rely on a honeypot or hidden behavior as a security control.

## Key Takeaways

- Sending Ether with call transfers control to the recipient and can enable reentrancy.
- A later revert in an external call rolls back the entire transaction, including nested calls.
- A honeypot can use apparently ordinary dependencies to conceal malicious behavior.
- This example's honeypot blocks all withdrawals, not only malicious ones.
- The Solidity 0.8+ balance snapshot is a demonstration workaround, not a secure accounting pattern.

## Compiler

- Solidity: `^0.8.19`
