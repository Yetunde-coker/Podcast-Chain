# Podcast Chain - Dynamic Ad Insertion Smart Contract

A decentralized podcast advertising platform built on the Stacks blockchain that enables dynamic ad insertion with sophisticated listener targeting and automated revenue distribution.

## Overview

Podcast Chain revolutionizes podcast monetization by creating a transparent, decentralized marketplace where:
- **Podcasters** can monetize their content through targeted advertisements
- **Advertisers** can reach specific audiences with precision targeting
- **Listeners** earn rewards for engaging with advertisements
- **Platform** maintains a sustainable business model through fees

## Features

### 🎙️ Podcast Management
- Register and manage podcast listings
- Track listener engagement and revenue metrics
- Category-based content organization
- Real-time analytics for podcast creators

### 📢 Intelligent Ad Targeting
- Demographic targeting (age ranges)
- Category-based content matching
- Budget management and bid optimization
- Content hash storage for ad assets

### 👥 Listener Rewards System
- User registration with preference settings
- Earnings tracking for ad engagement
- Automatic payment distribution
- Privacy-focused targeting

### 💰 Automated Revenue Distribution
- Smart contract-based payment processing
- Transparent fee structure (5% platform fee)
- Real-time budget tracking
- Secure earnings withdrawal

## Contract Architecture

### Data Structures

#### Podcasts
```clarity
{
    creator: principal,
    title: (string-ascii 100),
    category: (string-ascii 50),
    active: bool,
    total-listens: uint,
    revenue-earned: uint
}
```

#### Advertisements
```clarity
{
    advertiser: principal,
    title: (string-ascii 100),
    content-hash: (string-ascii 100),
    target-category: (string-ascii 50),
    target-age-min: uint,
    target-age-max: uint,
    bid-amount: uint,
    duration-seconds: uint,
    total-budget: uint,
    spent-budget: uint,
    active: bool,
    created-at: uint
}
```

#### Listeners
```clarity
{
    wallet: principal,
    age: uint,
    preferred-categories: (list 5 (string-ascii 50)),
    total-listens: uint,
    earnings: uint
}
```

## Public Functions

### For Podcasters

#### `register-podcast`
Register a new podcast on the platform.
```clarity
(register-podcast (title (string-ascii 100)) (category (string-ascii 50)))
```
- **Parameters**: 
  - `title`: Podcast name (max 100 characters)
  - `category`: Content category (max 50 characters)
- **Returns**: `(response uint uint)` - Success with podcast ID or error code

### For Advertisers

#### `create-advertisement`
Create a new targeted advertising campaign.
```clarity
(create-advertisement 
    (title (string-ascii 100))
    (content-hash (string-ascii 100))
    (target-category (string-ascii 50))
    (target-age-min uint)
    (target-age-max uint)
    (bid-amount uint)
    (duration-seconds uint)
    (total-budget uint))
```
- **Parameters**:
  - `title`: Advertisement title
  - `content-hash`: IPFS or content hash for ad assets
  - `target-category`: Targeted podcast category
  - `target-age-min/max`: Age range for targeting
  - `bid-amount`: Cost per impression in microSTX
  - `duration-seconds`: Advertisement duration
  - `total-budget`: Total campaign budget in microSTX
- **Returns**: `(response uint uint)` - Success with ad ID or error code
- **Requirements**: Must transfer total budget to contract

### For Listeners

#### `register-listener`
Register as a listener to earn rewards from ads.
```clarity
(register-listener 
    (age uint)
    (preferred-categories (list 5 (string-ascii 50))))
```
- **Parameters**:
  - `age`: User's age for targeting
  - `preferred-categories`: List of preferred content categories (max 5)
- **Returns**: `(response uint uint)` - Success with listener ID or error code

#### `record-listen`
Record a podcast listen session and trigger ad matching.
```clarity
(record-listen (podcast-id uint) (listener-id uint))
```
- **Parameters**:
  - `podcast-id`: ID of the listened podcast
  - `listener-id`: ID of the listening user
- **Returns**: `(response bool uint)` - Success or error code
- **Effects**: 
  - Updates listen statistics
  - Triggers targeted ad serving
  - Processes automatic payments

#### `withdraw-earnings`
Withdraw accumulated earnings from ad engagement.
```clarity
(withdraw-earnings (listener-id uint))
```
- **Parameters**: `listener-id`: ID of the listener
- **Returns**: `(response uint uint)` - Amount withdrawn or error code
- **Requirements**: Must be called by listener's registered wallet

