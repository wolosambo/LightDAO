
## Overview

LightDAO is a smart contract system that enables communities to collectively manage and maintain streetlight infrastructure through blockchain governance. The system allows participants to propose new streetlights, vote on maintenance requests, fund operations, and track the status of streetlight infrastructure in a transparent and decentralized manner.

## Features

### Core Functionality
- **Streetlight Registration**: Register new streetlights with location and specifications
- **Maintenance Proposals**: Create and vote on maintenance requests
- **Funding Management**: Collect and distribute funds for streetlight operations
- **Status Tracking**: Monitor operational status of all streetlights
- **Community Governance**: Democratic voting on infrastructure decisions

### Smart Contract Features
- **Member Management**: Add and manage DAO members with voting rights
- **Proposal System**: Submit and vote on various types of proposals
- **Treasury Management**: Handle STX deposits and withdrawals for operations
- **Reputation System**: Track member contributions and voting history
- **Emergency Controls**: Admin functions for critical situations

## Contract Architecture

The LightDAO system consists of a single main contract (`streetlight-dao.clar`) that handles:

1. **Data Storage**
   - Streetlight registry with locations and metadata
   - Member database with voting power
   - Proposal tracking and voting results
   - Treasury balance and transaction history

2. **Core Functions**
   - Member registration and management
   - Streetlight creation and updates
   - Proposal submission and voting
   - Fund collection and distribution
   - Status reporting and analytics

3. **Governance**
   - Democratic voting mechanisms
   - Proposal approval thresholds
   - Member reputation tracking
   - Treasury management rules

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Basic understanding of Clarity smart contracts

### Installation
1. Clone this repository
2. Navigate to the project directory
3. Run `clarinet check` to validate contracts
4. Use `clarinet console` for interactive testing

### Usage
1. Deploy the contract to your preferred network
2. Register as a DAO member
3. Propose new streetlights or maintenance requests
4. Participate in voting on proposals
5. Contribute funds to the treasury
6. Monitor streetlight status and operations

## Contract Functions

### Public Functions
- `join-dao`: Become a member of the DAO
- `propose-streetlight`: Submit proposal for new streetlight
- `propose-maintenance`: Request maintenance for existing streetlight
- `vote-on-proposal`: Cast vote on active proposals
- `contribute-funds`: Add STX to the treasury
- `update-streetlight-status`: Report status changes

### Read-Only Functions
- `get-streetlight`: Retrieve streetlight information
- `get-proposal`: Get proposal details
- `get-member-info`: Check member status and voting power
- `get-treasury-balance`: View current treasury funds
- `get-proposal-votes`: Check voting results

### Admin Functions
- `add-streetlight`: Add verified streetlight to registry
- `update-member-status`: Modify member permissions
- `emergency-withdraw`: Emergency treasury access

## Data Structures

### Streetlight
- ID, location coordinates, installation date
- Maintenance history, operational status
- Associated proposals and funding

### Member
- Principal address, join date, reputation score
- Voting power, contribution history
- Proposal submission record

### Proposal
- Type (new streetlight, maintenance, funding)
- Description, voting period, approval threshold
- Vote counts, current status, execution date

## Testing

Run the test suite with:
```bash
clarinet test
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and ensure `clarinet check` passes
5. Submit a pull request

## License

This project is open source and available under the MIT License.

## Support

For questions or support, please open an issue in the repository or contact the development team.