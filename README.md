## Overview

The Local Market Price Index contract maintains a decentralized registry of market prices for goods sold in local markets. It tracks price submissions from verified data collectors, calculates weighted averages, and provides historical price data for analysis and decision-making.

## Core Features

### Price Data Collection
- Submit price reports for specific goods at market locations
- Track multiple price submissions per day for accuracy
- Record timestamp, location, and collector information
- Support for quantity-based pricing (per kg, per liter, etc.)

### Data Provider Management
- Register and verify authorized price collectors
- Track collector reputation based on submission history
- Enable/disable collectors based on performance
- Assign collectors to specific market regions

### Price Index Calculation
- Calculate daily average prices for each good
- Compute weighted averages based on submission volume
- Track price trends over time
- Generate market-wide price indices

### Data Verification
- Multi-collector validation for price accuracy
- Flag outlier submissions for review
- Track price variance and volatility
- Historical comparison for anomaly detection

### Query Functions
- Retrieve current prices for specific goods
- Access historical price data
- Compare prices across different markets
- Generate price trend reports

## Smart Contract Structure

The contract manages:
- Market goods catalog with unique identifiers
- Registered data collectors with verification status
- Price submissions with full metadata
- Daily price aggregates and indices
- Market location registry
- Collector performance metrics

## Use Cases

- Agricultural market price tracking
- Consumer price index (CPI) compilation
- Market transparency for buyers and sellers
- Economic research and analysis
- Price volatility monitoring
- Supply chain cost tracking

## Technical Details

Built with Clarity smart contract language for the Stacks blockchain. The contract ensures data integrity through blockchain immutability while providing flexible query capabilities for various stakeholders including government agencies, researchers, traders, and consumers.

## Project Structure

```
local-market-price-index/
├── contracts/
│   └── price-index.clar
├── tests/
├── settings/
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
cd local-market-price-index
clarinet check
```

### Testing

```bash
clarinet test
```

## Contract Deployment

Follow standard Clarinet deployment procedures for your target network (testnet/mainnet).

## License

MIT
