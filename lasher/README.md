# FlashStack 

A decentralized flash loan protocol built on Stacks, enabling atomic borrowing and repayment of sBTC and STX for arbitrage, liquidations, and DeFi operations.

## Overview

FlashStack allows users to borrow large amounts of cryptocurrency without collateral, as long as the borrowed amount plus a small fee is repaid within the same transaction block. This enables sophisticated DeFi strategies like arbitrage across DEXs, collateral swapping, and liquidation operations.

## Features

- **Uncollateralized Loans**: Borrow any amount up to available liquidity without collateral
- **0.09% Fee**: Competitive flash loan fee (9 basis points)
- **Atomic Transactions**: Loans must be repaid in the same transaction
- **Liquidity Provision**: Earn fees by providing liquidity to the protocol
- **Security Features**: Built-in pause mechanism and emergency controls
- **Transparent**: All operations are on-chain and verifiable

## How It Works

1. **Liquidity Providers** deposit STX into the FlashStack pool
2. **Borrowers** request a flash loan through the `execute-flash-loan` function
3. The protocol transfers the requested amount to the borrower's contract
4. The borrower executes their strategy (arbitrage, liquidation, etc.)
5. The borrower repays the loan + fee in the same transaction
6. Fees are distributed to liquidity providers proportionally

## Smart Contract Functions

### For Liquidity Providers

#### `add-liquidity (amount uint)`
Deposit STX into the liquidity pool to earn fees from flash loans.

```clarity
(contract-call? .flashstack add-liquidity u1000000)
```

#### `remove-liquidity (amount uint)`
Withdraw your deposited STX from the pool (only when no active loans).

```clarity
(contract-call? .flashstack remove-liquidity u500000)
```

#### `claim-rewards ()`
Claim accumulated fees from flash loans.

```clarity
(contract-call? .flashstack claim-rewards)
```

### For Borrowers

#### `execute-flash-loan (amount uint, borrower-contract principal)`
Execute a flash loan. Your contract must implement the callback to use the borrowed funds.

```clarity
(contract-call? .flashstack execute-flash-loan u5000000 .my-arbitrage-contract)
```

### Read-Only Functions

- `get-total-liquidity`: Returns total STX in the pool
- `get-available-liquidity`: Returns STX available for borrowing
- `get-provider-balance (principal)`: Returns a provider's deposited amount
- `get-provider-rewards (principal)`: Returns unclaimed rewards
- `calculate-flash-loan-fee (amount)`: Calculate fee for a given loan amount
- `get-total-fees-collected`: Returns total fees collected by protocol
- `is-loan-active`: Check if a loan is currently in progress
- `is-protocol-paused`: Check if protocol is paused

## Fee Structure

- **Flash Loan Fee**: 0.09% (9 basis points)
- Fees are automatically distributed to liquidity providers proportionally to their share of the pool

## Use Cases

### Arbitrage
Exploit price differences between DEXs without needing capital upfront.

### Liquidations
Liquidate undercollateralized positions and profit from liquidation bonuses.

### Collateral Swapping
Swap collateral types in lending protocols atomically without needing to close positions.

### Self-Liquidation
Unwind your own positions more efficiently by flash loaning the repayment amount.

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Familiarity with DeFi concepts

### Installation

```bash
# Clone the repository
git clone https://github.com/stella24522/FlashStack.git
cd flashstack

# Check Clarinet setup
clarinet --version

# Run tests
clarinet test

# Check contract
clarinet check
```

### Deployment

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Building a Flash Loan Borrower Contract

Your borrower contract must follow this pattern:

```clarity
(define-public (execute-arbitrage)
    (let
        (
            (loan-amount u1000000)
        )
        ;; Request flash loan
        (try! (contract-call? .flashstack execute-flash-loan 
            loan-amount 
            (as-contract tx-sender)
        ))
        
        ;; Your arbitrage logic here
        ;; 1. Use borrowed funds
        ;; 2. Execute trades
        ;; 3. Ensure you have loan + fee to repay
        
        ;; Transfer repayment back to FlashStack
        (let
            (
                (fee (unwrap-panic (contract-call? .flashstack calculate-flash-loan-fee loan-amount)))
                (total-repayment (+ loan-amount fee))
            )
            (try! (stx-transfer? total-repayment tx-sender .flashstack))
        )
        
        (ok true)
    )
)
```

## Security Considerations

- Flash loans must be repaid in the same transaction or they will revert
- Always calculate and account for the 0.09% fee
- Protocol has pause functionality for emergency situations
- Liquidity providers should understand smart contract risks


Key test scenarios covered:
- Adding and removing liquidity
- Executing flash loans
- Fee calculations
- Repayment verification
- Edge cases and error handling

## Roadmap

- [ ] Multi-asset support (sBTC, other SIP-010 tokens)
- [ ] Dynamic fee adjustment based on utilization
- [ ] Flash loan aggregator integration
- [ ] Governance token for protocol decisions
- [ ] Advanced fee distribution mechanisms
- [ ] Integration with major Stacks DEXs