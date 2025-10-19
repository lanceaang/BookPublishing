# BookPublishing Smart Contract

A multi-signature wallet smart contract built on the Stacks blockchain for managing publishing advances that require approval from both authors and publishers before execution.

## Overview

BookPublishing is a Clarity smart contract that facilitates transparent and secure management of publishing advance payments. The contract implements a dual-signature approval mechanism where both the author and publisher must approve an advance request before funds can be transferred. This ensures mutual agreement and reduces disputes in publishing relationships.

## Features

- **Multi-Signature Approval**: Requires both author and publisher approval before executing advance payments
- **Role-Based Access Control**: Separate registration and authorization for authors and publishers
- **Advance Request Management**: Create, approve, reject, and execute publishing advance requests
- **Fund Management**: Secure deposit and withdrawal mechanisms for STX tokens
- **Transparent Tracking**: Complete audit trail of all advances with status tracking
- **Rejection Mechanism**: Either party can reject an advance request
- **Balance Verification**: Built-in checks to ensure sufficient contract balance before execution
- **Immutable Records**: Once executed or rejected, advances cannot be modified

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity (Version 2)
- **Epoch**: 2.5
- **Token Standard**: STX (native Stacks token)
- **Contract Version**: 1.0.0

## Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a CLI tool
- [Stacks Wallet](https://www.hiro.so/wallet) - For mainnet/testnet interactions
- Node.js (v14 or higher) - For development tools

## Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd BookPublishing
```

2. Navigate to the contract directory:
```bash
cd BookPublishing_contract
```

3. Install dependencies (if using TypeScript tests):
```bash
npm install
```

4. Verify the contract setup:
```bash
clarinet check
```

## Contract Architecture

### Data Structures

#### Advances Map
Stores all publishing advance requests with the following structure:
- `author`: Principal address of the author
- `publisher`: Principal address of the publisher
- `amount`: Advance amount in microSTX
- `description`: Text description of the advance (max 256 characters)
- `author-approved`: Boolean flag for author approval
- `publisher-approved`: Boolean flag for publisher approval
- `executed`: Boolean flag indicating if payment was executed
- `rejected`: Boolean flag indicating if advance was rejected
- `created-at`: Block height when advance was created

#### Registration Maps
- `registered-authors`: Tracks authorized author principals
- `registered-publishers`: Tracks authorized publisher principals

### Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | err-owner-only | Operation requires contract owner privileges |
| u101 | err-not-authorized | Caller is not authorized for this operation |
| u102 | err-invalid-advance | Advance ID does not exist |
| u103 | err-already-approved | Party has already approved this advance |
| u104 | err-already-rejected | Advance has already been rejected |
| u105 | err-not-approved | Required approvals not obtained |
| u106 | err-already-executed | Advance has already been executed |
| u107 | err-insufficient-balance | Contract has insufficient STX balance |
| u108 | err-transfer-failed | STX transfer operation failed |
| u109 | err-invalid-amount | Amount must be greater than zero |

## Usage Examples

### 1. Register an Author (Contract Owner Only)

```clarity
(contract-call? .BookPublishing register-author 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### 2. Register a Publisher (Contract Owner Only)

```clarity
(contract-call? .BookPublishing register-publisher 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### 3. Deposit STX into the Contract

```clarity
(contract-call? .BookPublishing deposit u1000000)
```
Deposits 1 STX (1,000,000 microSTX) into the contract.

### 4. Create a Publishing Advance Request

```clarity
(contract-call? .BookPublishing create-advance
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; author
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; publisher
  u5000000                                      ;; 5 STX advance
  "Advance for upcoming novel manuscript"      ;; description
)
```

Returns: `(ok u0)` - The advance ID

### 5. Author Approves the Advance

```clarity
(contract-call? .BookPublishing author-approve u0)
```
Must be called by the author specified in the advance.

### 6. Publisher Approves the Advance

```clarity
(contract-call? .BookPublishing publisher-approve u0)
```
Must be called by the publisher specified in the advance.

### 7. Execute the Advance Payment

```clarity
(contract-call? .BookPublishing execute-advance u0)
```
Can be called by anyone once both parties have approved. Transfers funds to the author.

### 8. Reject an Advance

```clarity
(contract-call? .BookPublishing reject-advance u0)
```
Can be called by either the author or publisher to reject the advance.

### 9. Query Advance Details

```clarity
(contract-call? .BookPublishing get-advance u0)
```

Returns complete advance information including approval status.

### 10. Check Contract Balance

```clarity
(contract-call? .BookPublishing get-contract-balance)
```

Returns the current STX balance held by the contract.

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**register-author**
```clarity
(define-public (register-author (author principal)) ...)
```
- **Access**: Contract owner only
- **Purpose**: Register an authorized author
- **Parameters**: `author` - Principal address to register
- **Returns**: `(ok bool)`

**register-publisher**
```clarity
(define-public (register-publisher (publisher principal)) ...)
```
- **Access**: Contract owner only
- **Purpose**: Register an authorized publisher
- **Parameters**: `publisher` - Principal address to register
- **Returns**: `(ok bool)`

#### Advance Management Functions

**create-advance**
```clarity
(define-public (create-advance (author principal) (publisher principal) (amount uint) (description (string-ascii 256))) ...)
```
- **Access**: Public (requires registered author and publisher)
- **Purpose**: Create a new publishing advance request
- **Parameters**:
  - `author` - Registered author principal
  - `publisher` - Registered publisher principal
  - `amount` - Advance amount in microSTX (must be > 0)
  - `description` - Text description (max 256 ASCII characters)
- **Returns**: `(ok uint)` - The advance ID
- **Validations**:
  - Amount must be greater than zero
  - Author must be registered
  - Publisher must be registered

**author-approve**
```clarity
(define-public (author-approve (advance-id uint)) ...)
```
- **Access**: Author specified in the advance
- **Purpose**: Author approves the advance request
- **Parameters**: `advance-id` - ID of the advance to approve
- **Returns**: `(ok bool)`
- **Validations**:
  - Caller must be the advance's author
  - Advance must not be executed
  - Advance must not be rejected
  - Author must not have already approved

**publisher-approve**
```clarity
(define-public (publisher-approve (advance-id uint)) ...)
```
- **Access**: Publisher specified in the advance
- **Purpose**: Publisher approves the advance request
- **Parameters**: `advance-id` - ID of the advance to approve
- **Returns**: `(ok bool)`
- **Validations**:
  - Caller must be the advance's publisher
  - Advance must not be executed
  - Advance must not be rejected
  - Publisher must not have already approved

**reject-advance**
```clarity
(define-public (reject-advance (advance-id uint)) ...)
```
- **Access**: Author or publisher specified in the advance
- **Purpose**: Reject an advance request
- **Parameters**: `advance-id` - ID of the advance to reject
- **Returns**: `(ok bool)`
- **Validations**:
  - Caller must be either the author or publisher
  - Advance must not be executed
  - Advance must not already be rejected

**execute-advance**
```clarity
(define-public (execute-advance (advance-id uint)) ...)
```
- **Access**: Public (requires both approvals)
- **Purpose**: Execute the advance payment, transferring STX to the author
- **Parameters**: `advance-id` - ID of the advance to execute
- **Returns**: `(ok bool)`
- **Validations**:
  - Advance must not be executed
  - Advance must not be rejected
  - Both author and publisher must have approved
  - Contract must have sufficient balance

#### Fund Management Functions

**deposit**
```clarity
(define-public (deposit (amount uint)) ...)
```
- **Access**: Public
- **Purpose**: Deposit STX into the contract
- **Parameters**: `amount` - Amount in microSTX to deposit
- **Returns**: `(ok bool)`
- **Validations**: Amount must be greater than zero

**withdraw**
```clarity
(define-public (withdraw (amount uint) (recipient principal)) ...)
```
- **Access**: Contract owner only
- **Purpose**: Withdraw STX from the contract
- **Parameters**:
  - `amount` - Amount in microSTX to withdraw
  - `recipient` - Principal to receive the funds
- **Returns**: `(ok bool)`
- **Validations**:
  - Amount must be greater than zero
  - Contract must have sufficient balance

### Read-Only Functions

**get-advance**
```clarity
(define-read-only (get-advance (advance-id uint)) ...)
```
Returns the complete advance record or none if not found.

**is-registered-author**
```clarity
(define-read-only (is-registered-author (author principal)) ...)
```
Returns true if the principal is a registered author.

**is-registered-publisher**
```clarity
(define-read-only (is-registered-publisher (publisher principal)) ...)
```
Returns true if the principal is a registered publisher.

**get-advance-nonce**
```clarity
(define-read-only (get-advance-nonce) ...)
```
Returns the next available advance ID.

**get-contract-balance**
```clarity
(define-read-only (get-contract-balance) ...)
```
Returns the current STX balance of the contract.

**is-advance-approved**
```clarity
(define-read-only (is-advance-approved (advance-id uint)) ...)
```
Returns true if both author and publisher have approved the advance.

**get-contract-owner**
```clarity
(define-read-only (get-contract-owner) ...)
```
Returns the contract owner's principal address.

## Deployment Guide

### Local Development (Clarinet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL:
```clarity
(contract-call? .BookPublishing register-author tx-sender)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`:
```toml
[network]
name = "testnet"
```

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet before mainnet deployment

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the deployment plan carefully

5. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Steps

1. Register authorized authors and publishers
2. Fund the contract with STX for advance payments
3. Document the contract address for frontend integration
4. Set up monitoring for contract events and balance

## Testing

Run the contract tests using Clarinet:

```bash
# Run all tests
clarinet test

# Run with coverage
clarinet test --coverage

# Run specific test file
clarinet test tests/BookPublishing_test.ts
```

## Security Considerations

### Access Control
- Only the contract owner can register authors and publishers
- Authors and publishers can only approve their own advances
- Both parties must approve before execution
- Either party can reject an advance unilaterally

### Financial Safety
- Amount validation ensures no zero-value transactions
- Balance checks prevent over-spending
- Executed advances cannot be re-executed
- Rejected advances cannot be approved or executed

### Best Practices
1. **Register Participants**: Always register authors and publishers before creating advances
2. **Fund Management**: Maintain sufficient contract balance before creating advances
3. **Approval Workflow**: Ensure both parties review and approve advances independently
4. **Monitor Balance**: Regularly check contract balance using `get-contract-balance`
5. **Audit Trail**: Use `get-advance` to maintain records of all transactions
6. **Owner Key Security**: Protect the contract owner's private key as it controls registration and withdrawals

### Known Limitations
- No time-based expiration for advances (pending approvals remain indefinitely)
- No partial approval or milestone-based payments
- Single-currency support (STX only)
- No dispute resolution mechanism beyond rejection

### Audit Recommendations
- Review all advance requests before approval
- Verify author and publisher registration status
- Confirm contract balance before large advances
- Monitor for unauthorized registration attempts
- Implement frontend validation to complement contract checks

## Development Workflow

### Typical Flow for Publishing Advance

1. **Setup Phase**
   - Contract owner deploys the contract
   - Owner registers authorized authors
   - Owner registers authorized publishers
   - Participants deposit STX into the contract

2. **Advance Creation**
   - Authorized party creates advance request
   - System assigns unique advance ID

3. **Approval Phase**
   - Author reviews and approves (or rejects)
   - Publisher reviews and approves (or rejects)
   - Both approvals required to proceed

4. **Execution Phase**
   - Any party calls execute-advance
   - Contract verifies both approvals
   - STX transferred to author
   - Advance marked as executed

## Contributing

When contributing to this project:
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with detailed description

## License

Specify your license here (e.g., MIT, Apache 2.0, GPL)

## Support

For issues, questions, or contributions:
- Open an issue in the repository
- Review existing documentation
- Check Clarity language documentation: https://docs.stacks.co/clarity

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for smart contract execution.
