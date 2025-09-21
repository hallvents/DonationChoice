# DonationChoice

DonationChoice is a philanthropic democracy platform for charitable fund allocation and impact-driven giving built on the Stacks blockchain. This smart contract enables democratic decision-making for charitable donations, allowing community members to propose charities, vote on proposals, and allocate funds transparently.

## Features

- **Democratic Governance**: Community-driven proposal and voting system for charity selection
- **Transparent Fund Management**: All donations and allocations are recorded on-chain
- **Weighted Voting**: Vote weight corresponds to member's deposited amount
- **Time-bound Voting**: 24-hour voting periods for each proposal
- **Secure Fund Handling**: STX deposits are held securely in the contract
- **Proposal Lifecycle**: Complete workflow from proposal creation to fund execution
- **Member Balance Tracking**: Individual member balance management
- **Charity Allocation Records**: Detailed tracking of executed donations

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 2
- **Epoch**: 2.5
- **Voting Period**: 144 blocks (~24 hours)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks smart contract development environment
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks CLI](https://docs.stacks.co/build-apps/stacks-cli)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd DonationChoice
```

2. Navigate to the contract directory:
```bash
cd DonationChoice_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### 1. Deposit Funds

Members must deposit STX to participate in the voting process:

```clarity
(contract-call? .DonationChoice deposit u1000000) ;; Deposit 1 STX (in microSTX)
```

### 2. Propose a Charity

Create a new charity proposal:

```clarity
(contract-call? .DonationChoice propose-charity
  "Local Food Bank"
  "Providing meals to families in need in our community"
  u500000) ;; Target 0.5 STX
```

### 3. Vote on Proposal

Vote on an active proposal:

```clarity
(contract-call? .DonationChoice vote-on-proposal
  u1          ;; proposal-id
  true        ;; vote-for (true for yes, false for no)
  u100000)    ;; vote-amount (0.1 STX worth of voting power)
```

### 4. Finalize Proposal

After voting period ends, finalize the proposal:

```clarity
(contract-call? .DonationChoice finalize-proposal u1)
```

### 5. Execute Approved Proposal

Allocate funds to approved charity:

```clarity
(contract-call? .DonationChoice execute-proposal u1)
```

## Contract Functions Documentation

### Public Functions

#### `deposit(amount: uint)`
Allows users to deposit STX to participate in the donation pool.
- **Parameters**: `amount` - Amount of microSTX to deposit
- **Returns**: `(response bool uint)`
- **Errors**: `ERR-INVALID-AMOUNT` if amount is 0

#### `propose-charity(charity-name: string-ascii 100, description: string-ascii 500, target-amount: uint)`
Create a new charity funding proposal.
- **Parameters**:
  - `charity-name` - Name of the charity (max 100 characters)
  - `description` - Description of the charity and funding purpose (max 500 characters)
  - `target-amount` - Target funding amount in microSTX
- **Returns**: `(response uint uint)` - Proposal ID on success
- **Errors**: `ERR-INVALID-AMOUNT` if any parameter is invalid

#### `vote-on-proposal(proposal-id: uint, vote-for: bool, vote-amount: uint)`
Vote on an active charity proposal.
- **Parameters**:
  - `proposal-id` - ID of the proposal to vote on
  - `vote-for` - true for yes, false for no
  - `vote-amount` - Amount of voting power to use (limited by member balance)
- **Returns**: `(response bool uint)`
- **Errors**: Multiple error conditions for invalid proposals, voting periods, etc.

#### `finalize-proposal(proposal-id: uint)`
Finalize a proposal after the voting period ends.
- **Parameters**: `proposal-id` - ID of the proposal to finalize
- **Returns**: `(response string-ascii 20 uint)` - Final status ("approved" or "rejected")
- **Errors**: `ERR-PROPOSAL-NOT-FOUND`, `ERR-PROPOSAL-NOT-ACTIVE`, `ERR-VOTING-ENDED`

#### `execute-proposal(proposal-id: uint)`
Execute an approved proposal and allocate funds.
- **Parameters**: `proposal-id` - ID of the approved proposal
- **Returns**: `(response bool uint)`
- **Errors**: `ERR-PROPOSAL-NOT-FOUND`, `ERR-PROPOSAL-NOT-ACTIVE`, `ERR-INSUFFICIENT-FUNDS`

### Read-Only Functions

#### `get-proposal(proposal-id: uint)`
Retrieve proposal details.
- **Returns**: Proposal data or none

#### `get-member-balance(member: principal)`
Get member's current balance.
- **Returns**: Balance in microSTX

#### `get-vote(proposal-id: uint, voter: principal)`
Get vote details for a specific voter and proposal.
- **Returns**: Vote data or none

#### `get-total-funds()`
Get total funds held in the contract.
- **Returns**: Total amount in microSTX

#### `get-proposal-counter()`
Get the current proposal counter.
- **Returns**: Number of proposals created

#### `is-voting-active(proposal-id: uint)`
Check if voting is currently active for a proposal.
- **Returns**: true if voting is active, false otherwise

#### `get-charity-allocation(proposal-id: uint)`
Get allocation details for executed proposals.
- **Returns**: Allocation data or none

## Error Codes

- `ERR-NOT-AUTHORIZED (100)` - Caller not authorized for action
- `ERR-ALREADY-VOTED (101)` - User has already voted on this proposal
- `ERR-PROPOSAL-NOT-FOUND (102)` - Proposal does not exist
- `ERR-VOTING-ENDED (103)` - Voting period has ended
- `ERR-INSUFFICIENT-FUNDS (104)` - Insufficient funds for operation
- `ERR-PROPOSAL-NOT-ACTIVE (105)` - Proposal is not in active state
- `ERR-INVALID-AMOUNT (106)` - Invalid amount specified

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
(contract-call? .DonationChoice deposit u1000000)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployments apply -p testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployments apply -p mainnet
```

## Testing

Run the test suite:

```bash
# Run all tests
npm test

# Run tests with coverage and cost analysis
npm run test:report

# Watch mode for development
npm run test:watch
```

## Security Notes

### Key Security Features

1. **Access Control**: Only depositing members can vote
2. **Vote Integrity**: One vote per member per proposal
3. **Time Limits**: Voting periods prevent indefinite proposals
4. **Fund Safety**: STX transfers are atomic and secure
5. **State Validation**: Comprehensive checks prevent invalid state transitions

### Security Considerations

- Ensure sufficient STX balance before depositing
- Proposals cannot be modified after creation
- Voting weight is tied to deposited amount
- Contract owner has no special privileges beyond deployment
- All fund movements are transparent and auditable

### Audit Status

This contract has not undergone a formal security audit. Use in production environments should be preceded by a comprehensive security review.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make changes and add tests
4. Run the test suite
5. Submit a pull request

## License

ISC License

## Support

For support and questions, please open an issue in the repository or contact the development team.