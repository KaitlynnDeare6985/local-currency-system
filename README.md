# Local Currency System

A community-based local currency system that keeps economic value circulating within local communities. This blockchain-based solution features local business incentives, community investment pools, and economic resilience mechanisms designed to strengthen local economies.

## Overview

The Local Currency System is built on the Stacks blockchain using Clarity smart contracts. It consists of two main components:

### 1. Local Currency Contract
- **Community-specific digital currency issuance and circulation**
- **Velocity-based rewards** - Users earn rewards based on how frequently they spend their local currency
- **Local multiplier effects** - Additional benefits when transactions stay within the community
- **Automatic conversion rates** with national currency for seamless integration
- **Anti-speculation mechanisms** to prevent currency hoarding and maintain stability

### 2. Community Treasury Contract
- **Community investment fund management** for local projects and infrastructure
- **Grant distribution system** with transparent approval processes
- **Economic impact tracking** to measure community development outcomes
- **Local entrepreneurship support** through funding mechanisms
- **Emergency community reserves** for economic resilience during crises

## Key Features

### Economic Circulation
- **Velocity Incentives**: Users receive bonus rewards for active spending rather than holding
- **Local Business Integration**: Merchants receive preferential rates and incentives
- **Community Multipliers**: Transactions within the community network earn additional benefits

### Anti-Speculation Design
- **Holding Penalties**: Discourages long-term currency hoarding
- **Transaction Requirements**: Regular activity requirements to maintain full benefits
- **Conversion Limits**: Controlled exchange rates with national currency

### Community Governance
- **Transparent Treasury**: All community fund allocations are publicly visible
- **Impact Metrics**: Real-time tracking of economic development outcomes
- **Democratic Decision Making**: Community votes on major funding decisions

### Economic Resilience
- **Emergency Reserves**: Automatic allocation of funds for crisis response
- **Local Supply Chain Support**: Prioritizes local businesses and suppliers
- **Economic Shock Absorption**: Mechanisms to maintain stability during external economic disruptions

## Smart Contract Architecture

The system is implemented through two interconnected Clarity smart contracts:

1. **`local-currency.clar`** - Handles currency mechanics, issuance, circulation, and conversion
2. **`community-treasury.clar`** - Manages community funds, grants, and economic development initiatives

## Technical Specifications

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Smart Contract Language**: Clarity
- **Token Standard**: Custom implementation with velocity tracking
- **Governance Model**: Community-based with weighted voting
- **Economic Model**: Circular economy with anti-speculation features

## Installation and Development

### Prerequisites
- Clarinet CLI installed
- Node.js (for testing framework)
- Git for version control

### Setup
```bash
# Clone the repository
git clone https://github.com/KaitlynnDeare6985/local-currency-system.git
cd local-currency-system

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

## Contract Interactions

### Local Currency Operations
- Mint new currency for community members
- Transfer currency between community participants
- Convert between local and national currency
- Track velocity metrics for rewards calculation

### Treasury Operations
- Submit project proposals for funding
- Vote on community initiatives
- Distribute grants to approved projects
- Monitor economic impact metrics

## Economic Impact Goals

1. **Increase Local Spending**: Keep more economic activity within the community
2. **Support Local Businesses**: Provide incentives for community-based commerce
3. **Community Development**: Fund infrastructure and social projects
4. **Economic Resilience**: Build capacity to weather economic challenges
5. **Wealth Circulation**: Prevent economic value from leaving the community

## Security Considerations

- **Multi-signature Treasury**: Major fund movements require multiple approvals
- **Rate Limiting**: Prevents rapid currency manipulation
- **Audit Trail**: Complete transaction history for transparency
- **Access Controls**: Role-based permissions for different system functions

## Contributing

This project is designed to strengthen local communities through innovative economic mechanisms. We welcome contributions that align with these goals.

## License

This project is open source and available under the MIT License.

## Community Support

For questions about implementing this system in your community, please refer to the documentation or reach out to the development team.

---

*Building stronger communities through local economic empowerment*