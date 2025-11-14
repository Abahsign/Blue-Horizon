# Marine Conservation Alliance DAO

A decentralized autonomous organization built on the Stacks blockchain for coordinating ocean cleanup initiatives, managing researcher credentials, funding expeditions, and distributing impact-based rewards.

## Overview

The Marine Conservation Alliance DAO enables a community of marine researchers and conservationists to collectively fund and manage ocean cleanup projects through a transparent, blockchain-based governance system. The smart contract handles researcher onboarding, expedition lifecycle management, contribution tracking, and democratic decision-making.

## Features

### Researcher Management
- Register new researchers with assigned impact credits
- Track cumulative funding contributions
- Maintain active/inactive status
- Prevent duplicate registrations
- Enforce minimum researcher thresholds

### Expedition System
- Create marine cleanup expeditions with funding goals
- Multi-phase lifecycle: FUNDING, ACTIVE
- Track contributions from multiple researchers
- Record and measure environmental impact
- Set expedition deadlines and duration limits
- Distribute rewards based on contributions

### Governance Framework
- Propose decisions for alliance management
- Credit-weighted voting system
- Multiple decision types supported:
  - ADD_MEMBER: Onboard new researchers
  - REMOVE_MEMBER: Remove researcher access
  - FUND_ALLOCATION: Allocate resources
  - POLICY_CHANGE: Modify alliance policies
  - OTHER: General proposals
- Time-bound voting windows (1008 blocks)
- Prevent duplicate votes

### Impact Rewards
- Calculate proportional reward shares
- Track total impact achieved per expedition
- Prevent double distribution
- Transparent ledger system

## Contract Constants

```clarity
minimum-researcher-threshold: 3
maximum-individual-impact-share: 40%
decision-voting-window: 1008 blocks
maximum-expedition-duration: 52560 blocks
```

## Core Functions

### Public Functions

**Researcher Operations**
- `onboard-new-researcher(researcher-principal, initial-impact-credits)` - Register a new researcher
- `remove-researcher-access(target-researcher)` - Deactivate a researcher (founder only)

**Expedition Operations**
- `initialize-marine-expedition(title, objectives, funding, impact, duration)` - Create new expedition
- `contribute-to-expedition(expedition-id, funding-amount)` - Fund an expedition
- `record-expedition-impact(expedition-id, impact-achieved)` - Record impact results
- `distribute-expedition-rewards(expedition-id)` - Distribute rewards to contributors

**Governance Operations**
- `propose-alliance-decision(headline, rationale, classification, target, amount)` - Create proposal
- `submit-decision-vote(decision-id, vote-affirmative)` - Vote on proposals

### Read-Only Functions

- `get-researcher-profile(researcher-principal)` - Get researcher details
- `get-expedition-details(expedition-id)` - Get expedition information
- `get-expedition-impact-summary(expedition-id)` - Get impact metrics
- `get-researcher-contribution-details(expedition-id, researcher)` - Get contribution data
- `get-decision-details(decision-id)` - Get governance proposal details
- `get-alliance-statistics()` - Get overall alliance statistics
- `verify-researcher-voting-status(researcher-principal)` - Check voting eligibility
- `calculate-researcher-reward-share(expedition-id, researcher)` - Calculate reward percentage
- `calculate-total-decision-votes(decision-id)` - Get total votes for decision

## Data Structures

### Maps
- `ocean-researcher-database` - Researcher profiles and credentials
- `marine-expedition-catalog` - Expedition details and status
- `expedition-impact-ledger` - Impact tracking and rewards
- `researcher-expedition-contributions` - Individual contributions
- `alliance-governance-decisions` - Governance proposals
- `researcher-voting-records` - Voting history

### Variables
- `next-expedition-sequence` - Auto-incrementing expedition ID
- `next-decision-sequence` - Auto-incrementing decision ID
- `active-researcher-count` - Number of active researchers
- `total-impact-credits-issued` - Total credits in circulation
- `alliance-resource-pool` - Available resources

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u1 | ERR-PERMISSION-DENIED | Unauthorized action |
| u2 | ERR-RESEARCHER-NOT-REGISTERED | Researcher not found |
| u3 | ERR-RESEARCHER-DUPLICATE | Researcher already exists |
| u4 | ERR-INSUFFICIENT-RESOURCES | Not enough resources |
| u5 | ERR-INVALID-QUANTITY | Invalid amount provided |
| u6 | ERR-EXPEDITION-NOT-FOUND | Expedition doesn't exist |
| u7 | ERR-EXPEDITION-DUPLICATE | Expedition already exists |
| u8 | ERR-EXPEDITION-NOT-OPERATIONAL | Wrong expedition phase |
| u9 | ERR-INVALID-IMPACT-RATIO | Impact share exceeds limit |
| u10 | ERR-REWARD-CLAIM-BLOCKED | Cannot claim rewards |
| u11 | ERR-VOTING-WINDOW-CLOSED | Voting period ended |
| u12 | ERR-VOTE-ALREADY-CAST | Already voted |
| u13 | ERR-MINIMUM-RESEARCHERS-REQUIRED | Below minimum threshold |
| u14 | ERR-VALIDATION-FAILED | Validation check failed |
| u15 | ERR-STRING-BOUNDS-EXCEEDED | String length invalid |

## Security Features

- Founder-only administrative functions
- Permission checks on all state-changing operations
- Overflow/underflow protection on arithmetic operations
- Maximum impact share enforcement (40% cap)
- Minimum researcher threshold (3 researchers)
- String length validation
- Duplicate prevention mechanisms
- Status verification before operations

## Validation Rules

**String Lengths**
- Expedition titles: 1-50 characters
- Mission objectives: 1-200 characters
- Decision headlines: 1-100 characters
- Decision rationale: 1-300 characters

**Numeric Constraints**
- Expedition duration: 1 to 52,560 blocks
- Impact credits: Must be positive
- Funding amounts: Must be positive
- Maximum individual impact share: 40%

## Usage Examples

### Register a Researcher
```clarity
(contract-call? .marine-conservation-dao onboard-new-researcher 'ST1RESEARCHER 100)
```

### Create an Expedition
```clarity
(contract-call? .marine-conservation-dao initialize-marine-expedition 
  "Pacific Plastic Cleanup" 
  "Remove microplastics from Pacific Ocean region using advanced filtration" 
  u10000 
  u500 
  u5000)
```

### Fund an Expedition
```clarity
(contract-call? .marine-conservation-dao contribute-to-expedition u1 u5000)
```

### Propose a Decision
```clarity
(contract-call? .marine-conservation-dao propose-alliance-decision 
  "Add New Marine Biologist" 
  "Proposal to add Dr. Smith with expertise in coral reef restoration" 
  "ADD_MEMBER" 
  (some 'ST1NEWRESEARCHER) 
  none)
```

### Vote on a Proposal
```clarity
(contract-call? .marine-conservation-dao submit-decision-vote u1 true)
```

## Development

### Prerequisites
- Clarity CLI
- Stacks blockchain node
- Clarinet (for testing)

### Testing
Run the test suite to verify all functionality:
- Researcher registration and removal
- Expedition lifecycle (creation, funding, completion)
- Contribution tracking
- Reward calculations
- Governance voting
- Edge cases and error handling

### Deployment
Deploy to Stacks mainnet or testnet using Clarinet or Hiro Wallet.
