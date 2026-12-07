# Front-Running

## Overview

This example demonstrates a front-running vulnerability in a hash-guessing game.

The vulnerable contract rewards the first caller who submits the correct solution. Because the solution is included in a public transaction, another participant monitoring pending transactions may learn the answer and submit a competing transaction.

A higher transaction fee may increase the chance of being included earlier, but it does not guarantee transaction ordering. Block builders and the chain's transaction-ordering rules determine the final order.

## Files

- `Vulnerable.sol`: Defines FindThisHash, which pays 10 Ether to a caller who supplies the correct string.
- `Fixed.sol`: Demonstrates a commit-reveal approach that binds a solution to the submitting address and a secret.

## Vulnerability

The vulnerable contract checks the supplied solution:

```solidity
require(
    hash == keccak256(abi.encodePacked(solution)),
    "Incorrect answer"
 );
```

If the check succeeds, the contract sends 10 Ether to msg.sender.

The solution is exposed in the transaction input when a user calls solve(). A participant monitoring pending transactions can copy the solution and submit their own transaction. If that transaction is ordered first, the participant may receive the reward instead of the original solver.

The example does not include a game-ended flag or a one-time reward state. The contract relies on its available Ether to limit successful payouts; this is a separate game-design limitation from the front-running issue.

## Attack Flow

1. Alice deploys FindThisHash with 10 Ether.
2. Bob discovers that Ethereum is the correct solution.
3. Bob submits solve(Ethereum).
4. Eve monitors pending transactions and sees Bob's solution.
5. Eve submits the same solution with a higher transaction fee.
6. If Eve's transaction is ordered before Bob's, Eve can receive the reward.
7. Bob's transaction then executes after the reward has been paid and may fail because the contract no longer has enough Ether.

A higher fee can influence transaction priority in some environments, but it does not guarantee that a transaction will be ordered first.

## Mitigation: Commit-Reveal

The fixed example uses a two-phase commit-reveal scheme.

### 1. Commit Phase

The user calculates a commitment hash from their address, the solution, and a private secret:

```solidity
bytes32 commitment = keccak256(
    abi.encode(msg.sender, solution, secret)
 );
```

The user submits only this hash through commitSolution(). The solution and secret are not included in the commit transaction. The contract stores the commitment against msg.sender, together with the block number at which it was committed. Each address can commit only once in this example.

### 2. Reveal Phase

After at least one later block, the user calls revealSolution() and supplies the solution and secret.

The contract recomputes the commitment using the caller's address:

```solidity
keccak256(abi.encode(msg.sender, _solution, _secret))
```

It compares the result with the stored commitment. A front-runner who copies the revealed solution and secret but submits from a different address will calculate a different commitment and fail the check.

The contract then verifies that the revealed solution matches the target hash. If it does, the caller is marked as the winner, the game ends, and the reward is sent.

The example uses abi.encode() for the commitment so the multiple parameters are encoded unambiguously. It uses abi.encodePacked() to hash the single solution string against the target hash.

## Additional Design Considerations

- The contract requires block.number > commit.commitBlock, so a reveal must occur in a later block. This is a block-based delay, not a fixed time delay.
- There is no reveal deadline in this example. A production design may need an expiry or recovery mechanism to avoid commitments remaining unresolved indefinitely.
- The example permits only one commitment per address and does not implement a reset mechanism.
- The reward is initialized from the constructor's msg.value.

The source also mentions submarine sends as another possible approach, but notes that this technique is not suitable for this simple hash-guessing game.

## Key Takeaways

- Public transaction inputs can expose information before a transaction is executed.
- Transaction fees can influence ordering but do not guarantee it.
- Commit-reveal schemes separate committing to a value from revealing that value.
- Binding the commitment to msg.sender prevents another address from reusing a copied reveal to claim the original commitment.
- Commit-reveal designs also need clear rules for reveal timing, expiry, and unresolved commitments.

## Compiler

- Solidity: `^0.8.19`
