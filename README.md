
FixNet is a blockchain-based property maintenance verification system built on the Stacks blockchain using Clarity smart contracts. The platform provides transparent, immutable records of property repairs, inspections, and maintenance activities.

## Overview

FixNet solves the problem of fragmented and unreliable property maintenance records by creating a decentralized ledger that tracks all maintenance activities, repair jobs, and inspections for properties. Property owners, managers, maintenance workers, and inspectors can all interact with the system to create verifiable records of work completed.

## Core Features

- **Property Registration**: Register properties with detailed metadata and ownership information
- **Maintenance Job Tracking**: Create, update, and complete maintenance jobs with full audit trails
- **Inspection Records**: Document property inspections with timestamps and results
- **Worker Verification**: Maintain a registry of verified maintenance workers and inspectors
- **Cost Tracking**: Record and verify costs associated with maintenance activities
- **Status Management**: Track the lifecycle of maintenance jobs from creation to completion
- **Historical Records**: Access complete maintenance history for any registered property

## Smart Contract Architecture

The FixNet system consists of a single, comprehensive smart contract that manages:

- Property registration and ownership
- Maintenance worker profiles
- Job creation and lifecycle management
- Inspection scheduling and completion
- Payment and cost verification
- Access control and permissions

## Use Cases

1. **Property Managers**: Track all maintenance across multiple properties
2. **Homeowners**: Maintain verifiable records for insurance and resale
3. **Maintenance Workers**: Build reputation through verified work history
4. **Inspectors**: Create tamper-proof inspection reports
5. **Insurance Companies**: Verify maintenance compliance
6. **Real Estate Transactions**: Provide maintenance history to buyers

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)

### Installation

```bash
cd fixnet
clarinet check
```

### Running Tests

```bash
npm test
```

## Contract Structure

- `contracts/fixnet-ledger.clar` - Main smart contract implementing the maintenance ledger system

## Configuration

- `Clarinet.toml` - Project configuration
- `settings/` - Network-specific settings for Devnet, Testnet, and Mainnet

## Documentation

Additional documentation can be found in the `/docs` directory:

- Detailed contract specifications
- API reference
- Integration guides

## License

MIT License

## Contributing

Contributions are welcome. Please open an issue or submit a pull request.
