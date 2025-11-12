# Procrastination-Justification-Engine

A blockchain-based system that generates data-driven excuses for not starting your side project (yet).

## Overview

The Procrastination-Justification-Engine is a smart contract system built on the Stacks blockchain using Clarity. This innovative platform provides scientifically-backed justifications for project delays through two sophisticated smart contracts that analyze task complexity and urgency patterns.

## Description

Generates data-driven excuses for not starting your side project (yet).

## Smart Contracts

### 1. deadline-dilution-simulator

The deadline-dilution-simulator contract demonstrates how each micro-task exponentially increases project timelines. It calculates and tracks deadline extensions based on task decomposition patterns.

**Key Features:**
- Task complexity tracking
- Automatic deadline calculation (each task adds 2+ days)
- Historical dilution metrics
- Compound delay analysis

### 2. task-urgency-relabeler

The task-urgency-relabeler contract automatically reclassifies all tasks into more comfortable categories, primarily defaulting to 'research' status. It provides intelligent task categorization that aligns with procrastination patterns.

**Key Features:**
- Automatic task reclassification
- Research category prioritization
- Urgency level management
- Task status tracking

## Technology Stack

- **Blockchain:** Stacks
- **Smart Contract Language:** Clarity
- **Development Framework:** Clarinet
- **Testing:** Vitest

## Project Structure

```
Procrastination-Justification-Engine/
├── contracts/
│   ├── deadline-dilution-simulator.clar
│   └── task-urgency-relabeler.clar
├── tests/
│   ├── deadline-dilution-simulator.test.ts
│   └── task-urgency-relabeler.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v16 or higher)
- Git

### Installation

1. Clone the repository:
```bash
git clone https://github.com/haladutanimu23-ops/Procrastination-Justification-Engine.git
cd Procrastination-Justification-Engine
```

2. Install dependencies:
```bash
npm install
```

3. Check contracts:
```bash
clarinet check
```

### Running Tests

```bash
npm test
```

### Development

To create a new contract:
```bash
clarinet contract new <contract-name>
```

To check contract syntax:
```bash
clarinet check
```

To run the console:
```bash
clarinet console
```

## Contract Deployment

Contracts can be deployed to different networks using Clarinet:

- **Devnet:** Local development environment
- **Testnet:** Stacks testnet for testing
- **Mainnet:** Production Stacks blockchain

Configuration files for each network are located in the `settings/` directory.

## Use Cases

1. **Project Management Humor:** Add levity to project planning discussions
2. **Productivity Analysis:** Track how task breakdown affects timelines
3. **Team Communication:** Provide data-backed reasons for schedule adjustments
4. **Educational Tool:** Demonstrate smart contract patterns and Clarity development

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## License

This project is open source and available under the MIT License.

## Contact

Project Link: [https://github.com/haladutanimu23-ops/Procrastination-Justification-Engine](https://github.com/haladutanimu23-ops/Procrastination-Justification-Engine)

## Acknowledgments

- Stacks Foundation for the blockchain infrastructure
- Hiro Systems for Clarinet development tools
- The procrastination research community (still researching)

---

*Note: This project is intended for educational and entertainment purposes. Side effects may include increased self-awareness and improved task management.*
