# tx.origin Phishing

## Overview

This example demonstrates why `tx.origin` should not be used for authorization.

The vulnerable `Wallet` contract checks whether `tx.origin` is equal to the wallet owner. An attacker can deploy an intermediary contract and trick the owner into calling it. The intermediary then calls the wallet, and the wallet still sees the owner as `tx.origin`, even though the immediate caller is the attack contract.

As a result, the wallet mistakenly authorizes a transfer initiated through the attacker's contract.

## Files

- `Vulnerable.sol`: Implements a wallet that uses `tx.origin` to check whether the caller is the owner.
- `Attack.sol`: Implements an intermediary contract that calls the wallet and sends its Ether to the attack contract's deployer.

## Vulnerability

The vulnerable authorization check is:

```solidity
require(tx.origin == owner, "Not owner");
```

The difference between `msg.sender` and `tx.origin` is important:

- `msg.sender` is the immediate caller of the current function.
- `tx.origin` is the externally owned account that originally initiated the transaction.

For a call chain such as Alice → Attack → Wallet:

- In `Attack`, `msg.sender` is Alice.
- In `Wallet`, `msg.sender` is the Attack contract.
- In `Wallet`, `tx.origin` is still Alice.

The wallet therefore treats the call as authorized, even though the wallet function is being called by an untrusted intermediary.

## Attack Flow

1. Alice deploys `Wallet` and deposits 10 ETH. Alice becomes the wallet owner.
2. Eve deploys `Attack`, passing Alice's wallet address to its constructor. Eve is stored as the attack contract's `owner`.
3. Eve tricks Alice into calling `Attack.attack()`.
4. `Attack.attack()` calls `wallet.transfer(owner, address(wallet).balance)`.
5. In the wallet, `tx.origin` is Alice, so the vulnerable authorization check passes.
6. The wallet transfers its Ether to Eve, the attack contract's deployer.

The key is that Alice is tricked into initiating the transaction. The attack contract uses Alice's transaction origin to pass the wallet's flawed authorization check.

## Mitigation

Use `msg.sender` rather than `tx.origin` for contract-level authorization:

```solidity
require(msg.sender == owner, "Not owner");
```

With this check, the wallet sees the Attack contract as the caller, not Alice. The intermediary contract therefore cannot pass the owner check simply because Alice initiated the transaction.

For more complex authorization requirements, use explicit roles, signatures, or other carefully designed access-control mechanisms rather than relying on `tx.origin`.

## Key Takeaways

- `tx.origin` identifies the original transaction initiator, not the immediate caller.
- A malicious intermediary can exploit authorization checks based on `tx.origin`.
- Use `msg.sender` for ordinary caller-based access control.
- Never assume that a transaction initiated by the owner means every contract call in its execution path is trustworthy.

## Compiler

- Solidity: `^0.8.26`
