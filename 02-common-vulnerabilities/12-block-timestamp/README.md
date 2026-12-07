# Block Timestamp Manipulation

## Overview

This example demonstrates the risks of using block.timestamp as a source of randomness.

Block timestamps are constrained by the consensus rules of the blockchain. Depending on the chain and its consensus mechanism, block producers may have some influence over timestamps and transaction inclusion, but they cannot necessarily choose any arbitrary timestamp.

Even when constrained, a block timestamp is public and predictable. It should not be treated as a secure source of randomness.

## Files

- `Vulnerable.sol`: Defines a roulette game that pays out its balance when the block timestamp is divisible by 15.

## Vulnerability

The Roulette contract requires a player to send exactly 10 Ether:

```solidity
require(msg.value == 10 ether);
```

It then checks whether the current timestamp is divisible by 15:

```solidity
if (block.timestamp % 15 == 0) {
    (bool sent, ) = msg.sender.call{value: address(this).balance}("");
    require(sent, "Failed to send Ether");
}
```

The result is deterministic and can be predicted from the timestamp. A participant with influence over block production or transaction ordering may be able to improve their chances of submitting a transaction in a favorable block.

The issue is not that a block producer can always set any timestamp they want. The issue is that a timestamp is not an unpredictable random value, and its limited influenceability can create additional risk.

## Attack Flow

1. Alice deploys Roulette with 10 Ether.
2. Eve operates or has influence over block production.
3. Eve attempts to have a transaction included in a block whose timestamp is divisible by 15.
4. If the transaction is included in a block satisfying the condition, the contract transfers its entire balance to Eve.

The ability to influence a timestamp or transaction's inclusion depends on the blockchain and its consensus and block-building rules. The example illustrates the risk rather than guaranteeing that an attacker can select an arbitrary timestamp.

## Mitigation

- Do not use block.timestamp as a source of secure randomness.
- Do not assume that a timestamp-based condition is unpredictable merely because users cannot directly set the block timestamp.
- If an application needs randomness, use a randomness mechanism designed for the target chain and threat model, such as a verifiable random function service where appropriate.
- Account for the specific chain's consensus rules and block production model when relying on block metadata.

## Note on pastBlockTime

The example includes:

```solidity
require(block.timestamp != pastBlockTime);
pastBlockTime = block.timestamp;
```

This prevents another call with the same timestamp value. It does not strictly limit the contract to one call per block, because different blocks may share the same timestamp.

## Key Takeaways

- Block timestamps are constrained by consensus rules, but are not secure randomness.
- A timestamp-based condition is deterministic and can be predicted.
- The degree of timestamp influence depends on the blockchain and its consensus mechanism.
- Checking that the timestamp differs from the previous timestamp is not the same as enforcing one interaction per block.

## Compiler

- Solidity: `^0.8.19`
