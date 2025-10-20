# StagedPay

A multi-stage invoice payment system built on the Stacks blockchain that enables conditional payment releases with performance tracking and metrics.

## Overview

StagedPay is a smart contract solution designed to facilitate trust and transparency in contractor-client relationships by breaking down large invoices into manageable stages. Each stage can be independently approved, tracked, and paid based on completion and performance criteria.

## Features

- **Multi-Stage Invoice Management**: Create invoices divided into multiple payment stages
- **Conditional Payment Releases**: Each stage requires client approval before payment
- **Performance Tracking**: Record and track performance scores for each completed stage (0-100 scale)
- **Client Satisfaction Metrics**: Collect overall satisfaction ratings for completed invoices
- **Transparent Payment Flow**: All transactions recorded on the Stacks blockchain
- **Stage-Specific Triggers**: Define custom trigger conditions for each stage
- **Completion Tracking**: Automatic invoice completion detection and metrics updates
- **Payment History**: Full audit trail of approvals, rejections, and payments

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v3
- **Contract Version**: 1.0.0
- **Payment Token**: STX (Stacks native token)

### Data Structures

**Invoice Structure**:
- Client and contractor principals
- Total amount and paid amount tracking
- Stage count and completion status
- Creation timestamp

**Stage Structure**:
- Amount and description
- Status (pending, approved, paid, rejected)
- Trigger conditions
- Performance scores
- Approval and payment timestamps

**Performance Metrics**:
- Average performance score
- On-time stage completion count
- Total stages completed
- Client satisfaction score

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed on your system
- Node.js (v14 or higher) for testing utilities
- A Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd StagedPay
```

2. Navigate to the contract directory:
```bash
cd StagedPay_contract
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

### Creating an Invoice

```clarity
;; Client creates a new invoice for a contractor
;; Parameters: contractor address, total amount (in microSTX), number of stages
(contract-call? .StagedPay create-invoice 'ST1CONTRACTOR... u10000000 u3)
;; Returns: (ok u1) - the invoice ID
```

### Adding a Stage to an Invoice

```clarity
;; Client adds a stage to invoice #1
;; Parameters: invoice-id, stage-id, amount, description, trigger-condition
(contract-call? .StagedPay add-stage
    u1
    u1
    u3000000
    "Initial design phase"
    "Design mockups delivered")
;; Returns: (ok true)
```

### Approving a Completed Stage

```clarity
;; Client approves stage completion with performance score
;; Parameters: invoice-id, stage-id, performance-score (0-100)
(contract-call? .StagedPay approve-stage u1 u1 u85)
;; Returns: (ok true)
```

### Releasing Payment

```clarity
;; Client releases payment for approved stage
;; Parameters: invoice-id, stage-id
(contract-call? .StagedPay release-payment u1 u1)
;; Returns: (ok true)
;; Note: Automatically transfers STX from client to contractor
```

### Rejecting a Stage

```clarity
;; Client rejects a stage that doesn't meet requirements
;; Parameters: invoice-id, stage-id
(contract-call? .StagedPay reject-stage u1 u1)
;; Returns: (ok true)
```

### Setting Client Satisfaction

```clarity
;; After invoice completion, client can rate satisfaction
;; Parameters: invoice-id, satisfaction-score (0-100)
(contract-call? .StagedPay set-client-satisfaction u1 u90)
;; Returns: (ok true)
```

### Querying Invoice Data

```clarity
;; Get invoice details
(contract-call? .StagedPay get-invoice u1)

;; Get specific stage details
(contract-call? .StagedPay get-stage u1 u1)

;; Get invoice metrics
(contract-call? .StagedPay get-invoice-metrics u1)

;; Get completion percentage
(contract-call? .StagedPay get-completion-percentage u1)
```

## Contract Functions Documentation

### Public Functions

#### `create-invoice`
Creates a new invoice with specified stages.
- **Parameters**:
  - `contractor` (principal): Address of the contractor
  - `total-amount` (uint): Total invoice amount in microSTX
  - `stage-count` (uint): Number of stages for this invoice
- **Returns**: `(response uint uint)` - Invoice ID on success
- **Access**: Any user (becomes the client)

#### `add-stage`
Adds a payment stage to an existing invoice.
- **Parameters**:
  - `invoice-id` (uint): The invoice identifier
  - `stage-id` (uint): Stage number (1 to stage-count)
  - `amount` (uint): Payment amount for this stage in microSTX
  - `description` (string-ascii 256): Stage description
  - `trigger-condition` (string-ascii 128): Completion criteria
- **Returns**: `(response bool uint)` - Success status
- **Access**: Invoice client only

#### `approve-stage`
Approves a completed stage with performance rating.
- **Parameters**:
  - `invoice-id` (uint): The invoice identifier
  - `stage-id` (uint): Stage to approve
  - `performance-score` (uint): Score from 0-100
