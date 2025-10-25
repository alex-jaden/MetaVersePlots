# MetaVersePlots

A Clarity smart contract for managing virtual land parcels in metaverse gaming worlds where location determines in-game advantages and resource generation rates.

## Overview

MetaVersePlots enables users to purchase, own, and manage virtual land parcels on a coordinate-based grid system. Each plot's location determines its unique characteristics including resource type, generation rate, strategic advantage multiplier, and purchase price. The contract implements a location-based economy where central plots command premium prices and strategic advantages, while edge plots offer superior resource generation rates.

## Features

### Location-Based Pricing
- Dynamic pricing system based on proximity to the metaverse center (coordinates 5000, 5000)
- Central plots (within 100 units): 5x base price multiplier
- Near-center plots (within 500 units): 3x base price multiplier
- Moderate distance plots (within 1000 units): 2x base price multiplier
- Edge plots: 1x base price multiplier

### Resource Generation System
- Four distinct resource types distributed by quadrant:
  - Northeast: Crystals
  - Northwest: Minerals
  - Southeast: Energy
  - Southwest: Essence
- Automated resource accumulation based on block height
- Location-based generation rates:
  - Edge plots (4000+ units from center): 30 resources per block
  - Outer plots (2000+ units from center): 20 resources per block
  - Central plots: 10 resources per block

### Strategic Advantages
- Center plots (within 100 units): 1.5x advantage multiplier
- Near-center plots (within 500 units): 1.25x advantage multiplier
- Other plots: 1x advantage multiplier

### Plot Management
- Purchase plots at any valid coordinate within the 10,000 x 10,000 grid
- Claim accumulated resources from owned plots
- Transfer plot ownership to other principals
- Preview plot attributes before purchase

### Administrative Controls
- Adjustable base plot pricing
- Fund withdrawal mechanism for contract owner
- Total plots sold tracking

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3.0
- **Contract Version**: 1.0.0
- **Grid Size**: 10,000 x 10,000 coordinates
- **Base Price**: 1,000,000 microSTX (1 STX)
- **Maximum Plots Per User**: 100

### Data Structures

**Plots Map**
```clarity
{ x: uint, y: uint } => {
  owner: principal,
  purchase-price: uint,
  resource-type: (string-ascii 20),
  resource-rate: uint,
  advantage-multiplier: uint,
  last-claimed: uint
}
```

**Plot Resources Map**
```clarity
{ x: uint, y: uint } => {
  accumulated: uint
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MetaVersePlots
```

