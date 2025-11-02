# Decentralized Crowdfunding Platform

A transparent, blockchain-based crowdfunding platform built on the Stacks blockchain using Clarity smart contracts. This platform enables trustless crowdfunding campaigns with automated refund guarantees and transparent goal tracking.

## Overview

The Decentralized Crowdfunding Platform provides a secure and transparent way to run crowdfunding campaigns without intermediaries. Smart contracts automatically handle contributions, track progress toward funding goals, and execute refunds if campaigns don't meet their targets.

## Key Features

- **Transparent Campaign Creation**: Anyone can create a crowdfunding campaign with defined goals and deadlines
- **Automated Fund Collection**: Smart contracts securely collect and hold contributions from backers
- **Goal Tracking**: Real-time tracking of campaign progress and funding status
- **Automatic Refunds**: If a campaign doesn't reach its funding goal by the deadline, all contributions are automatically refunded
- **Trustless Operations**: No intermediaries required - smart contracts enforce all rules
- **Immutable Records**: All transactions and campaign data stored permanently on the blockchain

## Smart Contracts

### campaign-manager

The core contract that powers the crowdfunding platform. It creates campaigns, collects contributions, and automates refunds if goals aren't met.

**Main Functions:**
- Create new crowdfunding campaigns with funding goals and deadlines
- Accept contributions from backers
- Track campaign progress in real-time
- Automatically determine campaign success or failure
- Process refunds for failed campaigns
- Release funds to campaign creators for successful campaigns

## How It Works

1. **Campaign Creation**: A creator defines their funding goal, deadline, and campaign details
2. **Contribution Phase**: Backers contribute STX tokens to support the campaign
3. **Goal Evaluation**: The contract monitors progress toward the funding goal
4. **Success/Failure Resolution**:
   - **Success**: If the goal is met by the deadline, funds are released to the creator
   - **Failure**: If the goal isn't met, all backers receive automatic refunds

## Use Cases

- Product launches and prototypes
- Community projects and initiatives
- Creative works (art, music, film)
- Open source software development
- Social causes and charitable projects
- Research and education initiatives

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Token Standard**: STX (Stacks native token)

## Security Features

- Immutable campaign parameters once created
- Time-locked fund releases
- Automatic refund mechanisms
- Transparent transaction history
- No single point of failure

## Getting Started

### Prerequisites

- Clarinet installed
- Stacks wallet
- Basic understanding of blockchain and smart contracts

### Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd decentralized-crowdfunding

# Run contract checks
clarinet check

# Run tests
clarinet test
```

## Development

The project follows standard Clarinet project structure:

```
decentralized-crowdfunding/
├── contracts/          # Clarity smart contracts
├── tests/             # Contract tests
├── settings/          # Network configurations
└── Clarinet.toml      # Project configuration
```

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting pull requests.

## License

MIT License

## Support

For issues, questions, or contributions, please open an issue on GitHub.
