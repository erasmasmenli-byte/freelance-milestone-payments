
A decentralized payment escrow system built on Stacks blockchain that enables secure, milestone-based payments between clients and freelancers.

## Overview

This smart contract provides a trustless payment infrastructure where clients can fund projects, freelancers submit deliverables for specific milestones, and payments are released only after client approval. The system protects both parties by holding funds in escrow and ensuring transparent, verifiable payment conditions.

## Core Features

### Project Management
- Clients create projects with defined budget and milestone structure
- Each project tracks total funding, milestones completed, and current status
- Projects can be cancelled by clients before any milestone approvals
- Automatic fund release upon milestone approval

### Milestone Tracking
- Each milestone has a unique identifier, description, and payment amount
- Freelancers submit deliverables with proof-of-work URLs
- Clients review and approve/reject submissions
- Rejected milestones can be resubmitted with revisions

### Payment Security
- Funds held in contract escrow until milestone approval
- Client must deposit full project amount upfront
- Automatic transfer to freelancer upon approval
- Dispute resolution through milestone rejection mechanism

### Status Management
- Projects: active, completed, cancelled
- Milestones: pending, submitted, approved, rejected

## Contract Functions

### Write Functions

**create-project** - Client creates a new project
- Parameters: project-id, freelancer principal, total-amount, milestone-count
- Requires: STX deposit equal to total-amount
- Returns: Success or error code

**add-milestone** - Add milestone details to a project
- Parameters: project-id, milestone-id, description, amount
- Only callable by project client
- Returns: Success or error code

**submit-milestone** - Freelancer submits completed work
- Parameters: project-id, milestone-id, deliverable-url
- Updates milestone status to submitted
- Returns: Success or error code

**approve-milestone** - Client approves and releases payment
- Parameters: project-id, milestone-id
- Transfers funds to freelancer
- Returns: Success or error code

**reject-milestone** - Client rejects submitted work
- Parameters: project-id, milestone-id, feedback
- Allows freelancer to revise and resubmit
- Returns: Success or error code

**cancel-project** - Client cancels project before any approvals
- Parameters: project-id
- Refunds remaining funds to client
- Returns: Success or error code

### Read-Only Functions

**get-project** - Retrieve project details
**get-milestone** - Retrieve milestone information
**get-project-status** - Check current project status
**calculate-remaining-funds** - Calculate unallocated project funds

## Usage Example

```clarity
;; 1. Client creates project for 1000 STX with 5 milestones
(contract-call? .freelance-milestone-payments create-project u1 'ST2FREELANCER... u1000000000 u5)

;; 2. Client adds milestone details
(contract-call? .freelance-milestone-payments add-milestone u1 u1 "Website wireframes" u200000000)

;; 3. Freelancer submits deliverable
(contract-call? .freelance-milestone-payments submit-milestone u1 u1 "https://drive.example.com/wireframes")

;; 4. Client approves and payment releases automatically
(contract-call? .freelance-milestone-payments approve-milestone u1 u1)
```

## Error Codes

- `err-not-authorized (u100)` - Caller lacks permission
- `err-project-not-found (u101)` - Project doesn't exist
- `err-milestone-not-found (u102)` - Milestone doesn't exist
- `err-invalid-status (u103)` - Operation not allowed in current status
- `err-insufficient-funds (u104)` - Inadequate balance for operation
- `err-transfer-failed (u105)` - STX transfer unsuccessful
- `err-already-exists (u106)` - Resource already created
- `err-invalid-amount (u107)` - Amount validation failed
- `err-invalid-milestone (u108)` - Milestone validation failed

## Security Considerations

- All funds must be deposited upfront by client
- Only project participants can modify their respective data
- Milestone amounts must sum to total project budget
- Status checks prevent invalid state transitions
- Automatic validation of all monetary operations

## Development

Built with Clarinet and Clarity smart contract language.

### Prerequisites
- Clarinet CLI
- Stacks blockchain wallet

### Testing
```bash
clarinet check
clarinet test
```

## License

MIT License
