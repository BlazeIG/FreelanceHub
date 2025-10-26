# FreelanceHub 🌐💰

A decentralized freelance marketplace built on the Stacks blockchain, enabling trustless project-based work with Bitcoin-secured escrow payments.

## Overview

FreelanceHub eliminates traditional freelance platform overhead by leveraging smart contracts for transparent, secure transactions. Clients post projects with escrowed funds, talent submits bids with proposals, and payments are automatically released upon project completion—all secured by Bitcoin.

## Features

### For Clients
- **Post Projects** - Create project listings with requirements, budgets, and deadlines
- **Automatic Escrow** - Funds are securely held in smart contract
- **Review Bids** - Evaluate proposals from talented freelancers
- **Award Projects** - Select the best talent for your project
- **Release Payment** - Mark projects complete and automatically pay talent
- **Terminate & Refund** - Cancel open projects and receive full refund

### For Talent
- **Register Profile** - Build your on-chain professional identity
- **Browse Projects** - Discover opportunities matching your expertise
- **Submit Bids** - Pitch with custom proposals and pricing
- **Earn in STX** - Receive payments directly in STX tokens
- **Track Success** - Monitor completed projects and earnings on-chain

### Platform Features
- **Trustless Escrow** - Smart contract holds funds until project completion
- **Transparent Commission** - 2.5% platform fee (adjustable by admin)
- **On-Chain Reputation** - Track projects completed, earnings, and scores
- **Bitcoin Security** - Immutable payment records on Bitcoin
- **Fully Decentralized** - No single point of failure or censorship

## Smart Contract Functions

### Talent Management
- `register-talent` - Create talent profile with display name and bio
- `get-talent-profile` - Retrieve talent profile information

### Project Lifecycle
- `create-project` - Post new project with escrow
- `get-project` - Retrieve project details
- `terminate-project` - Cancel project and refund escrow (open projects only)
- `finalize-project` - Mark project complete and release payment

### Bidding System
- `submit-bid` - Submit bid with proposal and quoted price
- `get-bid` - Retrieve bid details
- `check-bid-exists` - Verify if talent has bid on project
- `award-project` - Select winning talent (clients only)

### Platform Administration
- `get-commission-rate` - View current platform commission
- `update-commission` - Update platform commission (admin only)

## Project Workflow

1. **Client posts project** → STX locked in escrow
2. **Talent submits bids** → Proposals with custom pricing
3. **Client awards project** → Project status changes to "Work in Progress"
4. **Work is completed** → Client marks project finished
5. **Payment released** → Talent receives payment minus 2.5% commission
6. **Profile updated** → Talent's statistics updated on-chain

## Project States

- `STATE-ACCEPTING-BIDS (1)` - Open for bid submissions
- `STATE-WORK-IN-PROGRESS (2)` - Talent selected, work ongoing
- `STATE-FINISHED (3)` - Project completed, payment released
- `STATE-TERMINATED (4)` - Project cancelled by client

## Usage Examples

### Creating a Talent Profile

```clarity
(contract-call? .freelancehub register-talent "john-designer" u"UX/UI designer with 7 years experience")
```

### Posting a Project

```clarity
;; Post project with 1500 STX budget, deadline at block 110000
(contract-call? .freelancehub create-project 
  "Mobile App Redesign" 
  u"Need modern UI redesign for iOS/Android app"
  u1500000000 ;; 1500 STX in micro-STX
  u110000)
```

### Submitting a Bid

```clarity
(contract-call? .freelancehub submit-bid 
  u1 
  u"I've redesigned 15+ mobile apps with 4.8★ average rating" 
  u1200000000) ;; Bidding 1200 STX
```

### Finalizing a Project

```clarity
;; Client releases payment to talent
(contract-call? .freelancehub finalize-project u1)
```

## Security Considerations

- **Escrow Protection** - Funds locked in contract until completion
- **Authorization Controls** - Only clients can finalize/terminate their projects
- **Anti-Spam** - Talent cannot submit duplicate bids
- **Commission Caps** - Platform fee limited to maximum 10%
- **Immutable Records** - All transactions permanently recorded on Bitcoin

## Roadmap

- [ ] Milestone-based payment releases
- [ ] Dispute arbitration system
- [ ] Rating and review mechanism
- [ ] Multi-signature project approvals
- [ ] NFT-based credentials and portfolios
- [ ] Cross-chain payment options (Bitcoin L1)
- [ ] DAO governance for platform parameters

## Contributing

We welcome contributions! Please follow these steps:

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/innovative-feature`)
3. Commit your changes (`git commit -m 'Add innovative feature'`)
4. Push to the branch (`git push origin feature/innovative-feature`)
5. Open a Pull Request
