## Overview

This PR introduces the core smart contracts for the Community Health Collective platform, enabling decentralized healthcare resource pooling and community wellness program coordination on the Stacks blockchain.

## Changes

### New Contracts

#### 1. Health Pool Contract (`health-pool.clar`)

A 270-line Clarity smart contract that manages community health insurance pools with shared risk distribution and preventive care incentives.

**Key Features:**
- **Member Management**: Join pool, contribute funds, activate/deactivate membership
- **Claims Processing**: Submit, process, and approve healthcare claims
- **Preventive Care Tracking**: Record and verify preventive care activities
- **Wellness Rewards**: Calculate and distribute rewards for healthy behaviors
- **Pool Analytics**: Track total members, contributions, and claims paid

**Public Functions:**
- `join-pool` - Join the health insurance pool with initial contribution
- `contribute-to-pool` - Make additional contributions
- `submit-claim` - Submit healthcare expense claims
- `process-claim` - Process and approve/deny claims (owner only)
- `verify-preventive-care` - Record preventive care activities with automatic rewards
- `distribute-wellness-reward` - Distribute wellness rewards to members
- `deactivate-membership` / `reactivate-membership` - Manage membership status

**Read-Only Functions:**
- `get-pool-balance` - Query current pool balance
- `get-total-members` - Get total member count
- `get-member-info` - View member details
- `get-claim-info` - View claim details
- `is-member` - Check membership status

#### 2. Wellness Programs Contract (`wellness-programs.clar`)

A 325-line Clarity smart contract that coordinates community wellness initiatives with participation tracking and peer support networks.

**Key Features:**
- **Program Creation**: Launch wellness programs (fitness, nutrition, mental health)
- **Enrollment Management**: Join and manage program participation
- **Activity Tracking**: Record participation with duration and verification
- **Health Metrics**: Track measurable health improvements over time
- **Resource Allocation**: Distribute program resources to participants
- **Peer Support**: Connect members for mutual accountability and support

**Public Functions:**
- `create-program` - Launch new wellness program with resource pool
- `join-program` - Enroll in existing programs
- `record-participation` - Log participation in program activities
- `track-health-metric` - Record health improvement metrics
- `allocate-resources` - Distribute resources to enrolled participants
- `connect-peers` - Establish peer support connections
- `add-program-resources` - Add funds to program resource pool
- `deactivate-program` - Deactivate program (creator/owner only)
- `leave-program` - Withdraw from program enrollment

**Read-Only Functions:**
- `get-program-info` - View program details
- `get-enrollment-info` - Check enrollment status
- `get-total-programs` - Query total program count
- `is-enrolled` - Verify enrollment status
- `get-participation-record` - View activity records
- `get-health-metric` - View health metrics
- `get-peer-connection` - Check peer connections

### Configuration Updates

- Updated `Clarinet.toml` with contract definitions and dependencies
- Added test scaffolding for both contracts

## Technical Details

**Contract Sizes:**
- `health-pool.clar`: 270 lines
- `wellness-programs.clar`: 325 lines

**Standards & Best Practices:**
- ✅ No cross-contract calls or trait usage
- ✅ Proper error handling with descriptive error codes
- ✅ STX transfer functions for fund management
- ✅ Access control for administrative functions
- ✅ Data validation and boundary checks
- ✅ Uses `stacks-block-height` for timestamps
- ✅ Passed `clarinet check` validation

**Security Features:**
- Owner-only functions for sensitive operations
- Membership verification for pool and program access
- Balance checks before fund transfers
- Claim approval workflow with dual verification
- Maximum limits on claims and participants

## Benefits

### For Members
- Lower healthcare costs through risk pooling
- Transparent fund management on-chain
- Rewards for preventive care and wellness activities
- Access to community support networks
- Measurable health improvement tracking

### For Communities
- Decentralized healthcare coordination
- Data-driven health insights from aggregate metrics
- Sustainable wellness program funding
- Enhanced social connections through peer support
- Fair and transparent resource allocation

## Testing

All contracts pass Clarinet syntax validation:
```
✔ 2 contracts checked
```

Test files included:
- `tests/health-pool.test.ts`
- `tests/wellness-programs.test.ts`

## Next Steps

1. Implement comprehensive TypeScript unit tests
2. Add integration tests for cross-contract workflows
3. Deploy to testnet for community testing
4. Gather feedback and iterate on features
5. Conduct security audit before mainnet deployment

## Smart Contract Documentation

### Health Pool Error Codes
- `u100` - Not authorized
- `u101` - Already a member
- `u102` - Not a member
- `u103` - Insufficient funds
- `u104` - Invalid amount
- `u105` - Claim not found
- `u106` - Claim already processed
- `u107` - Invalid claim

### Wellness Programs Error Codes
- `u200` - Not authorized
- `u201` - Program not found
- `u202` - Already enrolled
- `u203` - Not enrolled
- `u204` - Invalid program
- `u205` - Invalid metric
- `u206` - Insufficient resources
- `u207` - Peer connection exists

## Dependencies

- Clarinet (latest)
- Stacks blockchain
- Node.js & npm for testing

---

This implementation provides a solid foundation for decentralized community health coordination, enabling transparent resource pooling and wellness program management on the blockchain.
