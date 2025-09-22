# FitnessChampions Smart Contract

A comprehensive athletic training and fitness achievement smart contract built on Stacks blockchain with energy-based rewards system.

## Overview

FitnessChampions is a decentralized fitness platform that gamifies athletic training through NFT medals, energy rewards, and discipline-specific boosters. Athletes can join workout programs, earn energy through training, and collect achievement medals as NFTs.

## Features

### 🏆 Core Features
- **NFT Training Medals**: Unique achievement tokens minted for program participation
- **Energy Crystal System**: Tradeable energy tokens with discipline-specific bonuses
- **Workout Programs**: Coach-created training sessions with customizable parameters
- **Discipline Boosters**: Enhanced rewards for specific training types
- **Energy Management**: Track, earn, and expend energy points

### 🎯 Key Capabilities
- Launch and manage workout programs
- Register athletes for training sessions
- Configure discipline-specific reward multipliers
- Track athlete progress and achievements
- Manage energy economics with spending mechanics

## Smart Contract Architecture

### NFT Assets
```clarity
(define-non-fungible-token training-medal uint)
(define-non-fungible-token energy-crystal uint)
```

### Data Maps
- `workout-programs`: Program details and configuration
- `athlete-medals`: Individual athlete medal collections
- `athlete-energy`: Energy balance and discipline synergies
- `program-athletes`: Program participation tracking
- `discipline-boosters`: Reward multipliers by discipline type

## Public Functions

### Administrative Functions

#### `configure-discipline-booster`
```clarity
(configure-discipline-booster (discipline-type (string-ascii 20)) (intensity uint))
```
**Purpose**: Set reward multipliers for specific training disciplines
**Access**: Fitness coaches only
**Parameters**:
- `discipline-type`: Training discipline name (max 20 chars)
- `intensity`: Booster multiplier (1-5)

**Example Usage**:
```clarity
(contract-call? .fitness-champions configure-discipline-booster "strength" u3)
(contract-call? .fitness-champions configure-discipline-booster "cardio" u2)
```

#### `launch-workout-program`
```clarity
(launch-workout-program 
    (training-focus (string-ascii 50)) 
    (session-start uint) 
    (max-athletes uint) 
    (energy-reward uint)
    (discipline-types (list 10 (string-ascii 20))))
```
**Purpose**: Create new training programs with specified parameters
**Access**: Fitness coaches only
**Parameters**:
- `training-focus`: Program description (max 50 chars)
- `session-start`: Start block height (must be future)
- `max-athletes`: Maximum participants (1-1000)
- `energy-reward`: Base energy reward (1-10000)
- `discipline-types`: List of applicable disciplines (max 10)

**Example Usage**:
```clarity
(contract-call? .fitness-champions launch-workout-program 
    "HIIT Strength Training" 
    u150000 
    u50 
    u100
    (list "strength" "cardio"))
```

### Athlete Functions

#### `register-for-training`
```clarity
(register-for-training (program-id uint))
```
**Purpose**: Join a workout program and earn training medal
**Access**: Any user
**Returns**: Medal NFT ID
**Effects**:
- Mints training medal NFT
- Calculates and awards energy with discipline bonuses
- Updates program participant count

**Example Usage**:
```clarity
(contract-call? .fitness-champions register-for-training u1)
```

#### `expend-energy`
```clarity
(expend-energy (points uint))
```
**Purpose**: Spend accumulated energy points
**Access**: Any user with sufficient energy
**Parameters**:
- `points`: Amount of energy to spend

**Example Usage**:
```clarity
(contract-call? .fitness-champions expend-energy u50)
```

## Read-Only Functions

### `get-athlete-medals`
Returns all medals earned by an athlete
```clarity
(get-athlete-medals (athlete principal))
```

### `get-athlete-energy` 
Returns energy balance and discipline synergies
```clarity
(get-athlete-energy (athlete principal))
```

