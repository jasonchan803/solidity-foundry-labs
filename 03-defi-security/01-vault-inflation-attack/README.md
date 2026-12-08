# Vault Inflation Attack

## Overview

This example demonstrates a vault share-inflation attack. The vault calculates shares using its current ERC-20 token balance:

```solidity
shares = (amount * totalSupply) / balance;
```

Because `totalAssets` is derived directly from the token balance, a direct token donation increases the vault's assets without increasing its share supply. This changes the exchange rate and can cause a later depositor to receive zero shares due to integer division rounding down.

## Contracts

- `Vulnerable.sol`
  - `Token`: a minimal ERC-20 token used for the demonstration. Its unrestricted `mint` function is for testing only and is not suitable for production.
  - `Vault`: accepts token deposits, issues shares, and allows users to redeem shares for the underlying token.
  - The vault uses the token balance held by the contract as its asset accounting source.

## Attack Flow

Assume the token has 18 decimals.

1. The first depositor (the attacker) deposits **1 smallest token unit**. Since the vault has no shares yet, the vault issues 1 share. The vault now holds 1 asset unit and has 1 share outstanding.
2. The attacker directly transfers `100 * 1e18` tokens to the vault. This donation increases the vault's token balance but does not mint any shares. The vault now holds `100 * 1e18 + 1` units while the share supply remains 1.
3. A victim deposits `100 * 1e18` tokens. The vault calculates the shares using the pre-transfer balance:

   ```solidity
   shares = (amount * totalSupply) / balance;
   shares = (100 * 1e18 * 1) / (100 * 1e18 + 1);
   shares = 0;
   ```

   Solidity integer division rounds down, so the victim receives zero shares. The victim's tokens are still transferred into the vault, increasing its balance to `200 * 1e18 + 1`.
4. The attacker redeems the single share and receives the vault's entire remaining asset balance, `200 * 1e18 + 1` units. The victim has no shares to redeem and loses the deposited amount.

The example relies on the first depositor being able to make the initial share supply extremely small and then donate assets to manipulate the exchange rate.

## Root Cause

The vault uses its live ERC-20 balance as `totalAssets`. Direct transfers to the vault therefore affect the share price even though they do not affect `totalSupply`.

The deposit function also lacks a minimum-share or zero-share check. A deposit that rounds down to zero is still accepted and the underlying tokens are transferred.

## Mitigation Considerations

1. **Internal asset accounting**  
   Track recognized deposits in internal accounting rather than automatically treating every direct token transfer as managed assets. This prevents unsolicited donations from immediately changing the accounting exchange rate. The design must also consider rebasing tokens, fee-on-transfer tokens, and other non-standard asset behavior.

2. **Minimum shares / slippage protection**  
   Let depositors specify a minimum acceptable share amount and revert if the calculated shares are below it. This protects an individual depositor from an unexpectedly poor exchange rate, but does not by itself eliminate the initial-deposit donation attack.

3. **Dead or locked shares**  
   Lock a portion of the initial shares so that the first depositor cannot redeem the entire vault ownership. This raises the cost of the attack and can reduce its effectiveness, but is a mitigation rather than a universal fix.

4. **Decimal offset and virtual assets/shares**  
   ERC-4626 implementations such as OpenZeppelin's use virtual assets and shares together with a decimal offset to reduce the impact of rounding and donation-based manipulation. This is more than simply increasing numerical precision; it changes the conversion calculations and should be implemented using a well-reviewed design.

These techniques have different security properties and may be combined. Internal accounting can prevent direct donations from changing the vault's recognized asset total, while slippage checks and share-locking mechanisms provide additional protections. No mitigation should be treated as a substitute for checking that deposits cannot silently mint zero shares.

## Key Takeaways

- A vault's token balance can be changed by direct transfers that bypass its deposit function.
- If share pricing uses that balance, donations can manipulate the exchange rate.
- Integer division rounds down, and a valid token deposit can therefore mint zero shares unless the contract checks for it.
- A minimum-share parameter protects depositors against unfavorable execution; it is not, by itself, a complete defense against the inflation attack.
- Asset accounting and share-conversion logic must be designed together.

## Disclaimer

This is a deliberately vulnerable educational example. The unrestricted mint function and simplified vault implementation are for demonstration purposes only and are not production-ready.
