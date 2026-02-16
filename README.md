# EmploymentChain

A decentralized employment governance smart contract built on the Stacks blockchain for managing company regulations, personnel handbook updates, and policy voting with transparent participation incentives.

## Overview

EmploymentChain enables companies to implement democratic governance for employment policies through blockchain-based voting. Employees can propose, vote on, and track company regulations, handbook updates, and policies with full transparency and immutability. The system incentivizes participation through reward points and enforces minimum participation requirements to ensure representative decision-making.

## Features

- **Employee Management**: Register and manage employees with roles and participation tracking
- **Democratic Proposal System**: Create and vote on three types of proposals:
  - Regulations (company-wide rules)
  - Personnel handbook updates
  - General policies
- **Transparent Voting**: Public voting records with defined voting periods
- **Participation Incentives**: Employees earn points for voting on proposals
- **Minimum Participation Requirements**: 30% participation threshold for proposal execution
- **Policy Versioning**: Complete history tracking for all policy updates
- **Automatic Proposal Execution**: Time-based execution after voting period ends
- **Immutable Audit Trail**: All governance actions permanently recorded on-chain

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Voting Period**: 144 blocks (approximately 1 day)
- **Minimum Participation**: 30% of active employees
- **Participation Reward**: 100 points per vote

### Contract Architecture

The contract uses four primary data structures:

1. **Employees Map**: Stores employee information including role, participation points, and active status
2. **Proposals Map**: Tracks all proposals with voting results and execution status
3. **Votes Map**: Records individual votes for each proposal
4. **Policies Map**: Maintains current policies with versioning support
5. **Policy History Map**: Archives all previous versions of policies

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- Node.js (v14 or higher)
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd EmploymentChain
```

2. Navigate to the contract directory:
```bash
cd EmploymentChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run Clarinet check to verify contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
npm test
```

## Usage Examples

### Initialize Company

The contract owner must first initialize the company:

```clarity
(contract-call? .EmploymentChain initialize-company "Tech Corp Inc")
```

### Add Employees

Only the contract owner can add employees:

```clarity
(contract-call? .EmploymentChain add-employee 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM "Software Engineer")
```

### Create a Proposal

Any active employee can create a proposal:

```clarity
(contract-call? .EmploymentChain create-proposal
    "Remote Work Policy"
    u"Proposal to implement flexible remote work options for all employees"
    u2) ;; proposal-type-handbook
```

Proposal types:
- `u1` - Regulation
- `u2` - Handbook update
- `u3` - General policy

### Vote on a Proposal

Active employees vote during the voting period:

```clarity
(contract-call? .EmploymentChain vote u1 true) ;; Vote for proposal #1
```

### Execute a Proposal

After the voting period ends and minimum participation is met:

```clarity
(contract-call? .EmploymentChain execute-proposal u1)
```

### Create Policy from Approved Proposal

The contract owner can create a policy from an executed and passed proposal:

```clarity
(contract-call? .EmploymentChain create-policy-from-proposal
    u1
    "Remote Work Policy"
    u"Employees may work remotely up to 3 days per week...")