### `get-program-details`
Returns comprehensive program information
```clarity
(get-program-details (program-id uint))
```

### `get-discipline-booster`
Returns booster intensity for a discipline
```clarity
(get-discipline-booster (discipline-type (string-ascii 20)))
```

## Energy System

### Energy Calculation
Base energy rewards are multiplied by discipline bonuses:
```
Final Energy = Base Energy × (1 + Total Discipline Bonus)
```

### Discipline Synergies
- Athletes accumulate unique discipline bonuses
- Synergies are stored to prevent duplicate counting
- Multiple disciplines in one program compound rewards

### Energy Management
- **Total Energy**: Cumulative earned energy
- **Expended Energy**: Energy spent on activities
- **Available Energy**: `Total Energy - Expended Energy`

## Validation Rules

### Program Creation
- Training focus: 1-50 characters
- Session start: Must be future block height
- Max athletes: 1-1000 participants
- Energy reward: 1-10,000 points
- Discipline types: Maximum 10 types

### Discipline Boosters
- Discipline type: 1-20 characters
- Intensity: 1-5 multiplier levels

### Registration
- Programs cannot exceed max athlete capacity
- Athletes cannot register for same program twice
- Energy calculations must succeed

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-ACCESS-FORBIDDEN | Unauthorized access attempt |
| 101 | ERR-PROGRAM-MAXED | Program at capacity |
| 102 | ERR-ALREADY-REGISTERED | Duplicate registration attempt |
| 103 | ERR-INSUFFICIENT-ENERGY | Not enough energy to spend |
| 104 | ERR-ENERGY-BOOST-FAILED | Energy calculation error |
| 105 | ERR-INVALID-PROGRAM-PARAMS | Invalid program parameters |
| 106 | ERR-DISCIPLINE-NOT-EXISTS | Discipline type not found |
| 107 | ERR-INVALID-DISCIPLINE-TYPE | Invalid discipline format |

## Usage Patterns

### For Fitness Coaches

1. **Setup Disciplines**:
```clarity
(configure-discipline-booster "strength" u3)
(configure-discipline-booster "cardio" u2)
(configure-discipline-booster "flexibility" u1)
```

2. **Launch Programs**:
```clarity
(launch-workout-program 
    "Morning Boot Camp" 
    u145000 
    u30 
    u75
    (list "strength" "cardio"))
```

### For Athletes

1. **Join Programs**:
```clarity
(register-for-training u1)
```

2. **Check Progress**:
```clarity
(get-athlete-energy tx-sender)
(get-athlete-medals tx-sender)
```

3. **Spend Energy**:
```clarity
(expend-energy u25)
```

## Deployment

1. Deploy the contract to Stacks blockchain
2. Initialize discipline boosters for your training types
3. Create initial workout programs
4. Announce program availability to athletes

## Security Features

- **Access Control**: Administrative functions restricted to contract caller
- **Input Validation**: Comprehensive parameter checking
- **Overflow Protection**: Safe arithmetic operations
- **Duplicate Prevention**: Registration and synergy deduplication
- **Resource Limits**: Maximum values for all parameters

## Integration Examples

### Frontend Integration
```javascript
// Register for training program
const result = await doContractCall({
  contractAddress: 'SP1234...ABC',
  contractName: 'fitness-champions',
  functionName: 'register-for-training',
  functionArgs: [uintCV(1)],
});
```

### Program Management Dashboard
```javascript
// Get program details
const programDetails = await callReadOnlyFunction({
  contractAddress: 'SP1234...ABC',
  contractName: 'fitness-champions',
  functionName: 'get-program-details',
  functionArgs: [uintCV(programId)],
});
```

## Future Enhancements

- **Leaderboards**: Ranking system based on energy and achievements
- **Program Templates**: Pre-configured training program types
- **Social Features**: Team challenges and group workouts
- **Marketplace**: Trading of energy crystals and medals
- **Analytics**: Performance tracking and progress insights
