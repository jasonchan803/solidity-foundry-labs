# Denial of Service

## Overview

This example demonstrates a denial-of-service (DoS) vulnerability caused by making an essential state transition depend on a successful Ether transfer to an external contract.

The `KingOfEther` contract allows anyone to become the new king by sending more Ether than the current balance. Before updating the king, it refunds the previous king. If the refund fails, the entire transaction reverts, preventing anyone from taking the throne.

An attacker can become king with a contract that deliberately rejects incoming Ether. After that, every attempt to replace the attacker as king fails at the refund step.

## Files

- `Vulnerable.sol`: Implements `KingOfEther`. It refunds the previous king before updating the king and requires the refund to succeed.
- `Attack.sol`: Implements a contract whose `receive()` function always reverts, allowing it to block future throne claims.
- `Fixed.sol`: Demonstrates a pull-payment approach. Refunds are credited to user balances and users withdraw their own Ether separately.

## Vulnerability

The vulnerable contract performs an external call to the current king:

```solidity
(bool sent,) = king.call{value: balance}("");
require(sent, "Failed to send Ether");
```

The current king may be a contract. If that contract rejects the Ether transfer, the low-level call returns `false`. Because the result is checked with `require`, the whole `claimThrone()` transaction reverts.

This means that becoming king gives the new king's contract the ability to prevent all subsequent throne claims by refusing the refund.

## Attack Flow

1. Deploy `KingOfEther`.
2. Alice calls `claimThrone()` with 1 ETH and becomes king.
3. Bob calls `claimThrone()` with 2 ETH. Alice receives her 1 ETH refund, and Bob becomes king.
4. Deploy `Attack` with the address of the `KingOfEther` contract.
5. Call `Attack.attack()` with 3 ETH. The attack contract becomes king.
6. The attack contract's `receive()` function reverts whenever it receives Ether.
7. When another user tries to become king by sending more Ether, `KingOfEther` attempts to refund the attack contract. The refund fails, so the transaction reverts and the king is not changed.

The attack contract does not need to steal Ether. It only needs to make the required refund impossible.

## Mitigation

Use a pull-payment pattern instead of pushing Ether to an external address during a critical state transition.

The example in `Fixed.sol` credits the previous king's refund to a balance:

```solidity
balances[king] += balance;

balance = msg.value;
king = msg.sender;
```

The previous king can later withdraw the credited amount:

```solidity
uint256 amount = balances[msg.sender];
balances[msg.sender] = 0;
(bool sent, ) = payable(msg.sender).call{value: amount}("");
require(sent, "Failed to send Ether");
```

This separates the throne-claim operation from the external Ether transfer. A recipient that cannot receive Ether no longer prevents another user from becoming king.

The withdrawal function also follows the Checks-Effects-Interactions pattern by setting the user's balance to zero before making the external call.

## Key Takeaways

- External calls can fail or execute arbitrary recipient code.
- Do not make critical state changes depend on an external recipient accepting Ether.
- Pull payments help isolate failed withdrawals from the main protocol flow.
- Update internal accounting before making external calls.

## Compiler

- Solidity: `^0.8.26`