```

### Query Functions

Check employee information:
```clarity
(contract-call? .EmploymentChain get-employee 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Get proposal details:
```clarity
(contract-call? .EmploymentChain get-proposal u1)
```

Check if voting is active:
```clarity
(contract-call? .EmploymentChain is-voting-active u1)
```

Get participation rate:
```clarity
(contract-call? .EmploymentChain get-participation-rate u1)
```

Get policy details:
```clarity
(contract-call? .EmploymentChain get-policy u1)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**initialize-company**
```clarity
(define-public (initialize-company (name (string-ascii 100))))
```
- Initializes the company name
- Restricted to contract owner
- Returns: `(ok true)` on success

**add-employee**
```clarity
(define-public (add-employee (employee principal) (role (string-ascii 50))))
```
- Adds a new employee to the registry
- Restricted to contract owner
- Returns: `(ok true)` on success
- Errors: `err-already-employee` if employee exists

**deactivate-employee**
```clarity
(define-public (deactivate-employee (employee principal)))
```
- Deactivates an employee (removes voting rights)
- Restricted to contract owner
- Updates total employee count
- Returns: `(ok true)` on success

#### Proposal Functions

**create-proposal**
```clarity
(define-public (create-proposal
    (title (string-ascii 200))
    (description (string-utf8 1000))
    (proposal-type uint)))
```
- Creates a new proposal for voting
- Available to active employees only
- Automatically sets voting period to 144 blocks
- Returns: `(ok proposal-id)` on success

**vote**
```clarity
(define-public (vote (proposal-id uint) (vote-for bool)))
```
- Casts a vote on an active proposal
- Restricted to active employees
- Awards participation points
- Each employee can only vote once per proposal
- Returns: `(ok true)` on success
- Errors: `err-already-voted`, `err-voting-closed`

**execute-proposal**
```clarity
(define-public (execute-proposal (proposal-id uint)))
```
- Executes a proposal after voting period ends
- Requires minimum 30% participation
- Calculates and records final result
- Returns: `(ok bool)` indicating if proposal passed
- Errors: `err-insufficient-participation`

#### Policy Functions

**create-policy-from-proposal**
```clarity
(define-public (create-policy-from-proposal
    (proposal-id uint)
    (title (string-ascii 200))
    (content (string-utf8 2000))))
```
- Creates a new policy from an approved proposal
- Restricted to contract owner
- Stores initial version in history
- Returns: `(ok policy-id)` on success

**update-policy**
```clarity
(define-public (update-policy
    (policy-id uint)
    (new-content (string-utf8 2000))
    (proposal-id uint)))
```
- Updates an existing policy based on approved proposal
- Restricted to contract owner
- Links update to governance proposal
- Returns: `(ok true)` on success

**deactivate-policy**
```clarity
(define-public (deactivate-policy (policy-id uint)))
```
- Deactivates a policy
- Restricted to contract owner
- Returns: `(ok true)` on success

### Read-Only Functions

**get-employee**
```clarity
(define-read-only (get-employee (employee principal)))
```
- Returns employee details including role, participation points, and status

**get-proposal**
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
- Returns complete proposal information including vote counts

**get-vote**
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)))
```
- Returns how a specific employee voted on a proposal

**get-policy**
```clarity
(define-read-only (get-policy (policy-id uint)))
```
- Returns policy details including content and metadata

**get-policy-version**
```clarity
(define-read-only (get-policy-version (policy-id uint) (version uint)))
```
- Returns a specific version from policy history

**get-total-employees**
```clarity
(define-read-only (get-total-employees))
```
- Returns the current count of active employees

**get-company-name**
```clarity
(define-read-only (get-company-name))
```
- Returns the initialized company name

**is-voting-active**
```clarity
(define-read-only (is-voting-active (proposal-id uint)))
```
- Checks if a proposal is currently in its voting period

**get-participation-rate**
```clarity
(define-read-only (get-participation-rate (proposal-id uint)))
```
- Calculates the percentage of employees who voted on a proposal

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-authorized | User not authorized for this action |
| u102 | err-proposal-not-found | Proposal ID does not exist |
| u103 | err-already-voted | Employee has already voted on this proposal |
| u104 | err-voting-closed | Voting period has ended or not started |
| u105 | err-invalid-proposal | Proposal is invalid or not approved |
| u106 | err-policy-not-found | Policy ID does not exist |
| u107 | err-insufficient-participation | Minimum participation threshold not met |
| u108 | err-already-employee | Employee already registered |
| u109 | err-not-employee | User is not a registered employee |

## Deployment Guide

### Local Development with Clarinet

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and test contracts interactively:
```clarity
(contract-call? .EmploymentChain initialize-company "Test Company")
```

### Testnet Deployment

1. Configure your testnet deployment in `Clarinet.toml`:
```toml
[network]
name = "testnet"
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

2. Review the deployment plan carefully

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Steps

1. Initialize the company:
```clarity
(contract-call? .EmploymentChain initialize-company "Your Company Name")
```

2. Add initial employees:
```clarity
(contract-call? .EmploymentChain add-employee '<principal> "Role")
```

3. Document the contract address for frontend integration

## Development Workflow

### Running Tests

Execute the test suite:
```bash
npm test
```

Run tests with coverage:
```bash
npm run test:coverage
```

### Code Analysis

Clarinet provides built-in analysis:
```bash
clarinet check
```

### Local Testing Environment

Launch a local development environment:
```bash
clarinet integrate
```

## Security Considerations

### Access Control

- **Contract Owner Privileges**: Only the contract deployer can:
  - Initialize company name
  - Add/deactivate employees
  - Create policies from approved proposals
  - Update and deactivate policies

- **Employee Privileges**: Active employees can:
  - Create proposals
  - Vote on active proposals
  - View all public data

### Security Best Practices

1. **Voting Integrity**: Each employee can only vote once per proposal
2. **Participation Requirements**: 30% minimum participation prevents low-turnout decisions
3. **Time-Based Execution**: Proposals cannot be executed during voting period
4. **Immutable Records**: All votes and policy changes are permanently recorded
5. **Access Verification**: All public functions verify employee status before execution

### Known Limitations

1. **Fixed Voting Period**: 144 blocks cannot be modified per proposal
2. **Participation Threshold**: 30% minimum is hardcoded
3. **Owner Centralization**: Contract owner has significant control over employee management and policy creation
4. **No Delegation**: Employees cannot delegate voting rights
5. **No Vote Changes**: Votes cannot be modified once cast

### Audit Recommendations

Before production deployment, consider:
- Third-party security audit of contract logic
- Testing minimum participation edge cases
- Validating block height calculations for voting periods
- Review of owner privilege concentration
- Testing policy update and version history mechanisms

## License

[Specify your license here]

## Contributing

[Add contribution guidelines if open source]

## Support

For issues and questions:
- Create an issue in the repository
- Contact the development team
- Review the Clarity documentation: https://docs.stacks.co/clarity

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.
