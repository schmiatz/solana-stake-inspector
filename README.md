# Solana Stake Accounts Analyzer

A comprehensive bash script for analyzing stake accounts delegated to a specific Solana validator. This tool provides detailed insights into stake account activity, historical data, and validator performance metrics.

## Features

### 🔍 **Core Functionality**
- Query all stake accounts delegated to a specific vote account
- Display stake account details in organized tables
- Show authorized stakers, stake amounts, and activation epochs
- Filter and sort results by stake amount
- Support for custom RPC endpoints

### 📊 **Summary Analytics**
- Real-time summary of active vs deactivating accounts
- Current epoch activation/deactivation statistics
- Stake flow analysis with net changes
- Historical epoch-by-epoch breakdowns

### 📈 **Historical Analysis**
- Multi-epoch summary reports
- Before/after comparisons across epoch ranges
- Growth tracking (accounts and stake)
- Performance trend analysis
- Inspect specific epochs to see historical state

## Installation

1. Clone or download the script:
```bash
curl -O https://raw.githubusercontent.com/your-repo/get_stake_accounts.sh
chmod +x get_stake_accounts.sh
```

2. Install dependencies:
```bash
# Required: curl, jq, bc
# On macOS:
brew install jq bc

# On Ubuntu/Debian:
sudo apt-get install jq bc

# On CentOS/RHEL:
sudo yum install jq bc
```

## Usage

### Basic Usage
```bash
./get_stake_accounts.sh <VOTE_ACCOUNT_PUBKEY>
```

### Advanced Options
```bash
./get_stake_accounts.sh [OPTIONS] <VOTE_ACCOUNT_PUBKEY>
```

## Command Line Options

| Option | Description | Example |
|--------|-------------|---------|
| `--show <NUMBER>` | Show top N active accounts (default: 50) | `--show 100` |
| `--show-all` | Show all active accounts | `--show-all` |
| `--summary <EPOCH>` | Historical summary from EPOCH to current | `--summary 850` |
| `--inspect <EPOCH>` | Show stake accounts and changes for specific epoch | `--inspect 860` |
| `--just-summary` | Show only summary statistics (use with --inspect) | `--inspect 860 --just-summary` |
| `--url <URL>` | Use custom RPC endpoint | `--url https://api.mainnet-beta.solana.com` |
| `--help` | Display help information | `--help` |

## Examples

### 1. Basic Stake Account Query
```bash
./get_stake_accounts.sh DumiCKHVqoCQKD8roLApzR5Fit8qGV5fVQsJV9sTZk4a
```

**Output:**
- Summary statistics
- Top 50 active stake accounts (sorted by stake amount)
- Current epoch activation/deactivation table

### 2. Show All Active Accounts
```bash
./get_stake_accounts.sh --show-all DumiCKHVqoCQKD8roLApzR5Fit8qGV5fVQsJV9sTZk4a
```

**Output:**
- Complete list of all active stake accounts
- No limit on displayed accounts

### 3. Show Top 100 Accounts
```bash
./get_stake_accounts.sh --show 100 DumiCKHVqoCQKD8roLApzR5Fit8qGV5fVQsJV9sTZk4a
```

**Output:**
- Top 100 active stake accounts by stake amount

### 4. Historical Summary (Single Epoch)
```bash
./get_stake_accounts.sh --summary 863 DumiCKHVqoCQKD8roLApzR5Fit8qGV5fVQsJV9sTZk4a
```

**Output:**
- Detailed breakdown for epoch 863
- Summary section with epoch-specific data

### 5. Historical Summary (Multiple Epochs)
```bash
./get_stake_accounts.sh --summary 850 DumiCKHVqoCQKD8roLApzR5Fit8qGV5fVQsJV9sTZk4a
```

**Output:**
- Individual epoch breakdowns (850, 851, 852, ..., current)
- Comprehensive summary across all epochs

### 6. Inspect Specific Epoch
```bash
./get_stake_accounts.sh --inspect 860 DumiCKHVqoCQKD8roLApzR5Fit8qGV5fVQsJV9sTZk4a
```

**Output:**
- Shows stake accounts as they were in epoch 860
- Active accounts that were active in that specific epoch
- Accounts that were activating/deactivating in epoch 860
- Summary statistics for that specific epoch

### 7. Inspect Epoch with Summary Only
```bash
./get_stake_accounts.sh --inspect 860 --just-summary DumiCKHVqoCQKD8roLApzR5Fit8qGV5fVQsJV9sTZk4a
```

**Output:**
- Shows only the summary statistics for epoch 860
- No detailed account tables
- Perfect for quick overview of epoch state

### 8. Using Custom RPC Endpoint
```bash
./get_stake_accounts.sh --url https://your-rpc-endpoint.com DumiCKHVqoCQKD8roLApzR5Fit8qGV5fVQsJV9sTZk4a
```

**Output:**
- Same as basic query but using your custom RPC endpoint
- Useful for avoiding rate limits or using private RPC services

## Output Format

