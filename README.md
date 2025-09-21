# ContractUpgrader

ContractUpgrader is an address reputation system smart contract for smart contract upgrade manager safety and competence scoring. This Clarity smart contract runs on the Stacks blockchain and provides a comprehensive framework for tracking, evaluating, and scoring the performance of smart contract upgrade managers.

## Features

- **Reputation Tracking**: Maintains reputation scores (0-1000) for upgrade managers based on their historical performance
- **Upgrade History**: Records detailed upgrade attempts including outcomes, gas usage, and severity impact
- **Peer Endorsements**: Allows qualified managers to endorse each other's competence
- **Risk Assessment**: Provides qualification checks for high-risk upgrade operations
- **Administrative Controls**: Admin functions for manager deactivation and contract administration
- **Performance Metrics**: Calculates success rates and other key performance indicators

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 2, Epoch 2.5)
- **Contract Version**: 1.0.0
- **Reputation Scale**: 0-1000 (Initial: 500)
- **Severity Impact Scale**: 1-10
- **Endorsement Scale**: 1-100

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ContractUpgrader
```

2. Navigate to the contract directory:
```bash
cd ContractUpgrader_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### Registering as an Upgrade Manager

```clarity
;; Register as a new upgrade manager
(contract-call? .ContractUpgrader register-manager)
```

### Recording an Upgrade

```clarity
;; Record a successful upgrade
(contract-call? .ContractUpgrader record-upgrade
    'SP1234...CONTRACT-ADDRESS  ;; target contract
    u1                          ;; upgrade type
    u1                          ;; outcome (SUCCESS)
    u50000                      ;; gas used
    u3)                         ;; severity impact (1-10)
```

### Endorsing Another Manager

```clarity
;; Endorse another manager (requires reputation >= 600)
(contract-call? .ContractUpgrader endorse-manager
    'SP5678...MANAGER-ADDRESS   ;; manager to endorse
    u85)                        ;; endorsement score (1-100)
```

### Checking Manager Qualification

```clarity
;; Check if manager is qualified for high-risk upgrades
(contract-call? .ContractUpgrader is-qualified-for-high-risk 'SP1234...MANAGER-ADDRESS)
```

## Contract Functions Documentation

### Public Functions

#### `register-manager()`
Registers the transaction sender as a new upgrade manager with initial reputation score of 500.

**Returns**: `(response bool uint)`

#### `record-upgrade(target-contract, upgrade-type, outcome, gas-used, severity-impact)`
Records an upgrade attempt and updates the manager's reputation accordingly.

**Parameters**:
- `target-contract` (principal): The contract being upgraded
- `upgrade-type` (uint): Type identifier for the upgrade
- `outcome` (uint): Upgrade outcome (1=SUCCESS, 2=FAILURE, 3=ROLLBACK)
- `gas-used` (uint): Gas consumed during upgrade
- `severity-impact` (uint): Impact severity (1-10 scale)

**Returns**: `(response uint uint)` - New reputation score on success

#### `endorse-manager(endorsed, endorsement-score)`
Allows a qualified manager (reputation >= 600) to endorse another manager.

**Parameters**:
- `endorsed` (principal): Manager being endorsed
- `endorsement-score` (uint): Endorsement score (1-100)

**Returns**: `(response bool uint)`

#### `deactivate-manager(manager)`
Deactivates a manager (admin only function).

**Parameters**:
- `manager` (principal): Manager to deactivate

**Returns**: `(response bool uint)`

#### `set-admin(new-admin)`
Updates the contract administrator (admin only function).

**Parameters**:
- `new-admin` (principal): New administrator address

**Returns**: `(response bool uint)`

### Read-Only Functions

#### `get-manager-reputation(manager)`
Retrieves complete reputation data for a manager.

**Returns**: Manager profile including reputation score, upgrade statistics, and activity data

#### `get-upgrade-record(manager, upgrade-id)`
Gets details of a specific upgrade attempt.

**Returns**: Upgrade record with contract, type, outcome, and performance data

#### `get-endorsement(endorser, endorsed)`
Retrieves endorsement details between two managers.

**Returns**: Endorsement data including score and block height

#### `get-success-rate(manager)`
Calculates the success rate percentage for a manager.

**Returns**: Success rate as percentage (0-100)

#### `is-qualified-for-high-risk(manager)`
Determines if a manager qualifies for high-risk upgrade operations.

**Qualification Requirements**:
- Active status
- Reputation score >= 750
- Total upgrades >= 10

**Returns**: Boolean qualification status

#### `get-admin()`
Returns the current contract administrator address.

**Returns**: Principal address of current admin

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contracts
```

3. Interact with the contract:
```clarity
(contract-call? .ContractUpgrader register-manager)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Security Notes

### Access Controls
- Only registered managers can record upgrades
- Only qualified managers (reputation >= 600) can provide endorsements
- Administrative functions restricted to contract admin
- Self-endorsement is not explicitly prevented (consider this in implementation)

### Data Integrity
- Upgrade outcomes are validated against predefined constants
- Severity impact scores are bounded (1-10)
- Endorsement scores are bounded (1-100)
- Reputation scores are capped at maximum value (1000)

### Reputation Algorithm
The reputation calculation considers:
- **Base Score**: 500 (initial)
- **Success Bonus**: Up to 300 points based on success rate
- **Failure Penalty**: Up to 200 points based on failure rate
- **Rollback Penalty**: Up to 150 points based on rollback rate
- **Severity Modifier**: Multiplies penalties based on impact severity

### Best Practices
- Regularly monitor manager activities and reputation trends
- Implement additional off-chain verification for critical upgrades
- Consider implementing time-based reputation decay for inactive managers
- Monitor for potential gaming of the reputation system
- Implement proper access controls in dependent systems

### Known Considerations
- The contract does not implement automatic reputation decay over time
- No mechanism exists to prevent coordinated endorsement manipulation
- Gas usage tracking relies on accurate reporting by managers
- Consider implementing upgrade verification mechanisms in production use

## Error Codes

- `u100`: ERR_UNAUTHORIZED - Insufficient permissions
- `u101`: ERR_MANAGER_NOT_FOUND - Manager not registered
- `u102`: ERR_INVALID_SCORE - Score outside valid range
- `u103`: ERR_MANAGER_ALREADY_EXISTS - Manager already registered
- `u104`: ERR_INVALID_UPGRADE_TYPE - Invalid upgrade outcome type

## Testing

Run the test suite:
```bash
npm test
```

Tests cover:
- Manager registration and validation
- Upgrade recording and reputation calculation
- Endorsement system functionality
- Administrative functions
- Error conditions and edge cases

## Contributing

Please ensure all contributions include appropriate tests and follow the existing code style. Submit pull requests with detailed descriptions of changes and their rationale.

## License

[Add appropriate license information]