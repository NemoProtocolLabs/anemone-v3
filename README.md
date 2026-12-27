# Anemone V3 · Multi-Strategy CD（多策略存单）

v3.0.0-alpha.1 · Allocation prototype

A single CD can have several strategy allocations. The prototype computes amounts in MIST for a fixed set of routes. It has no deposit, transfer, swap or redemption entry point. It cannot accept user funds.

## Example allocation

| Illustrative route | Initial weight | Allocation from 100 SUI |
| --- | ---: | ---: |
| Scallop lending | 6,000 bps | 60 SUI |
| Cetus liquidity | 4,000 bps | 40 SUI |

These weights are test inputs. Neither protocol is integrated. The Cetus amount is a budget before any swap, pool fees or slippage. No specific token pair or price range is assumed.

## Fixed rules

- One original UpgradeCap seals one immutable Policy. Different weights require a new deployment.
- The policy contains two to eight distinct nonzero route identifiers, positive weights summing to 10,000 basis points and a minimum input per route.
- The planner uses integer arithmetic. Rounding residuals go to the largest weight, with the first route winning ties. A below-minimum allocation rejects the entire quote.
- Weights apply at entry. Market values can drift. No automatic rebalancing is implemented.

## Before any live integration

Bind route IDs to verified external pools and approved adapters. Keep each CD's receipts together under its owner's position. Define single-charge fees, loss accounting, range selection, swap limits, valuation and withdrawal rules for every asset. Test rollback on partial execution and illiquid exits. Require independent review before handling funds.

## Local verification

Run with Sui CLI 1.78.1 in this repository.

```sh
sui move build
sui move test
```

## License

[MIT License](LICENSE) · Copyright (c) 2026 NemoProtocolLabs
