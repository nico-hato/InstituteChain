# InstituteChain

A decentralized governance system for academic institutions to propose, vote on, and implement academic rules and policies in a transparent and democratic manner.

## Overview

InstituteChain is an academic rule-making protocol built on the Stacks blockchain using Clarity smart contracts. It provides a comprehensive framework for institutional governance, enabling faculty members, administrators, and other stakeholders to participate in the democratic creation and implementation of academic policies.

## Features

- **Member Registration System**: Allow academic institution members to register and participate in governance
- **Proposal Creation**: Members can create rule proposals with detailed descriptions and categorization
- **Democratic Voting**: Weighted voting system with configurable voting periods and quorum requirements
- **Automatic Rule Implementation**: Proposals that pass are automatically converted into active institutional rules
- **Access Control**: Admin functions for managing member voting power and rule status
- **Transparent Governance**: All proposals, votes, and rules are recorded on-chain
- **Vote Tracking**: Comprehensive tracking of individual votes and proposal results
- **Rule Management**: Active rules can be deactivated by administrators when needed

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity
- **Version**: 1.0.0

### Governance Parameters
- **Voting Period**: 1440 blocks (approximately 10 days, assuming 10-minute block times)
- **Minimum Quorum**: 3 votes required for proposal execution
- **Default Voting Power**: 1 per member (configurable by admin)

### Data Structures

#### Members
- `joined-at`: Block height when member registered
- `voting-power`: Weight of member's vote (default: 1)
- `is-active`: Member status flag

#### Proposals
- `proposer`: Principal address of proposal creator
- `title`: Proposal title (max 100 characters)
- `description`: Detailed description (max 500 characters)
- `category`: Classification category (max 50 characters)
- `created-at`: Block height of creation
- `voting-ends-at`: Block height when voting closes
- `votes-for`: Total weighted votes in favor
- `votes-against`: Total weighted votes against
- `executed`: Whether proposal has been executed
- `passed`: Whether proposal passed voting

#### Rules
- `proposal-id`: Reference to originating proposal
- `title`: Rule title
- `description`: Rule description
- `category`: Rule category
- `implemented-at`: Block height of implementation
- `implemented-by`: Principal who executed the proposal
- `is-active`: Rule status flag

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-authorized | Unauthorized action attempt |
| u102 | err-invalid-proposal | Invalid or non-existent proposal |
| u103 | err-already-voted | User has already voted on this proposal |
| u104 | err-proposal-not-found | Proposal does not exist |
| u105 | err-voting-ended | Voting period has concluded |
| u106 | err-voting-active | Voting is still in progress |
| u107 | err-insufficient-votes | Proposal did not meet quorum requirements |
| u108 | err-already-executed | Proposal has already been executed |
| u109 | err-not-member | Address is not a registered member |
| u110 | err-already-member | Address is already registered |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) v16 or higher
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd InstituteChain
```

2. Install dependencies:
```bash
cd InstituteChain_contract
npm install
```

3. Verify installation:
```bash
clarinet --version
```

## Usage Examples

### Member Registration

```clarity
;; Register as a member of the institution
(contract-call? .InstituteChain register-member)
```

### Creating a Proposal

```clarity
;; Create a new academic rule proposal
(contract-call? .InstituteChain create-proposal
  "Student Attendance Policy"
  "Require 75% attendance for course completion eligibility"
  "Academic Standards"
)
```

### Voting on Proposals

```clarity
;; Vote in favor of a proposal
(contract-call? .InstituteChain vote-on-proposal u1 true)

