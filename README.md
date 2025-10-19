# Green Prediction

A decentralized prediction market smart contract for carbon credit prices and climate events, built on the Stacks blockchain using Clarity.

## Overview

Green Prediction enables users to create and participate in prediction markets focused on environmental and climate-related outcomes. The platform supports two primary market types:

1. **Carbon Credit Price Markets** - Predict future prices of carbon credits with customizable thresholds and carbon types
2. **Climate Event Markets** - Predict the occurrence of specific climate events with defined thresholds and locations

The contract implements a parimutuel betting system where winners share the pool of losing bets proportionally to their stake.

## Features

- **Dual Market Types**: Support for both carbon price predictions and climate event predictions
- **Decentralized Resolution**: Market creators act as resolvers for their markets
- **Proportional Payouts**: Winners receive their stake plus a proportional share of losing stakes
- **Deadline Management**: Separate deadlines for betting and market resolution
- **Position Tracking**: Individual user positions tracked with yes/no stakes
- **Claim Protection**: One-time claim system prevents double-claiming winnings
- **Metadata Storage**: Extensible metadata for market-specific data (price targets, event thresholds, locations)
- **STX-Based Betting**: All bets are placed using STX tokens

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest
- **Token Standard**: STX native token
- **Testing Framework**: Vitest with Clarinet SDK

### Contract Architecture

The contract uses the following data structures:

- **Markets Map**: Stores core market information (creator, deadlines, stakes, resolution status)
- **Positions Map**: Tracks individual user stakes and claim status
- **Carbon Price Data Map**: Stores metadata for carbon price markets
- **Climate Event Data Map**: Stores metadata for climate event markets

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-found | Market not found |
| u102 | err-already-exists | Market already exists |
| u103 | err-market-closed | Market betting period has ended |
| u104 | err-market-resolved | Market already resolved |
| u105 | err-invalid-outcome | Invalid outcome value |
| u106 | err-insufficient-funds | Insufficient funds for bet |
| u107 | err-unauthorized | Caller not authorized |
| u108 | err-market-not-resolved | Market not yet resolved |
| u109 | err-already-claimed | Winnings already claimed |
| u110 | err-no-position | User has no position in market |
| u111 | err-invalid-deadline | Invalid deadline configuration |

