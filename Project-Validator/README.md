# Decentralized Project Verification Protocol

A community-governed smart contract system for verifying and listing blockchain projects through stake-weighted voting on the Stacks blockchain.

## Overview

This protocol enables decentralized verification of blockchain projects through a governance system where participants stake STX tokens to gain voting rights. Project verification is determined through stake-weighted community voting, ensuring that participants with greater investment have proportional influence while maintaining transparent, on-chain decision-making.

## Key Features

### Governance Membership System
- Stake-based participation requiring minimum STX commitment
- Reputation tracking for governance participants
- Flexible stake management with add and withdrawal capabilities
- Active member count tracking

### Project Verification Workflow
- Submit projects with comprehensive metadata (name, description, website, repository)
- Community voting process with configurable duration
- Stake-weighted vote calculations
- Multiple verification states (pending, voting, verified, rejected)

### Voting Mechanism
- Three voting options: approve, reject, abstain
- Vote weight determined by staked amount
- Duplicate vote prevention
- Transparent vote ledger for audit trails
- Configurable approval thresholds

## Architecture

### Data Structures

#### Project Registry
Stores comprehensive project information including:
- Project creator and metadata (name, description, URLs)
- Current verification status
- Vote tallies (approval, rejection, total)
- Voting period timestamps (start/end heights)
- Submission and verification block heights

#### Vote Ledger
Tracks individual voting records:
- Project and voter identifiers
- Selected vote type
- Vote weight amount
- Vote block height

#### Governance Participant Registry
Maintains governance member information:
- Staked amount
- Reputation score
- Membership start height
- Total votes cast

### Configuration Parameters

| Parameter | Default Value | Description |
|-----------|---------------|-------------|
| required-approval-percentage | 6000 (60%) | Approval threshold in basis points |
| minimum-vote-threshold | 5 | Minimum votes required for decision |
| voting-duration-blocks | 1440 | Voting period length (~10 days) |
| minimum-governance-stake | 1,000,000 | Entry requirement in microSTX |

## Project States

- **pending**: Initial state after submission
- **voting**: Active voting period
- **verified**: Successfully verified by community
- **rejected**: Failed to meet approval threshold

## Vote Types

- **approve** (u1): Support project verification
- **reject** (u2): Oppose project verification
- **abstain** (u3): Neutral position

## Public Functions

### Governance Management

#### register-as-governance-member
```clarity
(register-as-governance-member (initial-stake-amount uint))
```
Register as a governance participant by staking STX tokens.

**Parameters:**
- initial-stake-amount: Amount to stake (must meet minimum requirement)

**Returns:** Staked amount on success

**Errors:**
- ERR-INSUFFICIENT-STAKE-AMOUNT: Stake below minimum requirement
- ERR-ALREADY-GOVERNANCE-MEMBER: Already registered

#### add-governance-stake
```clarity
(add-governance-stake (stake-increase-amount uint))
```
Increase existing governance stake.

**Parameters:**
- stake-increase-amount: Additional amount to stake

**Returns:** New total staked amount

**Errors:**
- ERR-NOT-GOVERNANCE-MEMBER: Caller not registered
- ERR-ZERO-STAKE-NOT-ALLOWED: Cannot add zero stake

#### withdraw-from-governance
```clarity
(withdraw-from-governance)
```
Exit governance system and reclaim staked tokens.

**Returns:** Withdrawn amount

**Errors:**
- ERR-NOT-GOVERNANCE-MEMBER: Caller not registered

### Project Submission

#### register-project-for-verification
```clarity
(register-project-for-verification 
  (project-name (string-ascii 64))
  (project-description (string-ascii 256))
  (website-url (string-ascii 128))
  (repository-url (string-ascii 128)))
```
Submit a new project for community verification.

**Parameters:**
- project-name: Project name (max 64 characters)
- project-description: Project description (max 256 characters)
- website-url: Project website URL (max 128 characters)
- repository-url: Project repository URL (max 128 characters)

**Returns:** Assigned project ID

**Errors:**
- ERR-EMPTY-PROJECT-NAME: Name cannot be empty
- ERR-EMPTY-PROJECT-DESCRIPTION: Description cannot be empty
- ERR-EMPTY-WEBSITE-URL: Website URL cannot be empty
- ERR-EMPTY-REPOSITORY-URL: Repository URL cannot be empty

## Private Functions

### Authorization Checks

#### has-deployer-privileges
Verifies if caller is the contract deployer.

#### is-authorized-project-creator
Verifies if caller owns the specified project.

#### has-governance-membership
Verifies if caller is a registered governance member.

### Utility Functions

#### get-participant-stake
Retrieves the staked amount for a given participant.

#### Validation Functions
- is-valid-project-name
- is-valid-project-description
- is-valid-website-url
- is-valid-repository-url

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-UNAUTHORIZED-ACCESS | Unauthorized access attempt |
| u101 | ERR-PROJECT-ALREADY-EXISTS | Project already registered |
| u102 | ERR-PROJECT-NOT-FOUND | Project ID not found |
| u103 | ERR-INVALID-PROJECT-STATUS | Invalid project state |
| u104 | ERR-DUPLICATE-VOTE | Vote already cast |
| u105 | ERR-VOTING-PERIOD-ENDED | Voting period expired |
| u106 | ERR-INSUFFICIENT-STAKE-AMOUNT | Stake below minimum |
| u107 | ERR-INVALID-VOTE-TYPE | Invalid vote type |
| u108 | ERR-NOT-GOVERNANCE-MEMBER | Not a governance member |
| u109 | ERR-PROJECT-ALREADY-VERIFIED | Project already verified |
| u110 | ERR-VOTING-STILL-ACTIVE | Voting period still active |
| u111 | ERR-INVALID-APPROVAL-THRESHOLD | Invalid threshold value |
| u112 | ERR-INVALID-VOTING-DURATION | Invalid duration value |
| u113 | ERR-ALREADY-GOVERNANCE-MEMBER | Already registered |
| u114 | ERR-ZERO-STAKE-NOT-ALLOWED | Cannot stake zero amount |
| u115 | ERR-EMPTY-PROJECT-NAME | Project name required |
| u116 | ERR-EMPTY-PROJECT-DESCRIPTION | Description required |
| u117 | ERR-EMPTY-WEBSITE-URL | Website URL required |
| u118 | ERR-EMPTY-REPOSITORY-URL | Repository URL required |