# ActionDAO

A decentralized autonomous organization (DAO) for proposing, voting on, and tracking climate policies with measurable carbon reduction targets on the Stacks blockchain.

## Overview

ActionDAO is a climate policy adoption protocol that enables communities to democratically propose and vote on climate initiatives while tracking their carbon reduction impact. Built with Clarity smart contracts on Stacks, it provides transparent governance and verifiable carbon reduction tracking.

## Features

- **Democratic Governance**: Member-based voting system with configurable quorum and approval thresholds
- **Climate Policy Proposals**: Create detailed proposals with carbon reduction targets and implementation timelines
- **Carbon Tracking**: Monitor and verify carbon reduction achievements for executed policies
- **Transparent Voting**: On-chain vote recording with voting power allocation
- **Policy Categories**: Organize proposals by category (renewable energy, transportation, industry, etc.)
- **Time-bound Voting**: Automatic voting period management with configurable durations
- **Achievement Verification**: Owner-verified carbon reduction milestone tracking

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity 3
- **Contract Version**: 1.0.0
- **Voting Period**: 1440 blocks (~10 days)
- **Quorum Requirement**: 20% of members must vote
- **Approval Threshold**: 51% approval required for passage

### Contract Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| `voting-period` | 1440 blocks | Duration of voting period (~10 days) |
| `quorum-percentage` | 20% | Minimum voter participation required |
| `approval-threshold` | 51% | Percentage of yes votes needed to pass |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for package management)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ActionDAO
```

2. Navigate to the contract directory:
```bash
cd ActionDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Joining the DAO

```clarity
(contract-call? .ActionDAO join-dao)
```

### Creating a Climate Policy Proposal

```clarity
(contract-call? .ActionDAO create-proposal
    "Citywide Solar Panel Initiative"
    "Install solar panels on 1000 municipal buildings to reduce grid dependence and lower carbon emissions"
    u5000  ;; 5000 metric tons CO2 reduction target
    "renewable-energy"
    u4320  ;; ~30 days implementation timeline
)
```

### Voting on a Proposal

```clarity
;; Vote yes on proposal #1
(contract-call? .ActionDAO vote-on-proposal u1 true)

;; Vote no on proposal #1
(contract-call? .ActionDAO vote-on-proposal u1 false)
```

### Executing a Proposal

After the voting period ends and quorum is met:

```clarity
(contract-call? .ActionDAO execute-proposal u1)
```

### Updating Carbon Achievements

Contract owner can verify and update carbon reduction progress:

```clarity
(contract-call? .ActionDAO update-carbon-achievement
    u1      ;; proposal-id
    u2500   ;; 2500 metric tons achieved
    true    ;; verified
)
```

### Querying Information

```clarity
;; Get member information
(contract-call? .ActionDAO get-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get proposal details
(contract-call? .ActionDAO get-proposal u1)

;; Check voting status
(contract-call? .ActionDAO get-voting-status u1)

;; Get carbon achievements
(contract-call? .ActionDAO get-carbon-achievement u1)

;; Get total carbon reduction target
(contract-call? .ActionDAO get-total-carbon-target)
```

## Contract Functions Documentation

### Public Functions

#### `join-dao`
Allows a new member to join the DAO.
- **Parameters**: None
- **Returns**: `(ok true)` on success
- **Errors**: `err-already-member` (u102) if already a member

#### `leave-dao`
Allows an active member to leave the DAO.
- **Parameters**: None
- **Returns**: `(ok true)` on success
- **Errors**: `err-not-member` (u101) if not a member

#### `create-proposal`
Creates a new climate policy proposal.
- **Parameters**:
  - `title`: (string-ascii 100) Proposal title
  - `description`: (string-ascii 500) Detailed description
  - `carbon-reduction-target`: uint Target CO2 reduction in metric tons
  - `policy-category`: (string-ascii 50) Category tag
  - `implementation-timeline`: uint Timeline in blocks
- **Returns**: `(ok proposal-id)` on success
- **Errors**:
  - `err-not-member` (u101)
  - `err-invalid-target` (u108)

