# Untrusted Contracts

## Overview

This example demonstrates the risks of interacting with an external address that is assumed to be a trusted contract.

In Solidity, an address can be explicitly converted to a contract type. This conversion does not prove that the address contains the expected implementation or that its behavior is safe.

The example uses `Foo`, which stores a `Bar` contract reference and calls `bar.log()`. An attacker can deploy a different contract, `Mal`, that exposes the same function selector but performs different behavior. If `Foo` is constructed with the malicious address cast to the `Bar` type, the call reaches `Mal.log()`.

## Files

- `Vulnerable.sol`: Defines `Foo`, the expected `Bar` contract, and the malicious `Mal` contract in one source file for demonstration.

## Vulnerability

The `Foo` contract accepts a contract-typed parameter and stores it:

```solidity
contract Foo {
    Bar public bar;

    constructor(Bar _bar) {
        bar = _bar;
    }

    function callBar() public {
        bar.log();
    }
}
```

The type declaration tells the compiler which interface to use when generating the call. It does not establish that the address points to the genuine `Bar` implementation.

An address for `Mal` can be explicitly converted to the `Bar` type when constructing `Foo`. Since `Mal` implements a function with the same `log()` selector, the external call executes `Mal.log()` rather than the expected `Bar.log()`.

In this example, `Bar.log()` emits `Bar was called`, while `Mal.log()` emits `Mal was called`. The different event makes the substituted implementation visible.

## Attack Flow

1. Eve deploys the malicious `Mal` contract.
2. Eve converts the address of `Mal` to the `Bar` contract type and passes it to the `Foo` constructor.
3. Alice reviews the visible `Foo` and `Bar` code and assumes that `callBar()` will call the trusted `Bar` implementation.
4. Alice calls `Foo.callBar()`.
5. The call is made to the address stored in `Foo.bar`, which is actually the address of `Mal`.
6. `Mal.log()` executes and emits `Mal was called`.

The important point is that the contract type used in the source code does not authenticate the code deployed at the target address.

## Mitigation

- Use trusted deployment sources and verify external contract addresses before interacting with them.
- Maintain an allowlist of approved contract addresses where appropriate.
- Review and verify the implementation at the target address, including any proxy and upgrade mechanisms.
- Avoid accepting arbitrary contract addresses from untrusted users when the protocol relies on specific behavior.
- Do not assume that a variable declared as a particular contract type necessarily points to a trusted implementation.

The source example also illustrates deploying a known contract directly inside a constructor:

```solidity
Bar public bar;

constructor() {
    bar = new Bar();
}
```

This removes the arbitrary external contract address from the constructor input in this simplified example. It is not a universal solution: the correct design depends on whether the application needs a separately deployed dependency, an upgradeable contract, or a shared external service.

## Key Takeaways

- A contract-type conversion is not a security or authenticity check.
- External calls execute code at the address stored in the contract reference.
- A malicious contract can imitate the expected function interface while implementing different behavior.
- Verify the source, deployment, address, and trust assumptions of external dependencies before relying on them.

## Compiler

- Solidity: `^0.8.26`
