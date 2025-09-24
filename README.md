# Network Congestion Insurance System

A parametric insurance platform built on Stacks blockchain that provides automated coverage for excessive blockchain transaction costs caused by network congestion.

## Overview

The Network Congestion Insurance System offers protection against unpredictable transaction fee spikes by monitoring blockchain network congestion and gas price fluctuations. When network conditions cause transaction costs to exceed predefined thresholds, the system automatically triggers payouts to policyholders.

## Key Features

### 🔍 **Real-time Network Monitoring**
- Continuous blockchain network congestion tracking
- Transaction throughput analysis
- Network performance metrics collection

### 💰 **Dynamic Gas Price Tracking**
- Real-time gas price monitoring
- Historical price trend analysis
- Volatility detection and alerts

### 🛡️ **Automated Insurance Payouts**
- Parametric triggers based on network conditions
- Instant claim processing when thresholds are exceeded
- Transparent payout calculations

## System Architecture

The system consists of three core smart contracts:

### 1. Network Congestion Oracle (`network-congestion-oracle.clar`)
- Monitors blockchain network congestion levels
- Tracks transaction throughput and confirmation times
- Provides congestion metrics for insurance triggers

**Key Functions:**
- Network status monitoring
- Congestion threshold management
- Performance metrics calculation

### 2. Gas Price Tracker (`gas-price-tracker.clar`)
- Tracks gas price fluctuations across different transaction types
- Maintains historical pricing data
- Calculates price volatility indicators

**Key Functions:**
- Gas price data collection and storage
- Price trend analysis
- Volatility measurement

### 3. High Fee Claims (`high-fee-claims.clar`)
- Processes insurance claims when fee thresholds are exceeded
- Manages policyholder coverage and payouts
- Validates claims against oracle data

**Key Functions:**
- Policy management
- Automated claim processing
- Payout distribution

## How It Works

1. **Policy Creation**: Users purchase insurance policies specifying coverage amounts and trigger thresholds
2. **Continuous Monitoring**: Oracle contracts monitor network conditions and gas prices
3. **Trigger Detection**: When network congestion causes fees to exceed policy thresholds, triggers are activated
4. **Automatic Payout**: Claims are processed instantly with payouts sent to policyholders
5. **Transparent Operations**: All operations are recorded on-chain for full transparency

## Use Cases

- **DeFi Protocols**: Protection against failed transactions due to gas price spikes
- **NFT Traders**: Insurance for time-sensitive minting and trading activities  
- **Enterprise Applications**: Cost predictability for business-critical blockchain operations
- **Individual Users**: Protection against unexpected transaction costs

## Technical Implementation

Built using:
- **Clarity Smart Contracts**: Core insurance logic and data management
- **Stacks Blockchain**: Secure, Bitcoin-anchored execution environment
- **Parametric Insurance Model**: Transparent, automated claim processing

## Benefits

- **Instant Payouts**: No manual claim processing or delays
- **Transparent Triggers**: Clear, verifiable conditions for payouts
- **Cost Predictable**: Protection against unpredictable fee spikes
- **Decentralized**: No central authority controls payouts
- **Bitcoin Security**: Leverages Bitcoin's security through Stacks

## Getting Started

### Prerequisites
- Clarinet development environment
- Stacks wallet for testing
- Basic understanding of Clarity smart contracts

### Installation
```bash
git clone https://github.com/isadatti35-sketch/Network-Congestion-Insurance-System
cd Network-Congestion-Insurance-System
clarinet check
```

### Testing
```bash
clarinet test
```

## Contract Specifications

### Data Types
- Network congestion levels (uint)
- Gas price data (uint) 
- Policy coverage amounts (uint)
- Trigger thresholds (uint)
- Payout calculations (uint)

### Security Features
- Input validation on all contract functions
- Access control for administrative operations
- Overflow/underflow protection
- Reentrancy guards where applicable

## Roadmap

- [ ] Multi-chain support expansion
- [ ] Advanced ML-based price prediction
- [ ] Mobile application for policy management
- [ ] Integration with major DeFi protocols
- [ ] Governance token for decentralized decision making

## Contributing

Contributions are welcome! Please read our contributing guidelines and submit pull requests for any improvements.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support and questions:
- Open an issue on GitHub
- Join our community Discord
- Follow us on Twitter for updates

---

*Built with ❤️ for the Stacks ecosystem*