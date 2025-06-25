# Monad DEX CLI

A command-line interface (CLI) tool for interacting with the Monad blockchain DEX. This tool allows you to perform token swaps, manage liquidity, and interact with smart contracts directly from your terminal.

## Features
- Swap tokens on Monad DEX
- Add/remove liquidity
- Manage wallets securely (private keys are never committed)
- Interact with smart contracts

## Getting Started

### Prerequisites
- Node.js (v16+ recommended)
- npm or yarn
- GitHub CLI (`gh`)

### Installation
1. Clone the repository:
   ```sh
   git clone https://github.com/atechwebsol01/monad-dex-cli.git
   cd monad-dex-cli
   ```
2. Install dependencies:
   ```sh
   npm install
   # or
   yarn install
   ```

### Usage
- Configure your wallets and tokens in `wallets.json` and `tokens.json` (these files are ignored by git for security).
- Run CLI commands using:
   ```sh
   npm start
   # or
   node src/index.js
   ```

## Security
- **Never commit your private keys or sensitive wallet files.**
- All sensitive files are listed in `.gitignore`.

## Contributing
Pull requests are welcome. For major changes, please open an issue first to discuss what you would like to change.

## License
MIT