### For Platform Admins

#### `set-platform-fee`
Update the platform fee percentage (owner only).
```clarity
(set-platform-fee (new-fee-percent uint))
```
- **Parameters**: `new-fee-percent`: New fee percentage (e.g., 5 for 5%)
- **Returns**: `(response bool uint)` - Success or error code
- **Requirements**: Must be called by contract owner

## Read-Only Functions

### Data Retrieval
- `get-podcast`: Retrieve podcast information
- `get-advertisement`: Get advertisement details
- `get-listener`: Fetch listener profile
- `get-listen-history`: View listening history
- `get-ad-impressions`: Check ad impression data
- `get-platform-fee`: Current platform fee percentage
- `get-next-ids`: Available IDs for new entities

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | `err-owner-only` | Function requires owner privileges |
| 101 | `err-not-found` | Requested entity not found |
| 102 | `err-already-exists` | Entity already exists |
| 103 | `err-insufficient-payment` | Insufficient funds for operation |
| 104 | `err-invalid-duration` | Invalid advertisement duration |
| 105 | `err-ad-expired` | Advertisement campaign has expired |

## Usage Examples

### Deploying a Podcast
```bash
# Register a new podcast
clarinet console
>>> (contract-call? .podcast-chain register-podcast "Tech Weekly" "Technology")
```

### Creating an Ad Campaign
```bash
# Create a targeted advertisement
>>> (contract-call? .podcast-chain create-advertisement 
    "Buy Our Product" 
    "QmX1b2c3d4e5f6789..." 
    "Technology" 
    u18 
    u35 
    u1000000 
    u30 
    u100000000)
```

### Listener Registration
```bash
# Register as a listener
>>> (contract-call? .podcast-chain register-listener 
    u25 
    (list "Technology" "Business" "Science"))
```

## Security Considerations

### Access Control
- Podcast creators can only modify their own content
- Listeners can only withdraw their own earnings
- Platform fees can only be modified by contract owner

### Financial Security
- All payments are processed through the smart contract
- Budget validation prevents overspending
- Automatic escrow system for advertiser funds

### Privacy Protection
- Minimal personal data storage
- Anonymous listener identification
- Consent-based targeting system

## Integration Guide

### Frontend Integration
The contract can be integrated with web applications using:
- **Stacks.js SDK** for wallet connections
- **Clarinet** for local development and testing
- **Hiro API** for blockchain data retrieval

### IPFS Integration
Advertisement content should be stored on IPFS with hashes recorded in the contract for:
- Decentralized content delivery
- Immutable ad content
- Reduced on-chain storage costs

## Development Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) CLI tool
- [Node.js](https://nodejs.org/) for testing
- [Stacks Wallet](https://www.hiro.so/wallet) for transactions

### Installation
```bash
# Clone the repository
git clone <repository-url>
cd podcast-chain

# Install dependencies
npm install

# Run contract checks
clarinet check

# Run tests
npm test
```

### Testing
```bash
# Run all tests
clarinet test

# Run specific test
clarinet test tests/podcast-chain_test.ts
```

## Roadmap

### Phase 1 (Current)
- ✅ Basic podcast and ad management
- ✅ Listener targeting system
- ✅ Automated payments

### Phase 2 (Planned)
- 🔄 Advanced analytics dashboard
- 🔄 Multi-token support
- 🔄 Enhanced targeting algorithms

### Phase 3 (Future)
- 📋 Cross-platform integration
- 📋 AI-powered ad optimization
- 📋 Governance token system

## Contributing

We welcome contributions from the community! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details on:
- Code style and standards
- Testing requirements
- Pull request process
- Issue reporting

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Support

For support and questions:
- 📧 **Email**: support@podcastchain.xyz
- 💬 **Discord**: [Join our community](https://discord.gg/podcastchain)
- 📖 **Documentation**: [docs.podcastchain.xyz](https://docs.podcastchain.xyz)
- 🐛 **Issues**: [GitHub Issues](https://github.com/podcast-chain/smart-contract/issues)

## Acknowledgments

- Built on [Stacks blockchain](https://stacks.co)
- Powered by [Clarity smart contract language](https://clarity-lang.org)
- Inspired by the decentralized web movement