### Summary Section
```
==========================================
           STAKE ACCOUNTS SUMMARY
==========================================
Active Accounts:          3978 (100.0%)
Deactivating Epoch 863:  17 accounts (0.4% of active)

Active Stake:             6752498.73 SOL
Deactivating Stake:       1252489.22 SOL

Activating:              65 accounts (13395.54 SOL)
Deactivating:            17 accounts (1145.30 SOL)
Net Change:             +12250.24 SOL
```

### Active Accounts Table
```
==========================================
           ACTIVE STAKE ACCOUNTS
==========================================
Authorized Staker                    Stake (SOL)    Activation Epoch
────────────────────────────────────────────────────────────────────
7xKXtg2CW87d97TXJSDpbD5jBkheTqA83TZruJosgAsU    50000.00        850
9WzDXwBbmkg8ZTbNMqUxvQRAyrZzDsGYdLVL9zYtAWWM    25000.00        851
...
```

### Current Epoch Changes Table
```
==========================================
        CURRENT EPOCH CHANGES (863)
==========================================
Authorized Staker                    Stake (SOL)    Status
────────────────────────────────────────────────────────────
5Q544fKrFoe6tsEbD7S8EmxGTJYAKtTVhAW5Q5pge4j1    1000.00         Activating
...
```

### Historical Epoch Summary
```
==========================================
             EPOCH 860
==========================================
Active Accounts:          3831 (100.0%)
Deactivating Epoch 860:  19 accounts (0.4% of active)

Active Stake:             6738907.06 SOL
Deactivating Stake:       4471.42 SOL

Activating:              54 accounts (4951.46 SOL)
Deactivating:            19 accounts (4471.42 SOL)
Net Change:             +480.04 SOL
```

### Multi-Epoch Summary
```
==========================================
  SUMMARY EPOCH 850 - 863
==========================================
Stake Accounts in Epoch 850: 3500
Stake Accounts in Epoch 863: 3978
Stake in Epoch 850: 6500000.00 SOL
Stake in Epoch 863: 6752498.73 SOL
Activating:              551 accounts (218606.90 SOL)
Deactivating:            74 accounts (6818.38 SOL)
Net Change:             +477 accounts (+211788.52 SOL)
```

## Configuration

### RPC Endpoint
The script uses the Solana mainnet public RPC endpoint by default: `https://api.mainnet-beta.solana.com`

**⚠️ Rate Limiting Warning:** The public RPC endpoint has rate limits. For heavy usage or production environments, consider using:
- Your own Solana RPC node
- A paid RPC service (Alchemy, QuickNode, etc.)
- Use the `--url` option to specify a custom endpoint

To use a different RPC endpoint, use the `--url` option:
```bash
./get_stake_accounts.sh --url https://your-rpc-endpoint.com <VOTE_ACCOUNT>
```

### Locale Settings
The script sets `LC_NUMERIC=C` to ensure consistent decimal formatting across different systems.

## Technical Details

### Solana RPC Methods Used
- `getProgramAccounts`: Retrieves stake accounts for the Stake Program
- `getEpochInfo`: Gets current epoch information

### Stake Program ID
- Program ID: `Stake11111111111111111111111111111111111111`

### Data Structure
- Stake accounts are 200 bytes in size
- Vote account public key is located at offset 124 bytes
- Uses `jsonParsed` encoding for human-readable data

### Performance Considerations
- Large validator stake pools may take several seconds to process
- The script provides progress indicators for long-running operations
- Results are cached during multi-epoch analysis for efficiency

## Error Handling

The script includes comprehensive error handling for:
- Invalid vote account public keys
- RPC connection issues
- Empty result sets
- Malformed JSON responses
- Division by zero in calculations

## Troubleshooting

### Common Issues

1. **"jq: command not found"**
   ```bash
   # Install jq
   brew install jq  # macOS
   sudo apt-get install jq  # Ubuntu
   ```

2. **"bc: command not found"**
   ```bash
   # Install bc
   brew install bc  # macOS
   sudo apt-get install bc  # Ubuntu
   ```

3. **"Invalid vote account"**
   - Verify the vote account public key is correct
   - Ensure the validator is active and has stake accounts

4. **"RPC connection failed"**
   - Check your internet connection
   - Verify the RPC endpoint is accessible
   - Try a different RPC endpoint

### Debug Mode
To see detailed processing information, you can modify the script to add debug output by uncommenting echo statements or adding your own.

## Contributing

Feel free to submit issues, feature requests, or pull requests to improve this tool.

## License

This script is provided as-is for educational and analytical purposes. Please ensure compliance with your RPC provider's terms of service.

## Changelog

### Version 1.0
- Initial release with basic stake account querying
- Table formatting and sorting
- Summary statistics

### Version 1.1
- Added historical epoch analysis
- Multi-epoch summary reports
- Enhanced error handling

### Version 1.2
- Added net change calculations (accounts + SOL)
- Improved epoch-specific stake calculations
- Centered headers and better formatting

---

**Note**: This tool is designed for Solana mainnet analysis. Ensure you have appropriate permissions and are compliant with your RPC provider's usage policies.