# Common Smart Contract Vulnerabilities

## Overview

This section is a hands-on collection of Solidity and EVM security examples. It covers common vulnerability patterns, the assumptions that make them exploitable, attack demonstrations, and mitigation approaches.

The examples are based on Solidity By Example learning materials and are reproduced and annotated as part of my own study. The goal is to understand how each issue arises by reading and executing the contracts, tracing the attack flow, and examining defensive patterns.

There are 16 topics in this section. Each topic has its own folder and README with a more detailed explanation.

## Topics

| # | Topic | Main Concept |
|---|---|---|
| 01 | [Reentrancy](./01-reentrancy/) | External calls before state updates; reentrant execution; Checks-Effects-Interactions and reentrancy guards |
| 02 | [Arithmetic Overflow and Underflow](./02-arithmetic-issues/) | Integer wraparound in older Solidity versions and checked arithmetic in Solidity 0.8+ |
| 03 | [Forced ETH Transfer with SELFDESTRUCT](./03-selfdestruct/) | Unexpected ETH transfers and the difference between actual balance and internal accounting |
| 04 | [On-Chain Data Privacy](./04-onchain-data-privacy/) | Publicly observable storage, variable packing, storage slots, arrays, mappings, and `sload` |
| 05 | [Delegatecall](./05-delegatecall/) | Executing external code in the caller's storage context and storage-layout collisions |
| 06 | [Weak Randomness](./06-weak-randomness/) | Predictable on-chain values derived from block data |
| 07 | [Denial of Service](./07-denial-of-service/) | External payment failures blocking critical state transitions; pull-payment patterns |
| 08 | [tx.origin Phishing](./08-tx-origin/) | Insecure authorization based on the original transaction initiator |
| 09 | [Untrusted Contracts](./09-untrusted-contracts/) | Contract-type conversions and function interfaces do not authenticate deployed code |
| 10 | [Honeypot](./10-honeypot/) | Reentrancy combined with a malicious dependency that reverts and rolls back the transaction |
| 11 | [Front-Running](./11-front-running/) | Public transaction inputs, transaction ordering, and commit-reveal |
| 12 | [Block Timestamp Manipulation](./12-block-timestamp/) | Timestamp predictability, limited producer influence, and unsafe timestamp-based conditions |
| 13 | [Signature Replay](./13-signature-replay/) | Reuse of valid signatures and replay protection using transaction hashes and execution tracking |
| 14 | [Contract Size Check Bypass](./14-contract-size-check-bypass/) | Constructor-time zero code size and why code-size checks are not access control |
| 15 | [Deploy Different Contracts at the Same Address](./15-deploy-different-contracts-at-the-same-address/) | Historical `CREATE`/`CREATE2` address reuse, `SELFDESTRUCT`, and `delegatecall` |
| 16 | [63/64 Gas Forwarding](./16-gas-forwarding/) | EIP-150 gas forwarding limits and the effect of retained gas on refund calculations |

## Learning Areas

The examples can be viewed through several broader security themes:

### External Calls and Control Flow

- Reentrancy
- Denial of Service
- Honeypot behavior
- Untrusted external contracts
- `delegatecall`

These examples highlight that external interactions may transfer control, execute unexpected code, or cause a transaction to revert.

### State, Storage, and Accounting

- Arithmetic overflow and underflow
- Forced ETH transfers
- On-chain storage visibility
- Storage-layout collisions
- Contract address reuse

These examples show why contract state, storage layout, and internal accounting assumptions need to be explicit and carefully validated.

### Transaction and Block Data

- Weak randomness
- Front-running
- Block timestamp manipulation
- Signature replay
- 63/64 gas forwarding

These examples explore how public transaction data, block context, signatures, and EVM execution rules affect contract security.

## Repository Structure

Each numbered folder contains the Solidity source files and a topic-specific README.

Depending on the example, a folder may include:

- `Vulnerable.sol` — the contract or code pattern demonstrating the issue.
- `Attack.sol` — a contract used to demonstrate the attack.
- `Fixed.sol` — an example of a mitigation or safer implementation.
- Supporting source files — for example, `ECDSA.sol` in the signature replay example.
- `README.md` — overview, vulnerability explanation, attack flow, mitigation, and relevant technical notes.

Not every topic has all of these files. Some are conceptual or storage-layout demonstrations, while others focus on a specific EVM behavior or attack scenario.

## Important Technical Notes

- **Compiler versions matter.** The examples use different Solidity versions, including older versions needed to demonstrate legacy arithmetic behavior. Check each folder's README and source pragmas before compiling.
- **EVM fork behavior matters.** In particular, the behavior of `SELFDESTRUCT` changed with EIP-6780 after the Cancun upgrade. The address-reuse example describes a historical attack flow that cannot be reproduced as written on post-Cancun Ethereum mainnet.
- **A demonstration fix is not automatically production-ready.** The fixed examples illustrate specific defensive ideas. Production contracts require broader review of authorization, state transitions, external calls, chain-specific behavior, and economic assumptions.
- **A successful compilation is not proof of security.** Understanding the execution path and testing both vulnerable and defensive behavior are essential.

## Disclaimer

These contracts are intentionally vulnerable or simplified for educational purposes. They are intended for learning and experimentation in controlled environments. Do not deploy the vulnerable examples or use them with real funds.
