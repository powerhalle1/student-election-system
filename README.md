A blockchain-based voting platform for university elections that ensures transparency, immutability, and verifiable results using the Stacks blockchain and Clarity smart contracts.

## Overview

This system allows universities to conduct tamper-proof student body elections where votes are recorded on-chain, providing complete transparency while maintaining voter anonymity through decentralized student IDs.

## Features

- **Student Registration**: Register eligible voters with unique student IDs
- **Election Management**: Create and manage multiple concurrent elections
- **Secure Voting**: Cast votes that are permanently recorded on-chain
- **Real-time Results**: Query election results at any time
- **Administrative Controls**: Election administrators can open/close voting periods
- **Fraud Prevention**: One vote per student per election, immutable once cast
- **Candidate Management**: Add and track multiple candidates per election
- **Eligibility Verification**: Verify student eligibility before allowing votes

## Smart Contract Features

The `student-election` contract provides:

- Student voter registration with university verification
- Election creation with configurable start/end times
- Candidate nomination and registration
- Vote casting with eligibility checks
- Real-time vote tallying
- Election result certification
- Administrative functions for election officials

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet CLI
- **Testing Framework**: Clarinet Test Harness

## Installation

```bash
# Clone the repository
cd student-election-system

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

## Usage

### For Election Administrators

1. Register as an election administrator
2. Create a new election with details (name, description, duration)
3. Add candidates to the election
4. Open the election for voting
5. Close the election when voting period ends
6. Certify and publish results

### For Students

1. Register with your student ID and university credentials
2. Verify your eligibility for specific elections
3. Browse active elections and candidates
4. Cast your vote (one vote per election)
5. View election results after voting closes

## Security Features

- **Immutable Votes**: Once cast, votes cannot be changed or deleted
- **Duplicate Prevention**: Smart contract enforces one vote per student per election
- **Access Control**: Only authorized administrators can create elections
- **Transparent Counting**: All votes are publicly verifiable on-chain
- **Student Verification**: Only registered students can participate

## Contract Functions

### Public Functions
- `register-student`: Register a new student voter
- `create-election`: Create a new election (admin only)
- `add-candidate`: Add a candidate to an election
- `cast-vote`: Cast a vote in an active election
- `close-election`: End voting period (admin only)
- `get-election-results`: Retrieve final results

### Read-Only Functions
- `get-student-info`: Get student registration details
- `get-election-details`: Get election information
- `get-candidate-votes`: Get vote count for a candidate
- `has-voted`: Check if a student has voted
- `is-election-active`: Check election status

## Project Structure

```
student-election-system/
├── contracts/
│   └── student-election.clar
├── tests/
│   └── student-election.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── commit-message.txt
│   ├── pr-title.txt
│   └── pr-description.md
├── Clarinet.toml
├── package.json
└── README.md
```

## Development

```bash
# Create new contract
clarinet contract new <contract-name>

# Check syntax
clarinet check

# Run tests
clarinet test

# Start console
clarinet console
```

## License

MIT License

## Contributing

Contributions are welcome! Please ensure all tests pass and code follows Clarity best practices before submitting pull requests.