#### `vote-on-proposal`
Cast a vote on an active proposal.
- **Parameters**:
  - `proposal-id`: uint ID of the proposal
  - `vote-yes`: bool true for yes, false for no
- **Returns**: `(ok true)` on success
- **Errors**:
  - `err-not-member` (u101)
  - `err-proposal-not-found` (u103)
  - `err-already-voted` (u104)
  - `err-voting-closed` (u105)

#### `execute-proposal`
Executes a proposal after voting period ends.
- **Parameters**:
  - `proposal-id`: uint ID of the proposal
- **Returns**: `(ok passed)` where passed is bool
- **Errors**:
  - `err-proposal-not-found` (u103)
  - `err-voting-closed` (u105)
  - `err-already-executed` (u107)
  - `err-insufficient-votes` (u109)

#### `update-carbon-achievement`
Updates carbon reduction progress (owner only).
- **Parameters**:
  - `proposal-id`: uint ID of the proposal
  - `achieved-amount`: uint Amount of CO2 reduced
  - `verified`: bool Verification status
- **Returns**: `(ok true)` on success
- **Errors**:
  - `err-owner-only` (u100)
  - `err-proposal-not-found` (u103)
  - `err-proposal-not-passed` (u106)
  - `err-invalid-target` (u108)

### Read-Only Functions

#### `get-member`
Returns member information for a given principal.

#### `get-proposal`
Returns proposal details for a given ID.

#### `get-vote`
Returns vote information for a specific proposal and voter.

#### `get-carbon-achievement`
Returns carbon achievement data for a proposal.

#### `get-member-count`
Returns the total number of active members.

#### `get-proposal-count`
Returns the total number of proposals created.

#### `get-total-carbon-target`
Returns the cumulative carbon reduction target from all passed proposals.

#### `has-voted`
Checks if a member has voted on a specific proposal.

#### `get-voting-status`
Returns comprehensive voting status for a proposal including vote counts and execution status.

## Data Structures

### Member
```clarity
{
    joined-at: uint,
    voting-power: uint,
    active: bool
}
```

### Proposal
```clarity
{
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    carbon-reduction-target: uint,
    policy-category: (string-ascii 50),
    implementation-timeline: uint,
    created-at: uint,
    voting-ends-at: uint,
    yes-votes: uint,
    no-votes: uint,
    executed: bool,
    passed: bool
}
```

### Carbon Achievement
```clarity
{
    target: uint,
    achieved: uint,
    last-updated: uint,
    verified: bool
}
```

## Deployment Guide

### Local Deployment (Devnet)

1. Start the local development environment:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Configure your testnet wallet in `settings/Devnet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Review and audit the contract thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify the contract on the Stacks explorer

## Security Notes

### Access Control
- Only the contract owner (deployer) can verify and update carbon achievements
- Members must be active to create proposals and vote
- Voting power is currently fixed at 1 per member

### Voting Integrity
- Each member can vote only once per proposal
- Votes cannot be changed after submission
- Voting is only allowed during the active voting period
- Proposals require quorum and approval threshold to pass

### Best Practices
- Verify all proposal details before voting
- Monitor carbon achievement updates for accuracy
- Review voting status before executing proposals
- Ensure adequate testing before mainnet deployment

### Known Limitations
- Carbon achievement updates require centralized verification by contract owner
- Voting power is not weighted (each member has equal power)
- Once a vote is cast, it cannot be changed or withdrawn
- Proposals cannot be modified after creation

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner |
| u101 | err-not-member | Caller is not an active member |
| u102 | err-already-member | Already a member of the DAO |
| u103 | err-proposal-not-found | Proposal does not exist |
| u104 | err-already-voted | Member has already voted |
| u105 | err-voting-closed | Voting period has ended or not started |
| u106 | err-proposal-not-passed | Proposal did not pass |
| u107 | err-already-executed | Proposal already executed |
| u108 | err-invalid-target | Invalid carbon reduction target |
| u109 | err-insufficient-votes | Quorum not met |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

[Specify your license here]

## Contact

[Add contact information or links to community channels]

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contracts.
