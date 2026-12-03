# Weak Randomness

## Overview

This example demonstrates why `blockhash` and `block.timestamp` should not be used as secure sources of randomness for on-chain games or other applications that depend on unpredictable outcomes.

The vulnerable contract calculates a value from the previous block hash and the current block timestamp. The attack contract repeats the same calculation and submits the result in the same transaction.

## Files

- `Vulnerable.sol`: Defines `GuessTheRandomNumber`, a payable game that sends 1 ETH to a caller who submits the calculated value.
- `Attack.sol`: Reproduces the game's calculation and calls `guess()` with the matching value.

## Vulnerability

The game calculates its answer as:

```solidity
uint256 answer = uint256(
    keccak256(
        abi.encodePacked(blockhash(block.number - 1), block.timestamp)
    )
);
```

These inputs are available on-chain and the calculation is deterministic. An attacker can reproduce the same calculation rather than trying to guess an unpredictable secret value.

## Attack Flow

1. Deploy `GuessTheRandomNumber` and fund it with 1 ETH.
2. Deploy the `Attack` contract.
3. Call `Attack.attack()` and pass the game contract address.
4. The attack contract calculates the same value using the current block context.
5. It calls `GuessTheRandomNumber.guess()` with that value.
6. If the value matches and the prize has not already been sent, the game transfers 1 ETH to the attack contract.

The attack contract includes a `receive()` function so it can accept the ETH transfer.

## Mitigation

- Do not use `blockhash` or `block.timestamp` as secure randomness for valuable outcomes.
- Use a verifiable randomness service such as Chainlink VRF when appropriate.
- For protocols that can tolerate the interaction model, carefully design a commit-reveal scheme.
- Do not assume `block.prevrandao` is completely manipulation-proof; evaluate the threat model and value at risk.

## Key Takeaways

- Hashing public, deterministic block data does not make the result secure randomness.
- Attackers can reproduce on-chain calculations when they have the same inputs.
- Randomness design should account for block producers, timing, and the value being distributed.
- The example marks the prize as sent before making the external ETH transfer, preventing repeated claims in this simplified game.

## Compiler

- Solidity: `^0.8.26`
