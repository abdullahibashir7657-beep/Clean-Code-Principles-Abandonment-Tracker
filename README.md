# Clean Code Principles Abandonment Tracker

## Overview

The Clean Code Principles Abandonment Tracker is a blockchain-based smart contract system that chronicles the descent from SOLID principles to chaotic codebases. This project provides transparent, immutable tracking of how code quality degrades over time under various pressures.

## Description

Chronicles descent from SOLID principles to 'god class with 47 responsibilities'. This system tracks the relationship between development pressure and code quality deterioration, maintaining a permanent record of technical debt and promises deferred.

## System Architecture

### Core Components

The system consists of two independent smart contracts:

1. **Pressure Code Quality Inverse Correlation Contract**
   - Tracks the relationship between sprint velocity demands and code quality degradation
   - Monitors appearance of anti-patterns like 'utils2Final_ACTUAL.js'
   - Records pressure metrics and corresponding quality indicators
   - Provides historical analysis of velocity-to-quality correlation

2. **Technical Debt Future Problem Deferral Contract**
   - Maintains a running tally of "we'll fix this next sprint" promises
   - Tracks which promises were actually fixed versus indefinitely deferred
   - Records debt accumulation over time
   - Calculates statistics on deferral patterns (94% never fixed)

## Features

- **Immutable Record Keeping**: All data stored on the blockchain for transparency
- **Sprint-based Tracking**: Correlate code quality with sprint cycles
- **Statistical Analysis**: Calculate trends and patterns in technical debt
- **Anti-pattern Detection**: Track emergence of code smells and bad practices
- **Promise Accountability**: Monitor and report on deferred technical debt promises

## Smart Contract Details

### Pressure Code Quality Contract

**Key Functions:**
- Record sprint velocity metrics
- Track code quality indicators
- Log anti-pattern occurrences
- Calculate correlation metrics
- Query historical data

### Technical Debt Deferral Contract

**Key Functions:**
- Log new technical debt promises
- Mark promises as fixed or deferred
- Calculate fix rates
- Track debt accumulation
- Generate statistical reports

## Use Cases

1. **Engineering Management**: Understand the true cost of sprint velocity pressure
2. **Technical Leadership**: Make data-driven decisions about sustainable development pace
3. **Code Review**: Historical context for current code quality state
4. **Sprint Planning**: Factor in accumulated technical debt
5. **Team Retrospectives**: Concrete data on code quality trends

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- Node.js (for testing framework)
- Git

### Installation

1. Clone the repository:
```bash
git clone https://github.com/abdullahibashir7657-beep/Clean-Code-Principles-Abandonment-Tracker.git
cd Clean-Code-Principles-Abandonment-Tracker
```

2. Install dependencies:
```bash
npm install
```

### Development

Check contract syntax:
```bash
clarinet check
```

Run tests:
```bash
clarinet test
```

### Deployment

Deploy to Stacks blockchain using Clarinet deploy commands or through the Stacks explorer.

## Data Model

### Sprint Pressure Record
- Sprint ID
- Velocity target
- Actual velocity
- Quality score
- Anti-patterns detected
- Timestamp

### Technical Debt Record
- Debt ID
- Description
- Sprint promised
- Status (fixed/deferred)
- Priority level
- Timestamp

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Testing Framework**: Vitest
- **Development Tool**: Clarinet

## Project Structure

```
Clean-Code-Principles-Abandonment-Tracker/
├── contracts/               # Smart contract files
├── tests/                   # Test files
├── settings/                # Network configuration
├── Clarinet.toml            # Project configuration
├── package.json             # Node.js dependencies
└── README.md                # This file
```

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## License

MIT License - feel free to use this project for tracking your own code quality descent.

## Acknowledgments

Built with Clarity and Clarinet, powered by the Stacks blockchain.

---

**Note**: This system is designed to provide transparency and accountability in software development practices. The goal is to identify patterns that lead to technical debt accumulation, enabling teams to make more informed decisions about development velocity and code quality trade-offs.