- **Returns**: `(response bool uint)` - Success status
- **Access**: Invoice client only

#### `release-payment`
Releases payment for an approved stage.
- **Parameters**:
  - `invoice-id` (uint): The invoice identifier
  - `stage-id` (uint): Stage to pay
- **Returns**: `(response bool uint)` - Success status
- **Access**: Invoice client only
- **Note**: Transfers STX from client to contractor

#### `reject-stage`
Rejects a stage that doesn't meet requirements.
- **Parameters**:
  - `invoice-id` (uint): The invoice identifier
  - `stage-id` (uint): Stage to reject
- **Returns**: `(response bool uint)` - Success status
- **Access**: Invoice client only

#### `set-client-satisfaction`
Records client satisfaction score for completed invoice.
- **Parameters**:
  - `invoice-id` (uint): The invoice identifier
  - `satisfaction-score` (uint): Score from 0-100
- **Returns**: `(response bool uint)` - Success status
- **Access**: Invoice client only
- **Requirement**: Invoice must be completed

#### `update-metrics-after-payment`
Updates performance metrics after stage payment.
- **Parameters**:
  - `invoice-id` (uint): The invoice identifier
- **Returns**: `(response bool uint)` - Success status
- **Access**: Invoice client only

### Read-Only Functions

#### `get-invoice`
Retrieves invoice details.
- **Parameters**: `invoice-id` (uint)
- **Returns**: `(optional {...})` - Invoice data or none

#### `get-stage`
Retrieves stage details.
- **Parameters**: `invoice-id` (uint), `stage-id` (uint)
- **Returns**: `(optional {...})` - Stage data or none

#### `get-invoice-metrics`
Retrieves performance metrics for an invoice.
- **Parameters**: `invoice-id` (uint)
- **Returns**: `(optional {...})` - Metrics data or none

#### `get-invoice-nonce`
Gets the current invoice counter.
- **Returns**: `uint` - Current invoice count

#### `get-completion-percentage`
Calculates invoice completion percentage.
- **Parameters**: `invoice-id` (uint)
- **Returns**: `(response uint uint)` - Percentage (0-100)

## Deployment Guide

### Deploy to Devnet

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract StagedPay contracts/StagedPay.clar
```

### Deploy to Testnet

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Deploy to Mainnet

1. Review and update `settings/Mainnet.toml` with production settings

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

## Security Notes

### Best Practices

1. **Client Fund Management**: Ensure the client has sufficient STX balance before creating invoices and releasing payments
2. **Stage Validation**: Always verify stage amounts sum to the total invoice amount
3. **Authorization Checks**: All state-changing functions verify caller authorization
4. **Performance Scores**: Scores are capped at 100 to prevent invalid data

### Error Codes

- `u100`: Owner only operation
- `u101`: Invoice or stage not found
- `u102`: Unauthorized access
- `u103`: Stage already exists
- `u104`: Invalid stage ID
- `u105`: Stage not ready for requested operation
- `u106`: Insufficient funds
- `u107`: Stage already paid
- `u108`: Invoice already completed (or required to be completed)
- `u109`: Invalid amount or score value
- `u110`: STX transfer failed

### Known Limitations

1. **No Escrow**: Payments are transferred directly; consider implementing escrow functionality for added security
2. **No Dispute Resolution**: The contract doesn't include built-in arbitration mechanisms
3. **Stage Sequence**: Stages can be approved/paid in any order - implement ordering logic if sequential completion is required
4. **No Refunds**: Once paid, stages cannot be refunded through the contract
5. **Manual Metrics**: Performance metrics require manual updates via `update-metrics-after-payment`

### Recommendations

- Test thoroughly on devnet and testnet before mainnet deployment
- Implement comprehensive integration tests for all payment workflows
- Consider adding time-based stage deadlines for automated tracking
- Add events/logging for better off-chain monitoring
- Implement access control for metric updates
- Consider adding a dispute resolution mechanism
- Add escrow functionality for holding funds until stage approval

## Workflow Example

1. **Client creates invoice**: `create-invoice` with contractor address, total amount, and stage count
2. **Client defines stages**: Multiple `add-stage` calls to define each payment milestone
3. **Contractor completes work**: Off-chain work completion
4. **Client reviews and approves**: `approve-stage` with performance score
5. **Client releases payment**: `release-payment` transfers STX to contractor
6. **Repeat steps 3-5**: For each remaining stage
7. **Invoice auto-completes**: When paid amount equals total amount
8. **Client rates satisfaction**: `set-client-satisfaction` for final feedback

## Contributing

Contributions are welcome! Please ensure all tests pass and follow Clarity best practices.

## License

This project is provided as-is for educational and commercial use.

## Support

For issues, questions, or contributions, please open an issue in the repository.