;; Vote against a proposal
(contract-call? .InstituteChain vote-on-proposal u1 false)
```

### Executing Proposals

```clarity
;; Execute a proposal after voting period ends
(contract-call? .InstituteChain execute-proposal u1)
```

### Querying Data

```clarity
;; Get member information
(contract-call? .InstituteChain get-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get proposal details
(contract-call? .InstituteChain get-proposal u1)

;; Get proposal results
(contract-call? .InstituteChain get-proposal-results u1)

;; Check if voting is active
(contract-call? .InstituteChain is-voting-active u1)

;; Get rule details
(contract-call? .InstituteChain get-rule u1)

;; Get statistics
(contract-call? .InstituteChain get-member-count)
(contract-call? .InstituteChain get-proposal-count)
(contract-call? .InstituteChain get-rule-count)
```

## Contract Functions Documentation

### Public Functions

#### `register-member`
Registers the caller as a member of the academic institution.
- **Parameters**: None
- **Returns**: `(ok true)` on success
- **Errors**: `err-already-member` if already registered
- **Access**: Public

#### `update-voting-power`
Updates the voting power of a specific member.
- **Parameters**:
  - `member` (principal): Address of the member
  - `new-power` (uint): New voting power value
- **Returns**: `(ok true)` on success
- **Errors**: `err-owner-only`, `err-not-member`
- **Access**: Contract owner only

#### `deactivate-member`
Deactivates a member's account.
- **Parameters**:
  - `member` (principal): Address of the member
- **Returns**: `(ok true)` on success
- **Errors**: `err-owner-only`, `err-not-member`
- **Access**: Contract owner only

#### `create-proposal`
Creates a new rule proposal for voting.
- **Parameters**:
  - `title` (string-ascii 100): Proposal title
  - `description` (string-ascii 500): Detailed description
  - `category` (string-ascii 50): Category classification
- **Returns**: `(ok proposal-id)` with the new proposal ID
- **Errors**: `err-not-member`
- **Access**: Active members only

#### `vote-on-proposal`
Cast a vote on an active proposal.
- **Parameters**:
  - `proposal-id` (uint): ID of the proposal
  - `vote-for` (bool): true for yes, false for no
- **Returns**: `(ok true)` on success
- **Errors**: `err-not-member`, `err-not-authorized`, `err-proposal-not-found`, `err-voting-ended`, `err-already-voted`
- **Access**: Active members only

#### `execute-proposal`
Execute a proposal after voting period ends, implementing it as a rule if passed.
- **Parameters**:
  - `proposal-id` (uint): ID of the proposal
- **Returns**: `(ok {executed: bool, passed: bool, rule-id: (optional uint)})`
- **Errors**: `err-not-member`, `err-proposal-not-found`, `err-voting-active`, `err-already-executed`, `err-insufficient-votes`
- **Access**: Active members only

#### `deactivate-rule`
Deactivates an active rule.
- **Parameters**:
  - `rule-id` (uint): ID of the rule
- **Returns**: `(ok true)` on success
- **Errors**: `err-owner-only`, `err-invalid-proposal`
- **Access**: Contract owner only

### Read-Only Functions

#### `is-member-active`
Check if an address is an active member.
- **Parameters**: `address` (principal)
- **Returns**: `bool`

#### `get-member`
Retrieve member details.
- **Parameters**: `address` (principal)
- **Returns**: `(ok (optional member-data))`

#### `get-proposal`
Retrieve proposal details.
- **Parameters**: `proposal-id` (uint)
- **Returns**: `(ok (optional proposal-data))`

#### `get-vote`
Get voting record for a specific voter on a proposal.
- **Parameters**:
  - `proposal-id` (uint)
  - `voter` (principal)
- **Returns**: `(ok (optional vote-data))`

#### `get-rule`
Retrieve rule details.
- **Parameters**: `rule-id` (uint)
- **Returns**: `(ok (optional rule-data))`

#### `get-proposal-count`
Get total number of proposals.
- **Returns**: `(ok uint)`

#### `get-rule-count`
Get total number of implemented rules.
- **Returns**: `(ok uint)`

#### `get-member-count`
Get total number of registered members.
- **Returns**: `(ok uint)`

#### `is-voting-active`
Check if voting is still open for a proposal.
- **Parameters**: `proposal-id` (uint)
- **Returns**: `(ok bool)` or error

#### `get-proposal-results`
Get voting results for a proposal.
- **Parameters**: `proposal-id` (uint)
- **Returns**: `(ok {votes-for, votes-against, total-votes, executed, passed})`

## Development

### Running Tests

```bash
cd InstituteChain_contract

# Run tests once
npm test

# Run tests with coverage and cost analysis
npm run test:report

# Watch mode for continuous testing
npm run test:watch
```

### Project Structure

```
InstituteChain/
├── README.md
└── InstituteChain_contract/
    ├── contracts/
    │   └── InstituteChain.clar
    ├── tests/
    ├── package.json
    └── tsconfig.json
```

## Deployment Guide

### Local Testing with Clarinet

1. Navigate to the contract directory:
```bash
cd InstituteChain_contract
```

2. Test the contract:
```bash
clarinet test
```

3. Start a local console:
```bash
clarinet console
```

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deployment generate --testnet
clarinet deployment apply --testnet
```

3. Verify deployment:
```bash
clarinet deployment check --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Update deployment configuration:
```bash
clarinet deployment generate --mainnet
```

3. Review and apply:
```bash
clarinet deployment apply --mainnet
```

4. Document the contract address and transaction ID

### Post-Deployment Steps

1. Initialize the contract owner
2. Register initial institution members
3. Configure voting parameters if needed
4. Test member registration and proposal creation
5. Monitor contract activity and gas costs

## Security Notes

### Access Control
- **Contract Owner Privileges**: The contract owner (deployer) has exclusive rights to:
  - Update member voting power
  - Deactivate members
  - Deactivate rules
- Ensure the contract owner address is properly secured and managed

### Governance Security
- **Vote Integrity**: Each member can only vote once per proposal
- **Timing Enforcement**: Votes can only be cast during the active voting period
- **Quorum Requirements**: Proposals must meet minimum vote thresholds
- **Execution Safety**: Proposals cannot be executed multiple times

### Best Practices

1. **Member Verification**: Implement off-chain identity verification before registering members
2. **Proposal Review**: Establish a review process for proposal content before voting
3. **Voting Power**: Carefully consider voting power distribution to prevent centralization
4. **Emergency Procedures**: Maintain procedures for handling disputed proposals
5. **Regular Audits**: Periodically review active rules and member status
6. **Backup Governance**: Establish off-chain governance procedures for edge cases

### Known Limitations

1. **String Length Constraints**: Titles, descriptions, and categories have fixed maximum lengths
2. **Fixed Voting Period**: Voting period is constant for all proposals (1440 blocks)
3. **Simple Majority**: Proposals pass with more votes-for than votes-against
4. **No Vote Changes**: Members cannot change their vote once cast
5. **No Proposal Amendments**: Proposals cannot be modified after creation

### Recommendations

- Conduct a professional security audit before production deployment
- Test extensively on testnet with realistic scenarios
- Implement monitoring for suspicious voting patterns
- Document all governance processes and procedures
- Maintain clear communication channels with institution members
- Consider implementing additional off-chain verification layers
- Plan for contract upgrades or migration strategies

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

ISC

## Support

For questions, issues, or feature requests, please open an issue in the repository.

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for academic governance innovation.
