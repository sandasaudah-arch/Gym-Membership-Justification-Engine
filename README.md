# Gym Membership Justification Engine

A blockchain-based system that generates motivational excuses for why next Monday is definitely the week you start going to the gym.

## Overview

The Gym Membership Justification Engine is a humorous smart contract system built on the Stacks blockchain using Clarity. It tracks workout procrastination patterns and monitors New Year's resolution enthusiasm decay, providing data-driven insights into gym avoidance behaviors.

## Features

### Pre-Workout Procrastination Optimizer
- Calculates optimal "too late to go now" threshold times based on user behavior
- Tracks historical workout delays and generates personalized excuse recommendations
- Maintains a database of procrastination patterns and time-based justifications
- Provides statistical analysis of when users are most likely to skip workouts

### New Year Resolution Decay Tracker
- Monitors enthusiasm levels from January 1st through January 8th
- Tracks daily commitment scores and resolution adherence rates
- Generates decay curves showing motivation drop-off over time
- Records historical resolution patterns for year-over-year comparison

## Smart Contracts

### `pre-workout-procrastination-optimizer.clar`
Manages the calculation and storage of procrastination thresholds, tracking user-specific delay patterns and optimal excuse timing.

### `new-year-resolution-decay-tracker.clar`
Handles the monitoring of New Year's resolution enthusiasm, recording daily measurements and calculating decay rates.

## Technical Architecture

Built with:
- **Clarity Smart Contracts**: Core business logic on Stacks blockchain
- **Clarinet**: Development and testing framework
- **TypeScript**: Testing utilities and type safety

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for contract interaction

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Gym-Membership-Justification-Engine
```

2. Install dependencies:
```bash
npm install
```

3. Run contract checks:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Contract Usage

### Recording Procrastination Data
```clarity
(contract-call? .pre-workout-procrastination-optimizer record-delay u60)
```

### Tracking Resolution Enthusiasm
```clarity
(contract-call? .new-year-resolution-decay-tracker record-daily-score u85)
```

## Development

### Project Structure
```
Gym-Membership-Justification-Engine/
├── contracts/           # Clarity smart contracts
├── tests/              # Contract test files
├── settings/           # Network configuration
├── Clarinet.toml       # Clarinet configuration
└── README.md          # Project documentation
```

### Testing
All contracts include comprehensive test suites covering:
- Functionality validation
- Edge case handling
- Security considerations
- Gas optimization verification

### Deployment
Deploy to Stacks blockchain using Clarinet:
```bash
clarinet deployment generate --testnet
clarinet deployment apply --testnet
```

## Humor Disclaimer

This project is a satirical take on gym membership commitment patterns. While the smart contracts are functionally complete, the primary purpose is entertainment and demonstrating Clarity smart contract development.

## License

MIT License - Feel free to fork and create your own procrastination tracking systems!

## Contributing

Contributions welcome! Whether you want to add new excuse generation algorithms or improve decay tracking accuracy, pull requests are appreciated.

## Acknowledgments

Dedicated to everyone who has ever said "I'll definitely start going to the gym next Monday" and to all the unused gym memberships gathering dust worldwide.
