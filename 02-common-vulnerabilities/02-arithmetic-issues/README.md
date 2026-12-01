# Arithmetic Overflow and Underflow

## Overview

An integer overflow or underflow occurs when an arithmetic operation produces a value outside the range representable by the integer type. In older Solidity versions, this could cause the result to wrap around.

This example uses a time-lock contract (`TimeLock`) to demonstrate an integer overflow vulnerability in older Solidity versions. Users can increase their own lock time, but in Solidity 0.7.6, arithmetic overflow does not automatically revert. An attacker can make the lock time wrap around to a much smaller value and bypass the waiting period.

## Files

- `Vulnerable.sol`: The vulnerable `TimeLock` contract, compiled with Solidity `^0.7.6`.
- `Attack.sol`: Calculates the increment needed to make `lockTime` overflow and wrap around.
- `Fixed.sol`: Uses Solidity `^0.8.26` and its default arithmetic overflow checks to prevent the wraparound.

## Vulnerability

The `increaseLockTime()` function directly adds a user-supplied value:

```solidity
lockTime[msg.sender] += _secondsToIncrease;
```

In Solidity 0.7.6, `uint256` arithmetic wraps modulo (2^{256}). The attack contract exploits this behavior to make the lock time wrap around to a small value (zero in this example), allowing the subsequent time check to pass without waiting for the full one-week lock period.

## Attack Flow

1. Deploy the `TimeLock` contract compiled with Solidity 0.7.6.
2. Deploy `Attack` and pass it the `TimeLock` address.
3. Call `Attack.attack()` and send ETH.
4. The attack contract first calls `deposit()`, creating a balance and a one-week lock time for itself.
5. It calculates the increment that causes `lockTime` to wrap around, then calls `increaseLockTime()`.
6. It calls `withdraw()`. Because the lock time has wrapped to a sufficiently small value, the time check passes and the funds can be withdrawn.

This attack calculation relies on the default unchecked arithmetic behavior in Solidity 0.7.6. It should not be expected to work unchanged with Solidity 0.8.x.

## Mitigation

`Fixed.sol` uses Solidity `^0.8.26`. Starting with Solidity 0.8.0, ordinary integer arithmetic is checked for overflow and underflow by default. An overflowing operation reverts, preventing this example's wraparound attack from completing as intended.

Keep in mind:

- An `unchecked` block explicitly disables overflow and underflow checks for operations inside that block.
- Using Solidity 0.8.x does not make all arithmetic or business logic automatically safe. Precision loss, division rounding, boundary conditions, and unit conversions still need to be reviewed.
- Time-lock logic should also be checked for timestamp comparison boundaries, access control over updates, and other business rules.

## Key Takeaways

- Confirm the Solidity compiler version and the arithmetic semantics it enables.
- Review additions, subtractions, multiplications, and type conversions that involve user-controlled input.
- For intentional use of `unchecked`, prove that the input range and boundary conditions are safe.
- Compiler upgrades prevent legacy integer wraparound by default, but they do not replace a complete review of business logic.

## Compiler

- `Vulnerable.sol` and `Attack.sol`: Solidity `^0.7.6`
- `Fixed.sol`: Solidity `^0.8.26`

Because the files use different pragma versions, compile them separately with compatible compiler versions.
