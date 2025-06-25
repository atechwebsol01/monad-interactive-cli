// src/contracts/SimpleERC20.ts - Simplified ERC20 token contract for Monad

// ERC20 token contract for creating tokens on Monad
export const SimpleERC20 = `
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract SimpleERC20 is ERC20, Ownable {
    uint8 private _decimals;
    
    constructor(
        string memory name_,
        string memory symbol_,
        uint8 decimals_,
        uint256 initialSupply_
    ) ERC20(name_, symbol_) Ownable(msg.sender) {
        _decimals = decimals_;
        _mint(msg.sender, initialSupply_ * (10 ** decimals_));
    }
    
    function decimals() public view virtual override returns (uint8) {
        return _decimals;
    }
}`;

// ABI specification for SimpleERC20
export const SimpleERC20ABI = [
  "constructor(string name, string symbol, uint8 decimals, uint256 initialSupply)",
  "function name() view returns (string)",
  "function symbol() view returns (string)",
  "function decimals() view returns (uint8)",
  "function totalSupply() view returns (uint256)",
  "function balanceOf(address owner) view returns (uint256)",
  "function transfer(address to, uint amount) returns (bool)",
  "function allowance(address owner, address spender) view returns (uint256)",
  "function approve(address spender, uint amount) returns (bool)",
  "function transferFrom(address sender, address recipient, uint256 amount) returns (bool)",
  "event Transfer(address indexed from, address indexed to, uint amount)",
  "event Approval(address indexed owner, address indexed spender, uint256 value)"
];

// Modified version of createToken function
import * as inquirer from 'inquirer';
import chalk from 'chalk';
import { ethers } from 'ethers';
import { config } from '../config';
import { selectWallet, getWalletSigner } from '../utils/wallet';
import { loadTokens, saveTokens } from './token'; // Import from existing token module

// Create token wrapper function that uses SimpleERC20
export async function createTokenWithSimpleERC20(provider: ethers.providers.Provider): Promise<void> {
  const wallet = await selectWallet('Select wallet to create token from');
  if (!wallet) return;
  
  const { name, symbol, decimals, initialSupply } = await inquirer.prompt([
    {
      type: 'input',
      name: 'name',
      message: 'Enter token name:',
      validate: (value) => value.length > 0 ? true : 'Name cannot be empty'
    },
    {
      type: 'input',
      name: 'symbol',
      message: 'Enter token symbol:',
      validate: (value) => value.length > 0 ? true : 'Symbol cannot be empty'
    },
    {
      type: 'number',
      name: 'decimals',
      message: 'Enter token decimals:',
      default: 18,
      validate: (value) => {
        if (isNaN(value) || value < 0 || value > 18) return 'Decimals must be between 0 and 18';
        return true;
      }
    },
    {
      type: 'input',
      name: 'initialSupply',
      message: 'Enter initial supply:',
      default: '1000000',
      validate: (value) => {
        if (isNaN(Number(value)) || Number(value) <= 0) return 'Initial supply must be greater than 0';
        return true;
      }
    }
  ]);
  
  try {
    console.log(chalk.yellow('Deploying token contract...'));
    
    const signer = getWalletSigner(wallet, provider);
    
    // Check wallet MON balance first
    const monBalance = await provider.getBalance(wallet.address);
    
    // Estimate gas for deployment
    const estimatedGasLimit = 1000000; // Conservative estimate for ERC20 deployment
    const gasPrice = ethers.BigNumber.from(config.gas.gasPrice);
    const estimatedGasCost = gasPrice.mul(estimatedGasLimit);
    
    console.log(chalk.yellow(`Estimated gas cost: ${ethers.utils.formatEther(estimatedGasCost)} MON`));
    
    if (monBalance.lt(estimatedGasCost)) {
      console.log(chalk.red(`Insufficient MON balance for deployment. You need at least ${ethers.utils.formatEther(estimatedGasCost)} MON.`));
      console.log(chalk.red(`Current balance: ${ethers.utils.formatEther(monBalance)} MON`));
      return;
    }
    
    try {
      // Create contract factory using the SimpleERC20ABI
      const factory = new ethers.ContractFactory(SimpleERC20ABI, ethers.utils.solidityPack([]), signer);
      
      console.log(chalk.yellow(`Deploying token with params: name=${name}, symbol=${symbol}, decimals=${decimals}, initialSupply=${initialSupply}`));
      
      // Deploy with initial supply
      const deployTx = await factory.deploy(
        name,
        symbol,
        decimals,
        initialSupply,
        {
          gasLimit: estimatedGasLimit,
          gasPrice: gasPrice
        }
      );
      
      console.log(chalk.yellow(`Transaction sent: ${deployTx.deployTransaction.hash}`));
      console.log(chalk.yellow('Waiting for confirmation...'));
      
      // Wait for deployment to complete
      await deployTx.deployed();
      
      const tokenAddress = deployTx.address;
      console.log(chalk.green(`Token deployed at address: ${tokenAddress}`));
      
      // Save token information
      const tokens = loadTokens();
      
      // Create token info object
      const tokenInfo = {
        address: tokenAddress,
        name,
        symbol,
        decimals,
        creator: wallet.address,
        creationDate: new Date().toISOString(),
        totalSupply: initialSupply
      };
      
      tokens.push(tokenInfo);
      saveTokens(tokens);
      
      console.log(chalk.green(`Token ${name} (${symbol}) saved to tokens list.`));
      
      // Wait for a few seconds before checking the balance to ensure blockchain state is updated
      console.log(chalk.yellow('Waiting for blockchain state to update...'));
      await new Promise(resolve => setTimeout(resolve, 5000));
      
      // Check token balance
      try {
        const tokenContract = new ethers.Contract(tokenAddress, SimpleERC20ABI, provider);
        const balance = await tokenContract.balanceOf(wallet.address);
        console.log(chalk.green(`Token balance: ${ethers.utils.formatUnits(balance, decimals)} ${symbol}`));
        
        // Instruction for adding liquidity
        console.log(chalk.green('\nTo use your token in swaps, consider adding liquidity to create a trading pair:'));
        console.log(chalk.green('1. Go to the Liquidity Management menu'));
        console.log(chalk.green('2. Select "Add Liquidity"'));
        console.log(chalk.green(`3. Create a ${symbol}-MON pair with your desired amount`));
      } catch (balanceError: any) {
        console.log(chalk.yellow(`Couldn't check token balance: ${balanceError.message}`));
      }
      
    } catch (deployError: any) {
      console.error(chalk.red('Error deploying token contract:'), deployError);
      if (deployError.message) {
        console.error(chalk.red(`Deployment error details: ${deployError.message}`));
      }
    }
    
  } catch (error: any) {
    console.error(chalk.red('Error creating token:'), error);
    if (error.message) {
      console.error(chalk.red(`Error details: ${error.message}`));
    }
  }
}