## Installation

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) v2.0 or higher
- [Node.js](https://nodejs.org/) v18 or higher
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd green-prediction
```

2. Navigate to the contract directory:
```bash
cd green-prediction_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

5. Run tests with coverage and cost analysis:
```bash
npm run test:report
```

## Usage Examples

### Creating a Carbon Price Market

```clarity
(contract-call? .green-prediction create-carbon-price-market
  "Carbon Credit Price $50 by Q4 2024"
  "Will voluntary carbon credits reach $50 per ton by end of Q4 2024?"
  u1000  ;; deadline block height
  u1500  ;; resolution deadline block height
  u5000  ;; target price (with decimals)
  u2     ;; price decimals (e.g., 50.00)
  "VCS"  ;; carbon type (e.g., Verified Carbon Standard)
)
```

### Creating a Climate Event Market

```clarity
(contract-call? .green-prediction create-climate-event-market
  "Hurricane Category 5 in Atlantic 2024"
  "Will there be at least one Category 5 hurricane in the Atlantic in 2024?"
  u1000  ;; deadline block height
  u1500  ;; resolution deadline block height
  "Hurricane"     ;; event type
  "Atlantic"      ;; location
  u5              ;; threshold value (Category 5)
)
```

### Placing a Bet

```clarity
;; Bet 1000 microSTX on YES outcome for market ID 1
(contract-call? .green-prediction place-bet
  u1     ;; market-id
  true   ;; outcome (true = YES, false = NO)
  u1000  ;; amount in microSTX
)
```

### Resolving a Market

```clarity
;; Resolve market ID 1 with YES outcome (only resolver can call)
(contract-call? .green-prediction resolve-market
  u1     ;; market-id
  true   ;; outcome (true = YES, false = NO)
)
```

### Claiming Winnings

```clarity
;; Claim winnings from market ID 1
(contract-call? .green-prediction claim-winnings
  u1  ;; market-id
)
```

### Querying Market Information

```clarity
;; Get market details
(contract-call? .green-prediction get-market u1)

;; Get carbon price market metadata
(contract-call? .green-prediction get-carbon-price-data u1)

;; Get climate event market metadata
(contract-call? .green-prediction get-climate-event-data u1)

;; Get user position
(contract-call? .green-prediction get-position u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get potential winnings (assuming YES outcome)
(contract-call? .green-prediction get-potential-winnings u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM true)
```

## Contract Functions Documentation

### Public Functions

#### create-carbon-price-market
Creates a new prediction market for carbon credit prices.

**Parameters:**
- `title` (string-ascii 200): Market title
- `description` (string-ascii 500): Market description
- `deadline` (uint): Block height when betting closes
- `resolution-deadline` (uint): Block height deadline for resolution
- `target-price` (uint): Target carbon credit price
- `price-decimals` (uint): Number of decimal places for price
- `carbon-type` (string-ascii 50): Type of carbon credit (e.g., "VCS", "GS")

**Returns:** `(response uint uint)` - Market ID on success

#### create-climate-event-market
Creates a new prediction market for climate events.

**Parameters:**
- `title` (string-ascii 200): Market title
- `description` (string-ascii 500): Market description
- `deadline` (uint): Block height when betting closes
- `resolution-deadline` (uint): Block height deadline for resolution
- `event-type` (string-ascii 100): Type of climate event
- `location` (string-ascii 100): Geographic location
- `threshold-value` (uint): Threshold or intensity value

**Returns:** `(response uint uint)` - Market ID on success

#### place-bet
Places a bet on a market outcome.

**Parameters:**
- `market-id` (uint): ID of the market
- `outcome` (bool): true for YES, false for NO
- `amount` (uint): Amount to bet in microSTX

**Returns:** `(response bool uint)`

**Requirements:**
- Market must not be closed or resolved
- Amount must be greater than 0
- User must have sufficient STX balance

#### resolve-market
Resolves a market with the actual outcome (only callable by market resolver).

**Parameters:**
- `market-id` (uint): ID of the market to resolve
- `outcome` (bool): Actual outcome (true = YES, false = NO)

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be the market resolver
- Market deadline must have passed
- Market must not already be resolved

#### claim-winnings
Claims winnings from a resolved market.

**Parameters:**
- `market-id` (uint): ID of the market

**Returns:** `(response uint uint)` - Payout amount on success

**Requirements:**
- Market must be resolved
- User must have a winning position
- User must not have already claimed

### Read-Only Functions

#### get-market
Retrieves market details.

**Parameters:**
- `market-id` (uint): ID of the market

**Returns:** Market data or none

#### get-carbon-price-data
Retrieves carbon price market metadata.

**Parameters:**
- `market-id` (uint): ID of the market

**Returns:** Carbon price data or none

#### get-climate-event-data
Retrieves climate event market metadata.

**Parameters:**
- `market-id` (uint): ID of the market

**Returns:** Climate event data or none

#### get-position
Retrieves a user's position in a market.

**Parameters:**
- `market-id` (uint): ID of the market
- `user` (principal): User's principal address

**Returns:** Position data or none

#### get-market-nonce
Retrieves the current market counter.

**Returns:** Current market nonce value

#### get-potential-winnings
Calculates potential winnings for a user given an assumed outcome.

**Parameters:**
- `market-id` (uint): ID of the market
- `user` (principal): User's principal address
- `assumed-outcome` (bool): Assumed outcome to calculate for

**Returns:** `(response uint uint)` - Potential payout amount

## Deployment Guide

### Testnet Deployment

1. Configure your Testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet integrate --network testnet
```

3. Verify deployment:
```bash
clarinet console --network testnet
```

### Mainnet Deployment

1. Configure your Mainnet settings in `settings/Mainnet.toml`

2. Ensure thorough testing on Testnet before Mainnet deployment

3. Deploy to Mainnet:
```bash
clarinet integrate --network mainnet
```

4. Verify the contract deployment on a Stacks explorer

### Post-Deployment Checklist

- [ ] Verify contract is deployed at expected address
- [ ] Test market creation functionality
- [ ] Test betting functionality with small amounts
- [ ] Test market resolution
- [ ] Test winnings claim
- [ ] Monitor initial markets for any issues
- [ ] Document contract address for users

## Security Notes

### Auditing Status

This contract has not undergone a professional security audit. Use at your own risk.

### Known Considerations

1. **Resolver Trust**: Market resolvers have complete authority to determine outcomes. Users should trust the resolver before participating.

2. **Deadline Validation**: The contract validates that resolution-deadline > deadline > current-block-height, but does not enforce reasonable time windows.

3. **No Dispute Mechanism**: Once resolved, market outcomes cannot be disputed or changed.

4. **STX Lock-up**: Funds are locked in the contract until market resolution and claim. Ensure markets have reasonable deadlines.

5. **Rounding**: Payout calculations use integer division, which may result in minor rounding in favor of the contract.

6. **No Market Cancellation**: Markets cannot be cancelled once created, even if no bets are placed.

7. **Resolver Centralization**: Each market has a single resolver (the creator), creating a centralization point.

### Best Practices for Users

- **Research Markets**: Understand the market question and resolution criteria before betting
- **Trust the Resolver**: Only participate in markets with trusted resolvers
- **Check Deadlines**: Ensure deadlines are reasonable and align with the market question
- **Start Small**: Test with small amounts before making larger bets
- **Verify Market Type**: Confirm you're viewing the correct market metadata
- **Monitor Resolution**: Check market status after the deadline passes

### Best Practices for Market Creators

- **Clear Questions**: Create unambiguous market questions
- **Specific Resolution Criteria**: Define objective resolution criteria
- **Reasonable Deadlines**: Set appropriate betting and resolution deadlines
- **Reliable Resolution**: Resolve markets promptly after the deadline
- **Accurate Outcomes**: Ensure outcome determination is based on verifiable data
- **Transparent Sources**: Document data sources used for resolution

## Development

### Running Tests

```bash
# Run all tests
npm test

# Run tests with coverage and cost analysis
npm run test:report

# Watch mode (auto-run tests on file changes)
npm run test:watch
```

### Project Structure

```
green-prediction/
├── README.md
└── green-prediction_contract/
    ├── Clarinet.toml              # Clarinet project configuration
    ├── contracts/
    │   └── green-prediction.clar  # Main smart contract
    ├── settings/
    │   ├── Devnet.toml           # Devnet configuration
    │   ├── Testnet.toml          # Testnet configuration
    │   └── Mainnet.toml          # Mainnet configuration
    ├── tests/
    │   └── green-prediction.test.ts  # Contract tests
    └── package.json              # Node.js dependencies
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

Please refer to the LICENSE file in the repository for licensing information.

## Resources

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://docs.hiro.so/clarinet)
- [Stacks Explorer](https://explorer.stacks.co/)

## Contact

For questions, issues, or contributions, please open an issue in the repository.
