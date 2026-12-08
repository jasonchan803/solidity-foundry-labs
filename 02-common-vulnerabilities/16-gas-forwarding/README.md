# 63/64 Gas Forwarding

## Overview

This example demonstrates how the EIP-150 gas-forwarding rule can affect a contract that calculates an ETH refund from the difference between two `gasleft()` readings.

Under EIP-150, a `CALL` cannot forward more than 63/64 of the gas available for forwarding after the relevant call costs. At least 1/64 is retained by the calling context. If a refund calculation treats the difference between the initial and remaining gas readings as the full amount of gas consumed, it can overestimate the amount that should be refunded.

The Solidity contract is a simplified demonstration: it sends the calculated `gasUsed` value as wei to a receiver. It does not implement actual transaction-fee reimbursement.

## Files

- `Vulnerable.sol` — Demonstrates the refund calculation based on two gas readings and includes the tutorial's proposed adjustment and a further mathematical analysis.

## Gas Variables

The comments use the following notation:

- `g0`: Gas recorded in contract A before calling contract B.
- `g*`: Gas available immediately before the external call to B for the EIP-150 forwarding calculation.
- `g1`: Gas observed by `gasleft()` inside B.

In the simplified model, B receives at most `63/64 * g*` gas. The difference between `g0` and `g1` therefore includes the 1/64 portion retained by the calling context, not just the gas consumed by the modeled execution.

## Vulnerability and Derivation

The simplified derivation in the source comments is:

```text
Actual gas consumed
= g0 - g* + 63/64 * g* - g1
= g0 - g1 - 1/64 * g*
```

A naive refund of:

```text
g0 - g1
```

overestimates the modeled gas consumption by `g*/64`.

The source then shows the tutorial's proposed adjustment:

```text
refund = g0 - g1 - g1/63
```

Since:

```text
g1 <= 63/64 * g*
g1/63 <= g*/64
```

the tutorial's formula is greater than or equal to the modeled actual gas consumption. It can therefore still over-refund.

## More Conservative Bound

Under the simplified assumptions that `g* <= g0`:

```text
g*/64 <= g0/64
```

Therefore:

```text
g0 - g1 - g*/64 >= g0 - g1 - g0/64
```

The expression:

```text
refund = g0 - g1 - g0/64
```

is a more conservative lower bound in this model. It avoids over-refunding due to the retained 1/64 portion, but may under-refund.

These equations are an analysis of the simplified example, not a general-purpose gas-accounting formula. Real calls have additional costs and details, including call overhead, memory expansion, value-transfer costs, and the exact point at which gas is measured.

## Important Implementation Notes

- `gasStart` is supplied as a function argument. The contract cannot assume it is accurate merely because the caller passed the authorization check. A real design would need to establish and protect the trusted measurement context.
- In `g()`, `gasUsed` is used as the `value` of the call to `receiver`. Its unit in that expression is wei, not gas.
- Actual transaction-fee reimbursement requires accounting for gas price as well as gas consumption. This example does not calculate a real fee refund.
- The authorization mapping restricts who can call `g()`, but it does not by itself validate the supplied `gasStart` value.

## Key Takeaways

- EIP-150 limits the amount of gas forwarded by an external call to at most 63/64 of the gas available for forwarding.
- A naive difference between two `gasleft()` readings can include gas retained by the caller.
- The tutorial's `g0 - g1 - g1/63` adjustment can still over-refund under the simplified derivation.
- `g0 - g1 - g0/64` is a more conservative lower bound under the stated assumptions, but may under-refund.
- Gas units and wei are different quantities; a real reimbursement mechanism must account for gas price and trusted measurements.

## Compiler

Solidity `^0.8.26`.
