# CommunityCatalyst

A decentralized quadratic funding protocol built on Stacks blockchain for empowering community-driven initiatives.

## Overview

CommunityCatalyst implements quadratic funding (QF) to democratize resource allocation for community projects. By amplifying the voice of individual contributors through mathematical matching, the protocol ensures that community preferences drive funding decisions rather than wealthy donors alone.

## Key Features

- **Quadratic Funding Mechanism**: Matching funds are distributed based on the square root of contributor counts, privileging broad community support
- **Funding Rounds**: Time-bound campaigns with configurable duration and matching pools
- **Initiative Submissions**: Any community member can propose initiatives within active rounds
- **Transparent Contributions**: On-chain tracking of all contributions and matching calculations
- **Secure Withdrawals**: Creators can claim funds only after round finalization

## How It Works

### For Round Organizers

1. **Create Round**: Launch a funding round with a name, description, and duration
2. **Fund Matching Pool**: Add STX to the matching pool to amplify community contributions
3. **Finalize Round**: Close the round after expiration to enable withdrawals

### For Initiative Creators

1. **Submit Initiative**: Propose your community initiative during an active round
2. **Gather Support**: Share your initiative to attract contributors
3. **Withdraw Funds**: Claim direct contributions + quadratic matching bonus after finalization

### For Contributors

1. **Browse Initiatives**: Explore active initiatives in ongoing rounds
2. **Contribute**: Support initiatives with STX contributions (one contribution per initiative)
3. **Amplify Impact**: Your contribution counts toward the quadratic matching calculation

## Quadratic Funding Formula

```
Matching Bonus = sqrt(contributor_count) × base_amount
Total Payout = Direct Contributions + Matching Bonus
```

This formula ensures that initiatives with broader community support receive proportionally more matching funds, even if individual contributions are small.

## Contract Functions

### Read-Only Functions

- `get-funding-round` - Retrieve round details
- `get-initiative` - Get initiative information
- `get-contribution-record` - Check contribution status
- `get-round-counter` - Get total number of rounds
- `get-initiative-count` - Count initiatives in a round
- `calculate-matching-bonus` - Calculate QF matching for an initiative

### Public Functions

- `create-round` - Initialize new funding round
- `fund-matching-pool` - Add to round's matching pool
- `submit-initiative` - Propose new initiative
- `contribute` - Support an initiative with STX
- `finalize-round` - Close round and enable withdrawals
- `withdraw-funds` - Claim funds after finalization
- `update-platform-fee` - Admin: adjust platform fee (max 10%)

## Error Codes

- `u100` - Owner-only operation
- `u101` - Resource not found
- `u102` - Resource already exists
- `u103` - Invalid amount
- `u104` - Round not active
- `u105` - Round has ended
- `u106` - Already contributed
- `u107` - Unauthorized operation

## Security Considerations

- One contribution per contributor per initiative prevents Sybil attacks
- Contract holds funds until round finalization
- Only initiative creators can withdraw their funds
- Platform fee capped at 10%
- Time-bound rounds prevent indefinite fund locks

## Use Cases

- **Public Goods Funding**: Support open-source projects, community infrastructure
- **Local Community Grants**: Fund neighborhood improvements, events, services
- **Creator Support**: Empower artists, educators, and content creators
- **Nonprofit Fundraising**: Democratic allocation for charitable initiatives
- **DAO Treasury Allocation**: Community-driven distribution of DAO resources

## Contributing

Contributions welcome! 