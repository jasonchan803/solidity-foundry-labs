# Deploy Different Contracts at the Same Address

## Overview

This example demonstrates how an address originally associated with an approved contract can later be associated with different contract code under the historical contract-destruction behavior of the EVM.

The example combines `CREATE2`, `CREATE`, `SELFDESTRUCT`, and `delegatecall`. The DAO approves a proposal contract. The attacker then recreates the deployer at the same address and uses the deployer's reset creation nonce to deploy a different contract at the proposal's former address.

When the DAO later executes the approved address with `delegatecall`, it executes the attacker's replacement code instead of the code that was originally reviewed.

## Files

- `Vulnerable.sol` — DAO, proposal contract, and the vulnerable execution flow.
- `Attack.sol` — Replacement attack contract and the `CREATE2` deployer factory.

## Address Derivation

The example relies on two different contract-creation mechanisms:

- `CREATE`: The new contract address is derived from the creator address and the creator's nonce.
- `CREATE2`: The new contract address is derived from the creator address, salt, and the hash of the initialization code.

The `DeployerDeployer` contract uses `CREATE2` with a fixed salt and the same `Deployer` initialization code. Under the historical behavior demonstrated by the tutorial, destroying the original `Deployer` and deploying it again with the same inputs recreates it at the same address.

The recreated `Deployer` starts with its creation nonce reset. It can therefore use `CREATE` to deploy a different contract at the address previously occupied by `Proposal`.

## Attack Flow

1. Alice deploys the DAO.
2. The attacker deploys `DeployerDeployer`.
3. The attacker calls `DeployerDeployer.deploy()`, which deploys `Deployer` with `CREATE2`.
4. The attacker calls `Deployer.deployProposal()`, which deploys the benign `Proposal` contract with `CREATE`.
5. Alice approves the proposal address in the DAO after reviewing the benign proposal.
6. Under the historical behavior assumed by this example, the attacker destroys the original `Proposal` and `Deployer`.
7. The attacker calls `DeployerDeployer.deploy()` again. The same `CREATE2` inputs recreate `Deployer` at its previous address.
8. The attacker calls `Deployer.deployAttack()`. Because the recreated deployer's creation nonce has reset, the new `Attack` contract is deployed at the former `Proposal` address.
9. Alice or another caller invokes `DAO.execute()` for the previously approved proposal.
10. The DAO uses `delegatecall` to execute the replacement `Attack` code in the DAO's storage context. The attack contract's `owner` variable occupies the same storage slot as the DAO's `owner`, so the DAO's owner value is overwritten with the external caller's address.

## Why Delegatecall Matters

A normal external call executes code in the callee's storage context. `delegatecall` instead executes the target code while preserving the calling contract's storage context and `msg.sender`.

The DAO marks the proposal as executed and then performs:

```solidity
proposal.target.delegatecall(
    abi.encodeWithSignature("executeProposal()")
);
```

The `Attack` contract declares `address public owner` as its first state variable. The DAO also stores its `owner` in the first storage slot. When the attack code runs through `delegatecall`, assigning to `owner` overwrites the DAO's first storage slot.

## Mitigation and Design Lessons

- Do not assume that an address will always contain the same code over time.
- For sensitive execution, consider validating the target's code identity, for example by checking an expected code hash, and ensure the validation is appropriate for the deployment architecture.
- Avoid unrestricted `delegatecall` to targets whose code can change or whose identity is not securely established.
- Use careful storage-layout and upgrade authorization controls for systems that rely on `delegatecall`.
- Treat approved target addresses as insufficient proof that the code at those addresses is still the reviewed code.

## EIP-6780 and Modern Ethereum

This example depends on the historical `SELFDESTRUCT` behavior that removed a contract's code and storage and reset its creation nonce.

After the Cancun-Deneb upgrade, EIP-6780 changed `SELFDESTRUCT`: in the general case, it transfers the contract's ETH balance but does not delete the contract's code or storage. The deletion behavior is retained only when the contract was created and self-destructed in the same transaction.

In this example, `Deployer` and `Proposal` are deployed in earlier transactions and destroyed later. Therefore, the original address-reuse attack flow cannot be reproduced as written on post-Cancun Ethereum mainnet. The code is a historical demonstration of the underlying address and `delegatecall` risks.

## Key Takeaways

- `CREATE` and `CREATE2` use different address-derivation inputs.
- Under historical `SELFDESTRUCT` semantics, resetting a creator's nonce could enable a different contract to be deployed at a previously used address.
- An approved address does not by itself guarantee that the code later executed at that address is the same code that was reviewed.
- `delegatecall` executes foreign code against the caller's storage, making target-code integrity and storage layout critical.
- EIP-6780 limits the historical exploit's applicability on modern Ethereum mainnet.

## Compiler

Solidity `^0.8.0`.
