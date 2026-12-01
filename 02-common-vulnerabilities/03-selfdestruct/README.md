# Forced ETH Transfer with SELFDESTRUCT

## Overview

This example demonstrates how ETH can be forcibly transferred to a target contract using `SELFDESTRUCT`, breaking assumptions the target contract makes about its ETH balance.

The `EtherGame` contract expects players to deposit exactly 1 ETH each. When the contract balance reaches 7 ETH, it records a winner. However, the contract uses `address(this).balance` to track the game's progress. An attacker can transfer ETH directly to the game contract through `SELFDESTRUCT` without calling its `deposit()` function. The actual balance can therefore reach the target amount without a winner being recorded.

## Files

- `Vulnerable.sol`: The `EtherGame` contract, which uses its actual ETH balance to determine game progress.
- `Attack.sol`: Uses `SELFDESTRUCT` to force the attack contract's ETH balance into the target contract.
- `Fixed.sol`: Uses an internal accounting variable, `balance`, to track deposits made through `deposit()`.

## Vulnerability

The core issue is relying on `address(this).balance` as the sole source of truth for business accounting.

A contract cannot guarantee that ETH will enter only through its intended payable functions. ETH can arrive through other protocol-supported mechanisms, so the actual ETH balance may differ from the contract's internal business records.

## Attack Flow

1. Deploy `EtherGame`.
2. Alice and Bob each deposit 1 ETH through `deposit()`.
3. Deploy `Attack` and provide it with the ETH to be forcibly transferred.
4. Call `Attack.attack()` to transfer the attack contract's ETH to `EtherGame` using `SELFDESTRUCT`.
5. The actual balance of `EtherGame` may reach 7 ETH, but no normal deposit call has set `winner` to a player.
6. Later players may be unable to deposit because the actual balance has already exceeded the target amount, leaving the game unable to complete normally.

## Mitigation

`Fixed.sol` uses an internal `balance` variable to track the amount deposited through the `deposit()` function. The game uses this variable to determine progress instead of relying directly on `address(this).balance`.

This prevents forcibly transferred ETH from changing the game's recorded deposit progress.

Note that internal accounting does not mean the contract can ignore its actual ETH balance. Withdrawals must still ensure that sufficient ETH is available, and the contract must account for possible differences between its recorded balance and its actual balance.

## EIP-6780 and Cancun

The Cancun upgrade introduced EIP-6780, which changed the behavior of `SELFDESTRUCT`:

- For a contract that was not created in the same transaction, `SELFDESTRUCT` generally transfers its ETH but no longer deletes the contract's code and storage.
- If a contract is created and then self-destructs within the same transaction, the special behavior that deletes its code and storage is retained.

This example relies on the ability to force-transfer ETH, not on deleting the target contract's code. Therefore, this balance-assumption issue remains relevant after Cancun.

## Key Takeaways

- Do not assume a contract's ETH balance can increase only through its intended payable functions.
- Distinguish the actual ETH balance from the protocol's internal accounting balance.
- For games, auctions, vaults, and other systems that depend on balance thresholds, check whether unexpected ETH transfers can break the state machine.
- Understand the current semantics of `SELFDESTRUCT`; do not rely on the outdated pre-Cancun assumption that it always deletes a contract.

## Compiler

The example contracts use Solidity `^0.8.26`. Execution behavior also depends on whether the test network or local EVM has Cancun (or a later) rules enabled.
