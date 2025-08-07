# Smart Contract Public Towing and Vehicle Storage Services

A comprehensive blockchain-based system for managing towing operations, vehicle storage, and consumer protection in the public towing industry.

## System Overview

This system consists of five interconnected smart contracts that manage different aspects of the towing and vehicle storage ecosystem:

### 1. Towing Company Licensing Contract (`towing-licensing.clar`)
- Issues and manages permits for tow truck operators
- Tracks licensing status and renewal dates
- Validates operator credentials
- Manages licensing fees and compliance

### 2. Impound Lot Management Contract (`impound-management.clar`)
- Tracks vehicles in police impound lots
- Manages vehicle intake and release procedures
- Records storage duration and associated costs
- Handles release authorization and documentation

### 3. Towing Fee Regulation Contract (`fee-regulation.clar`)
- Sets and enforces maximum rates for towing services
- Manages storage fee schedules
- Tracks fee compliance across operators
- Provides rate lookup functionality

### 4. Vehicle Auction Coordination Contract (`auction-coordination.clar`)
- Manages auctions of abandoned and unclaimed vehicles
- Tracks auction schedules and bidding processes
- Handles proceeds distribution
- Maintains auction history and records

### 5. Consumer Protection Compliance Contract (`consumer-protection.clar`)
- Ensures towing companies follow fair business practices
- Tracks complaints and violations
- Manages compliance scoring
- Enforces consumer protection standards

## Key Features

- **Decentralized Licensing**: Transparent permit issuance and tracking
- **Real-time Vehicle Tracking**: Complete visibility of impounded vehicles
- **Rate Regulation**: Automated enforcement of maximum towing fees
- **Auction Management**: Streamlined process for vehicle auctions
- **Consumer Protection**: Built-in compliance monitoring and enforcement

## Data Structures

### License Information
- License ID and expiration date
- Operator details and credentials
- Fee payment status
- Compliance history

### Vehicle Records
- Vehicle identification and owner information
- Impound date and location
- Storage fees and duration
- Release status and documentation

### Fee Schedules
- Base towing rates by vehicle type
- Daily storage fees
- Special circumstance rates
- Geographic rate variations

### Auction Records
- Vehicle auction schedules
- Bidding history and results
- Proceeds distribution
- Legal compliance documentation

## Contract Interactions

The contracts work together to provide a complete towing service ecosystem:

1. **Licensing** validates operator credentials before service provision
2. **Impound Management** tracks vehicles and calculates fees using **Fee Regulation**
3. **Auction Coordination** handles unclaimed vehicles from **Impound Management**
4. **Consumer Protection** monitors all operations for compliance

## Security Features

- Multi-signature requirements for critical operations
- Role-based access control
- Audit trails for all transactions
- Automated compliance checking
- Fraud prevention mechanisms

## Getting Started

1. Deploy contracts in the following order:
    - `fee-regulation.clar`
    - `towing-licensing.clar`
    - `impound-management.clar`
    - `auction-coordination.clar`
    - `consumer-protection.clar`

2. Initialize system parameters and fee schedules
3. Register initial towing operators
4. Configure impound lot locations
5. Set up auction schedules

## Testing

Run the test suite using:
\`\`\`bash
npm test
\`\`\`

Tests cover all contract functionality including edge cases and error conditions.

## Compliance

This system is designed to meet regulatory requirements for:
- Fair business practices
- Consumer protection laws
- Public records transparency
- Financial accountability
- Operational oversight
