# VacationFund

A multi-signature wallet smart contract for family vacation savings requiring spouse consensus on the Stacks blockchain.

## Overview

VacationFund is a Clarity smart contract that enables two spouses to manage a shared vacation savings fund with built-in governance mechanisms. All withdrawals require approval from both spouses, ensuring mutual consent for fund disbursement. The contract provides a secure, transparent way for families to save together while maintaining shared control over their vacation budget.

## Features

- **Multi-Signature Wallet**: Requires both spouses to approve withdrawals before execution
- **Secure Deposits**: Either spouse can deposit STX into the shared fund
- **Proposal System**: Create withdrawal proposals with recipient, amount, and reason
- **Time-Limited Proposals**: Proposals expire after approximately 10 days (~1440 blocks)
- **Transparent Governance**: All proposals and approvals are recorded on-chain
- **Execution Control**: Withdrawals can only be executed after both spouses approve
- **Balance Tracking**: Real-time visibility of fund balance
- **Initialization Guard**: One-time setup prevents unauthorized modifications

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Contract Type**: Multi-signature wallet
- **Proposal Expiry**: 1440 blocks (~10 days, assuming 10-minute blocks)

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Only contract owner can perform this action |
| u101 | err-not-spouse | Caller is not a registered spouse |
| u102 | err-already-initialized | Contract has already been initialized |
| u103 | err-not-initialized | Contract has not been initialized yet |
| u104 | err-insufficient-balance | Insufficient funds in the contract |
| u105 | err-already-approved | Spouse has already approved this proposal |
| u106 | err-proposal-not-found | Proposal ID does not exist |
| u107 | err-proposal-expired | Proposal has passed its expiration block |
| u108 | err-proposal-already-executed | Proposal has already been executed |
| u109 | err-invalid-amount | Amount must be greater than zero |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Node.js](https://nodejs.org/) v16 or higher
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd VacationFund
```

2. Install dependencies:
```bash
cd VacationFund_contract
npm install
```

3. Verify the contract syntax:
```bash
clarinet check
```

## Usage

### Initialization

The contract must be initialized once by the contract owner to set the two spouse addresses:

```clarity
(contract-call? .VacationFund initialize 'SP1SPOUSE1ADDRESS 'SP2SPOUSE2ADDRESS)
```

### Depositing Funds

Either spouse can deposit STX into the vacation fund:

```clarity
(contract-call? .VacationFund deposit u1000000) ;; Deposit 1 STX (1,000,000 microSTX)
```

### Creating a Withdrawal Proposal

Any spouse can propose a withdrawal:

```clarity
(contract-call? .VacationFund propose-withdrawal
  'SP3RECIPIENTADDRESS
  u500000
  "Hotel booking for summer vacation")
;; Returns: (ok u0) where u0 is the proposal ID
```

### Approving a Proposal

The other spouse approves the proposal using its ID:

```clarity
(contract-call? .VacationFund approve-withdrawal u0)
```

### Executing a Withdrawal

Once both spouses have approved, either can execute the withdrawal:

```clarity
(contract-call? .VacationFund execute-withdrawal u0)
```

## Contract Functions

### Public Functions

#### `initialize`
```clarity
(define-public (initialize (s1 principal) (s2 principal)))
```
Initializes the contract with two spouse addresses. Can only be called once by the contract owner.

**Parameters:**
- `s1`: Principal address of spouse 1
- `s2`: Principal address of spouse 2

**Returns:** `(ok true)` on success

---

#### `deposit`
```clarity
(define-public (deposit (amount uint)))
```
Deposits STX into the vacation fund.

**Parameters:**
- `amount`: Amount in microSTX to deposit

**Returns:** Result of STX transfer

**Requirements:**
- Contract must be initialized
- Caller must be a registered spouse
- Amount must be greater than zero

---

#### `propose-withdrawal`
```clarity
(define-public (propose-withdrawal (recipient principal) (amount uint) (reason (string-ascii 256))))
```
Creates a new withdrawal proposal. The proposing spouse automatically approves it.

**Parameters:**
- `recipient`: Principal address to receive the funds
- `amount`: Amount in microSTX to withdraw
- `reason`: Description of the withdrawal (max 256 characters)

**Returns:** `(ok proposal-id)` with the new proposal ID

**Requirements:**
- Contract must be initialized
- Caller must be a registered spouse
- Amount must be greater than zero
- Amount must not exceed contract balance
- Proposal expires after 1440 blocks (~10 days)

---

#### `approve-withdrawal`
```clarity
(define-public (approve-withdrawal (proposal-id uint)))
```
Approves an existing withdrawal proposal.

**Parameters:**
- `proposal-id`: ID of the proposal to approve

**Returns:** `(ok true)` on success

**Requirements:**
- Contract must be initialized
- Caller must be a registered spouse
- Proposal must exist and not be executed
- Proposal must not be expired
- Caller must not have already approved

---

#### `execute-withdrawal`
```clarity
(define-public (execute-withdrawal (proposal-id uint)))
```
Executes a withdrawal proposal that has been approved by both spouses.

**Parameters:**
- `proposal-id`: ID of the proposal to execute

**Returns:** Result of STX transfer

**Requirements:**
- Contract must be initialized
- Caller must be a registered spouse
- Proposal must exist and not be executed
- Proposal must not be expired
- Both spouses must have approved

---

### Read-Only Functions

#### `get-spouses`
```clarity
(define-read-only (get-spouses))
```
Returns the addresses of both registered spouses.

**Returns:** `{ spouse1: (optional principal), spouse2: (optional principal) }`

---

#### `get-balance`
```clarity
(define-read-only (get-balance))
```
Returns the current STX balance of the contract.

**Returns:** `uint` - Balance in microSTX

---

#### `is-initialized`
```clarity
(define-read-only (is-initialized))
```
Checks if the contract has been initialized.

**Returns:** `bool`

---

#### `get-proposal`
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Retrieves details of a specific proposal.

**Parameters:**
- `proposal-id`: ID of the proposal

**Returns:** `(optional proposal-data)` containing:
- `proposer`: Address that created the proposal
- `recipient`: Address to receive funds
- `amount`: Amount in microSTX
- `reason`: Description of withdrawal
- `spouse1-approved`: Whether spouse 1 approved
- `spouse2-approved`: Whether spouse 2 approved
- `executed`: Whether the proposal has been executed
- `created-at`: Block height when created
- `expires-at`: Block height when it expires

---

#### `get-current-proposal-nonce`
```clarity
(define-read-only (get-current-proposal-nonce))
```
Returns the next proposal ID that will be assigned.

**Returns:** `uint`

---

#### `is-proposal-approved`
```clarity
(define-read-only (is-proposal-approved (proposal-id uint)))
```
Checks if a proposal has been approved by both spouses.

**Parameters:**
- `proposal-id`: ID of the proposal

**Returns:** `bool`

---

## Deployment

### Local Development (Clarinet)

1. Add the contract to your Clarinet project:
```bash
clarinet contract new VacationFund
```

2. Copy the contract code to `contracts/VacationFund.clar`

3. Test the contract:
```bash
cd VacationFund_contract
npm test
```

4. Deploy to local devnet:
```bash
clarinet integrate
```

### Testnet Deployment

1. Configure your testnet account in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployment apply --testnet
```

3. Initialize the contract with spouse addresses:
```bash
clarinet deployment execute --testnet
```

### Mainnet Deployment

1. Configure your mainnet account in `settings/Mainnet.toml`

2. Deploy to mainnet:
```bash
clarinet deployment apply --mainnet
```

3. Initialize the contract (ensure you have the correct spouse addresses):
```bash
clarinet deployment execute --mainnet
```

## Testing

The project uses Vitest with the Clarinet SDK for testing.

### Run Tests

```bash
cd VacationFund_contract
npm test
```

### Run Tests with Coverage

```bash
npm run test:report
```

### Watch Mode

```bash
npm run test:watch
```

## Security Considerations

### Best Practices

1. **Initialization**: The contract can only be initialized once. Ensure spouse addresses are correct before calling `initialize`.

2. **Proposal Expiry**: Proposals expire after ~10 days (1440 blocks). Execute approved proposals promptly.

3. **Dual Approval**: All withdrawals require both spouses to approve, preventing unilateral fund access.

4. **Amount Validation**: The contract validates that withdrawal amounts don't exceed the balance and are greater than zero.

5. **Execution Protection**: Proposals can only be executed once, preventing double-spending.

### Security Notes

- The contract owner is set at deployment and cannot be changed
- Only registered spouses can deposit, propose, approve, or execute withdrawals
- Proposals cannot be modified after creation - create a new proposal if changes are needed
- Expired proposals cannot be approved or executed
- Each spouse can only approve a proposal once

### Potential Risks

- **Loss of Access**: If either spouse loses access to their private keys, the fund becomes locked. Consider implementing a recovery mechanism or timelocked fallback in production.
- **Malicious Spouse**: A spouse could refuse to approve legitimate proposals. Consider adding arbitration mechanisms for production use.
- **Block Time Variance**: The 1440-block expiry assumes 10-minute blocks. Actual expiration time may vary based on network conditions.

## Workflow Example

Here's a complete workflow demonstrating the contract usage:

```clarity
;; 1. Owner initializes the contract
(contract-call? .VacationFund initialize 'SP1ALICE 'SP2BOB)

;; 2. Alice deposits 5 STX
(contract-call? .VacationFund deposit u5000000)

;; 3. Bob deposits 5 STX
(contract-call? .VacationFund deposit u5000000)

;; 4. Check balance (should be 10 STX)
(contract-call? .VacationFund get-balance)
;; Returns: u10000000

;; 5. Alice proposes a withdrawal for hotel booking
(contract-call? .VacationFund propose-withdrawal
  'SP3HOTEL
  u8000000
  "5-night hotel stay in Maui")
;; Returns: (ok u0)

;; 6. Check proposal status
(contract-call? .VacationFund get-proposal u0)

;; 7. Bob approves the proposal
(contract-call? .VacationFund approve-withdrawal u0)

;; 8. Check if fully approved
(contract-call? .VacationFund is-proposal-approved u0)
;; Returns: true

;; 9. Either spouse executes the withdrawal
(contract-call? .VacationFund execute-withdrawal u0)

;; 10. Check remaining balance (should be 2 STX)
(contract-call? .VacationFund get-balance)
;; Returns: u2000000
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

ISC

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Changelog

### Version 1.0.0
- Initial release
- Multi-signature wallet functionality
- Proposal system with dual approval
- Time-limited proposals
- Complete test suite