2. Navigate to the contract directory:
```bash
cd MetaVersePlots_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify installation with Clarinet:
```bash
clarinet check
```

5. Run tests:
```bash
npm test
```

## Usage Examples

### Preview Plot Information

Before purchasing, preview a plot's attributes:

```clarity
(contract-call? .MetaVersePlots preview-plot u5000 u5000)
;; Returns: { price: uint, resource-type: string, resource-rate: uint, advantage-multiplier: uint }
```

### Purchase a Plot

Buy a plot at specific coordinates:

```clarity
(contract-call? .MetaVersePlots buy-plot u5100 u5100)
;; Returns: (ok { price: uint, resource-type: string, resource-rate: uint, advantage-multiplier: uint })
```

### Claim Resources

Claim accumulated resources from your plot:

```clarity
(contract-call? .MetaVersePlots claim-resources u5100 u5100)
;; Returns: (ok uint) - Total resources claimed
```

### Check Plot Resources

View pending resources without claiming:

```clarity
(contract-call? .MetaVersePlots get-plot-resources u5100 u5100)
;; Returns: (ok uint) - Total accumulated resources
```

### Transfer Plot Ownership

Transfer your plot to another user:

```clarity
(contract-call? .MetaVersePlots transfer-plot u5100 u5100 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: (ok true)
```

### Get Plot Information

Retrieve complete plot data:

```clarity
(contract-call? .MetaVersePlots get-plot-info u5100 u5100)
;; Returns: (some { owner: principal, purchase-price: uint, ... })
```

## Contract Functions Documentation

### Public Functions

#### `buy-plot`
```clarity
(define-public (buy-plot (x uint) (y uint)))
```
Purchase a plot at the specified coordinates.

**Parameters:**
- `x` - X coordinate (0 to 10,000)
- `y` - Y coordinate (0 to 10,000)

**Returns:** `(ok { price: uint, resource-type: string, resource-rate: uint, advantage-multiplier: uint })`

**Errors:**
- `err-invalid-coordinates (u105)` - Coordinates exceed maximum bounds
- `err-already-owned (u102)` - Plot already purchased
- `err-insufficient-funds (u103)` - Insufficient STX balance

#### `claim-resources`
```clarity
(define-public (claim-resources (x uint) (y uint)))
```
Claim all accumulated resources from a plot.

**Parameters:**
- `x` - X coordinate of the plot
- `y` - Y coordinate of the plot

**Returns:** `(ok uint)` - Total resources claimed

**Errors:**
- `err-not-found (u101)` - Plot does not exist
- `err-not-owner (u104)` - Caller is not the plot owner

#### `transfer-plot`
```clarity
(define-public (transfer-plot (x uint) (y uint) (new-owner principal)))
```
Transfer plot ownership to another principal.

**Parameters:**
- `x` - X coordinate of the plot
- `y` - Y coordinate of the plot
- `new-owner` - Principal address of the new owner

**Returns:** `(ok true)`

**Errors:**
- `err-not-found (u101)` - Plot does not exist
- `err-not-owner (u104)` - Caller is not the plot owner

#### `set-base-price` (Owner Only)
```clarity
(define-public (set-base-price (new-price uint)))
```
Update the base plot price.

**Parameters:**
- `new-price` - New base price in microSTX

**Returns:** `(ok true)`

**Errors:**
- `err-owner-only (u100)` - Caller is not the contract owner
- `err-invalid-price (u106)` - Price must be greater than zero

#### `withdraw-funds` (Owner Only)
```clarity
(define-public (withdraw-funds (amount uint)))
```
Withdraw STX from the contract balance.

**Parameters:**
- `amount` - Amount to withdraw in microSTX

**Returns:** `(ok true)`

**Errors:**
- `err-owner-only (u100)` - Caller is not the contract owner

### Read-Only Functions

#### `get-plot-info`
```clarity
(define-read-only (get-plot-info (x uint) (y uint)))
```
Retrieve complete information about a plot.

**Returns:** `(some { owner: principal, purchase-price: uint, resource-type: string, resource-rate: uint, advantage-multiplier: uint, last-claimed: uint })` or `none`

#### `get-plot-resources`
```clarity
(define-read-only (get-plot-resources (x uint) (y uint)))
```
Get total accumulated resources including pending generation.

**Returns:** `(ok uint)` or error

#### `get-plot-price`
```clarity
(define-read-only (get-plot-price (x uint) (y uint)))
```
Calculate the purchase price for a plot.

**Returns:** `(ok uint)`

#### `preview-plot`
```clarity
(define-read-only (preview-plot (x uint) (y uint)))
```
Preview all attributes of a plot before purchase.

**Returns:** `(ok { price: uint, resource-type: string, resource-rate: uint, advantage-multiplier: uint })`

#### `is-plot-owned`
```clarity
(define-read-only (is-plot-owned (x uint) (y uint)))
```
Check if a plot has been purchased.

**Returns:** `true` or `false`

#### `get-total-plots-sold`
```clarity
(define-read-only (get-total-plots-sold))
```
Get the total number of plots sold.

**Returns:** `(ok uint)`

#### `get-base-price`
```clarity
(define-read-only (get-base-price))
```
Get the current base plot price.

**Returns:** `(ok uint)`

#### `get-contract-balance`
```clarity
(define-read-only (get-contract-balance))
```
Get the contract's STX balance.

**Returns:** `(ok uint)`

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract in console:
```clarity
::deploy_contract MetaVersePlots contracts/MetaVersePlots.clar
```

3. Test contract functions:
```clarity
(contract-call? .MetaVersePlots preview-plot u5000 u5000)
```

### Testnet Deployment

1. Configure deployment settings in `Clarinet.toml`

2. Generate deployment plan:
```bash
clarinet deployment generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployment apply --testnet
```

### Mainnet Deployment

1. Audit contract thoroughly

2. Generate mainnet deployment plan:
```bash
clarinet deployment generate --mainnet
```

3. Review deployment configuration

4. Deploy to mainnet:
```bash
clarinet deployment apply --mainnet
```

## Security Notes

### Implemented Security Features

1. **Ownership Verification**: All state-changing operations verify caller permissions
2. **Coordinate Validation**: Maximum coordinate bounds prevent overflow
3. **Double-Purchase Prevention**: Plots cannot be purchased twice
4. **Owner-Only Functions**: Critical administrative functions restricted to contract owner
5. **Price Validation**: Base price must be greater than zero
6. **Safe Math Operations**: All arithmetic operations use Clarity's safe math

### Potential Considerations

1. **Resource Claiming**: Resources accumulate over time based on block height. Consider claiming regularly to avoid large accumulations.

2. **Plot Transfer**: No built-in marketplace or payment mechanism for secondary sales. Transfers are free and trust-based.

3. **Price Volatility**: Base price adjustments affect new purchases only, not existing plots.

4. **Block Height Dependency**: Resource generation relies on Stacks block height. Network delays may affect generation timing.

5. **Grid Scalability**: Current grid supports 100 million plots (10,000 x 10,000). Consider future expansion needs.

### Best Practices

- Always preview plot information before purchase to understand costs and benefits
- Claim resources periodically to avoid loss of accumulated resources during ownership transfers
- Verify coordinates are within valid range (0 to 10,000) before transactions
- Monitor base price changes if planning multiple purchases
- Keep track of owned plot coordinates for resource claiming

### Audit Recommendations

Before mainnet deployment:
- Conduct comprehensive security audit by qualified Clarity auditors
- Perform extensive testing with edge cases
- Simulate high-volume transactions
- Review all mathematical calculations for potential overflow/underflow
- Test ownership transfer scenarios
- Validate resource accumulation calculations across long time periods

## License

This project is provided as-is for educational and commercial purposes.

## Support

For issues, questions, or contributions, please open an issue in the project repository.

## Version History

- **1.0.0** - Initial release with core functionality:
  - Plot purchasing system
  - Location-based pricing and attributes
  - Resource generation and claiming
  - Plot ownership transfers
  - Administrative functions
