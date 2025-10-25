# Weekend Project Scope Creep Catastrophe Logger

A blockchain-based system to track and archive the brutal reality of software development projects that spiral out of control.

## Overview

The Weekend Project Scope Creep Catastrophe Logger is a decentralized logging system built on the Stacks blockchain using Clarity smart contracts. It provides an immutable record of how simple tasks evolve into architectural nightmares, measuring the gap between optimistic estimates and harsh reality.

## Problem Statement

Every developer has experienced the phenomenon:
- A "quick fix" that consumes an entire month
- An "update a button" task that triggers a complete rewrite
- Endless tangents that lead you further from your original goal

This system creates an honest, transparent, and permanent record of these experiences.

## Core Features

### Two-Hour Estimate Reality Distortion Field
Tracks the evolution of seemingly simple tasks and measures how estimates compare to actual implementation time. Records the cascade of dependencies discovered during implementation.

### Yak Shaving Depth Measurement Tool
Monitors and quantifies how many layers deep you've gone from your original task, measuring the recursive nature of software development rabbit holes.

## Smart Contracts

### `two-hour-estimate-reality-distortion-field.clar`
Manages task logging, time tracking, and estimate vs. reality comparisons.

**Key Functions:**
- Log new tasks with initial estimates
- Track actual time spent
- Record scope changes and dependencies
- Calculate reality distortion metrics

### `yak-shaving-depth-measurement-tool.clar`
Measures tangent depth and tracks the chain of tasks that led away from the original goal.

**Key Functions:**
- Create task chains
- Increment depth counters
- Track parent-child task relationships
- Generate depth analytics

## Technical Architecture

### Data Structures
- Task records with estimates, actual times, and descriptions
- Depth measurement chains
- User activity logs
- Statistical aggregations

### Security Features
- Owner-only modifications
- Immutable historical records
- Public read access for transparency

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime
- Stacks wallet for deployment
- Node.js for running tests

### Installation

```bash
# Clone the repository
git clone https://github.com/umarusman6427-collab/Weekend-Project-Scope-Creep-Catastrophe-Logger.git

# Navigate to project directory
cd Weekend-Project-Scope-Creep-Catastrophe-Logger

# Run contract checks
clarinet check

# Run tests
npm test
```

### Usage

Deploy the contracts to Stacks blockchain and interact via:
- Stacks CLI
- Web interface (coming soon)
- Direct contract calls via Stacks explorers

## Development

### Project Structure
```
Weekend-Project-Scope-Creep-Catastrophe-Logger/
├── contracts/
│   ├── two-hour-estimate-reality-distortion-field.clar
│   └── yak-shaving-depth-measurement-tool.clar
├── tests/
│   ├── two-hour-estimate-reality-distortion-field.test.ts
│   └── yak-shaving-depth-measurement-tool.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
└── README.md
```

### Running Tests
```bash
clarinet test
```

### Checking Contract Syntax
```bash
clarinet check
```

## Use Cases

1. **Personal Development Log**: Track your own project evolution
2. **Team Transparency**: Share realistic project timelines
3. **Research Data**: Analyze patterns in software estimation failures
4. **Educational Tool**: Demonstrate real-world development challenges

## Roadmap

- [ ] Web dashboard for visualization
- [ ] Integration with GitHub/GitLab for automatic tracking
- [ ] AI-powered prediction models based on historical data
- [ ] Team collaboration features
- [ ] Export functionality for reports

## Contributing

Contributions welcome! Please feel free to submit a Pull Request.

## License

MIT License - See LICENSE file for details

## Acknowledgments

Built for developers, by developers who understand that "quick fixes" are never quick.

---

**Remember:** Every journey from "I'll just update this button" to "I've rewritten the entire architecture" deserves to be documented.
