# Signature Replay

## Overview

This example demonstrates a signature replay vulnerability in a multisignature wallet.

The wallet accepts two off-chain signatures to authorize an ETH transfer. In the vulnerable implementation, the signed message only contains the recipient address and transfer amount. After a valid signature pair is submitted once, the same signatures can be submitted again to execute the same transfer repeatedly, as long as the wallet has enough ETH.

## Files

- `Vulnerable.sol` — Multisig wallet that verifies signatures but does not record whether an authorized transaction has already been executed.
- `Fixed.sol` — Adds the wallet contract address and a transaction identifier to the signed hash, and records executed transaction hashes.
- `ECDSA.sol` — ECDSA signature recovery helpers adapted from OpenZeppelin Contracts v4.5.0.

## Vulnerability

In `Vulnerable.sol`, `getTxHash()` computes the message hash from:

- Recipient address (`_to`)
- Transfer amount (`_amount`)

The wallet then applies the Ethereum signed-message prefix and recovers the signer addresses from the supplied signatures.

However, the contract does not record that a particular signed transaction has already been executed. The same signatures therefore remain valid for the same recipient and amount and can authorize repeated transfers.

## Attack Flow

1. The two owners sign a message authorizing a transfer to a recipient for a specified amount.
2. A caller submits the recipient, amount, and both signatures to `transfer()`.
3. The wallet verifies that the recovered signers match the two owners and transfers the ETH.
4. The caller submits the exact same parameters and signatures again.
5. Because the wallet has no replay-protection state, the signatures can be accepted again.

The caller does not need to be one of the owners. The signatures themselves provide the authorization.

## Mitigation

The example in `Fixed.sol` adds:

- The wallet's own address (`address(this)`) to the signed transaction hash, so the hash is bound to this wallet instance.
- A `nonce` parameter, so different authorized transactions can have different hashes.
- An `executed` mapping, which marks a transaction hash as executed before making the external ETH transfer.

The mapping prevents the exact same transaction hash from being executed again. If the external transfer fails, the transaction reverts and the state update is rolled back.

## Further Considerations

The current fix is a demonstration of replay protection, not a complete production multisig design.

- The hash does not include `block.chainid`. If the same wallet address and transaction data exist on another chain or fork, a signature may be replayable there.
- The nonce is not required to increase sequentially. The mapping prevents reuse of an identical transaction hash, but does not enforce an ordered transaction sequence.
- A more standardized design can use EIP-712 typed structured data, binding the signature to the chain ID, verifying contract, and transaction fields.
- Production implementations should also carefully validate signer uniqueness, owner configuration, and signature handling.

## Key Takeaways

- A valid signature proves authorization of a message; it does not automatically make that authorization single-use.
- Signed messages should be bound to the intended contract and chain.
- Track executed messages or use a well-designed nonce scheme to prevent replay.
- EIP-712 provides a standardized way to domain-separate structured signatures.

## Compiler

Solidity `^0.8.19`.
