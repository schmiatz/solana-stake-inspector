#!/bin/bash

# Script to get all stake accounts delegated to a specific vote account
# Usage: ./get_stake_accounts.sh [OPTIONS] <VOTE_ACCOUNT_PUBKEY>
# Options:
#   --show <N>     Show top N stake accounts (default: 50)
#   --show-all     Show all stake accounts
#   --help         Show this help message

# Set locale to use dots for decimal separators (fixes printf issues)
export LC_NUMERIC=C

# Configuration
RPC_URL="https://api.mainnet-beta.solana.com"
STAKE_PROGRAM_ID="Stake11111111111111111111111111111111111111"
DEFAULT_SHOW=50
SHOW_COUNT=$DEFAULT_SHOW
SHOW_ALL=false
SUMMARY_EPOCH=""
INSPECT_EPOCH=""
JUST_SUMMARY=false

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --show)
            SHOW_COUNT="$2"
            shift 2
            ;;
        --show-all)
            SHOW_ALL=true
            shift
            ;;
        --summary)
            SUMMARY_EPOCH="$2"
            shift 2
            ;;
        --inspect)
            INSPECT_EPOCH="$2"
            shift 2
            ;;
        --just-summary)
            JUST_SUMMARY=true
            shift
            ;;
        --url)
            RPC_URL="$2"
            shift 2
            ;;
        --help)
            echo "Usage: $0 [OPTIONS] <VOTE_ACCOUNT_PUBKEY>"
            echo ""
            echo "Options:"
            echo "  --show <N>     Show top N stake accounts (default: 50)"
            echo "  --show-all     Show all stake accounts"
            echo "  --summary <N>  Show summary for epochs N to current"
            echo "  --inspect <N>  Show stake accounts and changes for specific epoch N"
            echo "  --just-summary Show only summary statistics (use with --inspect)"
            echo "  --url <URL>    Use custom RPC endpoint (default: Solana mainnet)"
            echo "  --help         Show this help message"
            exit 0
            ;;
        -*)
            echo "Unknown option: $1"
            echo "Use --help for usage information"
            exit 1
            ;;
        *)
            if [ -z "$VOTE_PUBKEY" ]; then
                VOTE_PUBKEY="$1"
            else
                echo "Error: Multiple vote account public keys provided"
                exit 1
            fi
            shift
            ;;
    esac
done

# Check if vote account public key is provided
if [ -z "$VOTE_PUBKEY" ]; then
    echo "Error: Vote account public key is required"
    echo "Usage: $0 [OPTIONS] <VOTE_ACCOUNT_PUBKEY>"
    echo "Use --help for more information"
    exit 1
fi

echo "Querying stake accounts delegated to vote account: $VOTE_PUBKEY"
echo "Using RPC endpoint: $RPC_URL"
echo ""

# Make the RPC call and format as table
echo "Fetching stake accounts..."
echo ""

# Get all stake accounts data
echo "Note: This may take a moment for large numbers of stake accounts..."
echo ""

# Get current epoch info first
echo "Getting current epoch information..."
CURRENT_EPOCH=$(curl "$RPC_URL" -s -X POST -H "Content-Type: application/json" -d '{
  "jsonrpc": "2.0",
  "id": 1,
  "method": "getEpochInfo"
}' | jq -r '.result.epoch')

echo "Current epoch: $CURRENT_EPOCH"
echo ""

# Get the data and calculate summary statistics
DATA=$(curl "$RPC_URL" -s -X POST -H "Content-Type: application/json" -d '{
  "jsonrpc": "2.0",
  "id": 1,
  "method": "getProgramAccounts",
  "params": [
    "'"$STAKE_PROGRAM_ID"'",
    {
      "filters": [
        { "dataSize": 200 },
        {
          "memcmp": {
            "offset": 124,
            "bytes": "'"$VOTE_PUBKEY"'"
          }
        }
      ],
      "encoding": "jsonParsed"
    }
  ]
}')

# Extract summary statistics using simpler approach
TOTAL_COUNT=$(echo "$DATA" | jq '.result | length')
TOTAL_STAKE=$(echo "$DATA" | jq -r '.result | map(.account.data.parsed.info.stake.delegation.stake | tonumber) | add / 1000000000')
ACTIVE_COUNT=$(echo "$DATA" | jq '.result | map(select(.account.data.parsed.info.stake.delegation.deactivationEpoch == "18446744073709551615")) | length')
DEACTIVATING_COUNT=$(echo "$DATA" | jq '.result | map(select(.account.data.parsed.info.stake.delegation.deactivationEpoch != "18446744073709551615")) | length')
ACTIVE_STAKE=$(echo "$DATA" | jq -r '.result | map(select(.account.data.parsed.info.stake.delegation.deactivationEpoch == "18446744073709551615") | .account.data.parsed.info.stake.delegation.stake | tonumber) | add / 1000000000')
DEACTIVATING_STAKE=$(echo "$DATA" | jq -r '.result | map(select(.account.data.parsed.info.stake.delegation.deactivationEpoch != "18446744073709551615") | .account.data.parsed.info.stake.delegation.stake | tonumber) | add / 1000000000')
ACTIVATING_THIS_EPOCH_COUNT=$(echo "$DATA" | jq --arg current_epoch "$CURRENT_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber == ($current_epoch | tonumber))) | length')
DEACTIVATING_THIS_EPOCH_COUNT=$(echo "$DATA" | jq --arg current_epoch "$CURRENT_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber == ($current_epoch | tonumber))) | length')
ACTIVATING_THIS_EPOCH_STAKE=$(echo "$DATA" | jq -r --arg current_epoch "$CURRENT_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber == ($current_epoch | tonumber)) | .account.data.parsed.info.stake.delegation.stake | tonumber) | add / 1000000000')
DEACTIVATING_THIS_EPOCH_STAKE=$(echo "$DATA" | jq -r --arg current_epoch "$CURRENT_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber == ($current_epoch | tonumber)) | .account.data.parsed.info.stake.delegation.stake | tonumber) | add / 1000000000')
EARLIEST_ACTIVATION=$(echo "$DATA" | jq -r '.result | map(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber) | min')
LATEST_ACTIVATION=$(echo "$DATA" | jq -r '.result | map(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber) | max')
LARGEST_STAKE=$(echo "$DATA" | jq -r '.result | map(.account.data.parsed.info.stake.delegation.stake | tonumber) | max / 1000000000')
SMALLEST_STAKE=$(echo "$DATA" | jq -r '.result | map(.account.data.parsed.info.stake.delegation.stake | tonumber) | min / 1000000000')
AVG_STAKE=$(echo "$DATA" | jq -r '.result | map(.account.data.parsed.info.stake.delegation.stake | tonumber) | add / length / 1000000000')

# Handle summary mode
if [ -n "$SUMMARY_EPOCH" ]; then
    echo "Querying stake accounts delegated to vote account: $VOTE_PUBKEY"
    echo "Using RPC endpoint: $RPC_URL"
    echo ""
    echo "Generating summary for epochs $SUMMARY_EPOCH to $CURRENT_EPOCH..."
    echo ""
    
    # Loop through epochs from SUMMARY_EPOCH to CURRENT_EPOCH
    for epoch in $(seq "$SUMMARY_EPOCH" "$CURRENT_EPOCH"); do
        echo "=========================================="
        printf "%*s\n" $(( (42 + ${#epoch}) / 2 )) "EPOCH $epoch"
        echo "=========================================="
        
        # Calculate stats for this specific epoch
        ACTIVATING_EPOCH_COUNT=$(echo "$DATA" | jq --arg epoch "$epoch" '.result | map(select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber == ($epoch | tonumber))) | length')
        DEACTIVATING_EPOCH_COUNT=$(echo "$DATA" | jq --arg epoch "$epoch" '.result | map(select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber == ($epoch | tonumber))) | length')
        ACTIVATING_EPOCH_STAKE=$(echo "$DATA" | jq -r --arg epoch "$epoch" '.result | map(select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber == ($epoch | tonumber)) | .account.data.parsed.info.stake.delegation.stake | tonumber) | if length > 0 then add / 1000000000 else 0 end')
        DEACTIVATING_EPOCH_STAKE=$(echo "$DATA" | jq -r --arg epoch "$epoch" '.result | map(select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber == ($epoch | tonumber)) | .account.data.parsed.info.stake.delegation.stake | tonumber) | if length > 0 then add / 1000000000 else 0 end')
        
        # Calculate active accounts for this specific epoch (activated by this epoch and not deactivated by this epoch)
        ACTIVE_ACCOUNTS_THIS_EPOCH=$(echo "$DATA" | jq --arg epoch "$epoch" '.result | map(select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber <= ($epoch | tonumber)) | select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber > ($epoch | tonumber))) | length')
        
        # Calculate active stake for this specific epoch
        ACTIVE_STAKE_THIS_EPOCH=$(echo "$DATA" | jq -r --arg epoch "$epoch" '.result | map(select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber <= ($epoch | tonumber)) | select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber > ($epoch | tonumber)) | .account.data.parsed.info.stake.delegation.stake | tonumber) | if length > 0 then add / 1000000000 else 0 end')
        
        # Calculate deactivating stake for this specific epoch
        DEACTIVATING_STAKE_THIS_EPOCH=$(echo "$DATA" | jq -r --arg epoch "$epoch" '.result | map(select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber == ($epoch | tonumber)) | .account.data.parsed.info.stake.delegation.stake | tonumber) | if length > 0 then add / 1000000000 else 0 end')
        
        printf "Active Accounts:          %'d (100.0%%)\n" "$ACTIVE_ACCOUNTS_THIS_EPOCH"
        printf "Deactivating Epoch %s:  %'d accounts (%.1f%% of active)\n" "$epoch" "$DEACTIVATING_EPOCH_COUNT" "$(echo "scale=1; $DEACTIVATING_EPOCH_COUNT * 100 / $ACTIVE_ACCOUNTS_THIS_EPOCH" | bc -l)"
        echo ""
        printf "Active Stake:             %.2f SOL\n" "$ACTIVE_STAKE_THIS_EPOCH"
        printf "Deactivating Stake:       %.2f SOL\n" "$DEACTIVATING_STAKE_THIS_EPOCH"
        echo ""
        printf "Activating:              %'d accounts (%.2f SOL)\n" "$ACTIVATING_EPOCH_COUNT" "$ACTIVATING_EPOCH_STAKE"
        printf "Deactivating:            %'d accounts (%.2f SOL)\n" "$DEACTIVATING_EPOCH_COUNT" "$DEACTIVATING_EPOCH_STAKE"
        
        NET_CHANGE=$(echo "scale=2; $ACTIVATING_EPOCH_STAKE - $DEACTIVATING_EPOCH_STAKE" | bc -l)
        if (( $(echo "$NET_CHANGE >= 0" | bc -l) )); then
            printf "Net Change:             +%.2f SOL\n" "$NET_CHANGE"
        else
            printf "Net Change:             %.2f SOL\n" "$NET_CHANGE"
        fi
        echo "=========================================="
        echo ""
    done
    
    # Calculate summary totals across all epochs
    TOTAL_ACTIVATING_COUNT=$(echo "$DATA" | jq --arg start_epoch "$SUMMARY_EPOCH" --arg end_epoch "$CURRENT_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber >= ($start_epoch | tonumber)) | select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber <= ($end_epoch | tonumber))) | length')
    TOTAL_DEACTIVATING_COUNT=$(echo "$DATA" | jq --arg start_epoch "$SUMMARY_EPOCH" --arg end_epoch "$CURRENT_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber >= ($start_epoch | tonumber)) | select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber <= ($end_epoch | tonumber))) | length')
    TOTAL_ACTIVATING_STAKE=$(echo "$DATA" | jq -r --arg start_epoch "$SUMMARY_EPOCH" --arg end_epoch "$CURRENT_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber >= ($start_epoch | tonumber)) | select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber <= ($end_epoch | tonumber)) | .account.data.parsed.info.stake.delegation.stake | tonumber) | if length > 0 then add / 1000000000 else 0 end')
    TOTAL_DEACTIVATING_STAKE=$(echo "$DATA" | jq -r --arg start_epoch "$SUMMARY_EPOCH" --arg end_epoch "$CURRENT_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber >= ($start_epoch | tonumber)) | select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber <= ($end_epoch | tonumber)) | .account.data.parsed.info.stake.delegation.stake | tonumber) | if length > 0 then add / 1000000000 else 0 end')
    
    # Calculate final active accounts (at the end of the range)
    FINAL_ACTIVE_ACCOUNTS=$(echo "$DATA" | jq --arg epoch "$CURRENT_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber <= ($epoch | tonumber)) | select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber > ($epoch | tonumber))) | length')
    
    # Calculate deactivating accounts in the final epoch
    FINAL_DEACTIVATING_COUNT=$(echo "$DATA" | jq --arg epoch "$CURRENT_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber == ($epoch | tonumber))) | length')
    
    # Calculate active accounts and stake for the first epoch
    FIRST_ACTIVE_ACCOUNTS=$(echo "$DATA" | jq --arg epoch "$SUMMARY_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber <= ($epoch | tonumber)) | select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber > ($epoch | tonumber))) | length')
    FIRST_ACTIVE_STAKE=$(echo "$DATA" | jq -r --arg epoch "$SUMMARY_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber <= ($epoch | tonumber)) | select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber > ($epoch | tonumber)) | .account.data.parsed.info.stake.delegation.stake | tonumber) | if length > 0 then add / 1000000000 else 0 end')
    
    # Display summary
    echo "=========================================="
    printf "%*s\n" $(( (42 + ${#SUMMARY_EPOCH} + ${#CURRENT_EPOCH} + 3) / 2 )) "SUMMARY EPOCH $SUMMARY_EPOCH - $CURRENT_EPOCH"
    echo "=========================================="
    printf "Stake Accounts in Epoch %s: %'d\n" "$SUMMARY_EPOCH" "$FIRST_ACTIVE_ACCOUNTS"
    printf "Stake Accounts in Epoch %s: %'d\n" "$CURRENT_EPOCH" "$FINAL_ACTIVE_ACCOUNTS"
    printf "Stake in Epoch %s: %.2f SOL\n" "$SUMMARY_EPOCH" "$FIRST_ACTIVE_STAKE"
    printf "Stake in Epoch %s: %.2f SOL\n" "$CURRENT_EPOCH" "$ACTIVE_STAKE"
    printf "Activating:              %'d accounts (%.2f SOL)\n" "$TOTAL_ACTIVATING_COUNT" "$TOTAL_ACTIVATING_STAKE"
    printf "Deactivating:            %'d accounts (%.2f SOL)\n" "$TOTAL_DEACTIVATING_COUNT" "$TOTAL_DEACTIVATING_STAKE"
    
    TOTAL_NET_CHANGE=$(echo "scale=2; $TOTAL_ACTIVATING_STAKE - $TOTAL_DEACTIVATING_STAKE" | bc -l)
    TOTAL_NET_ACCOUNTS=$((TOTAL_ACTIVATING_COUNT - TOTAL_DEACTIVATING_COUNT))
    
    if (( $(echo "$TOTAL_NET_CHANGE >= 0" | bc -l) )); then
        if [ "$TOTAL_NET_ACCOUNTS" -ge 0 ]; then
            printf "Net Change:             +%'d accounts (+%.2f SOL)\n" "$TOTAL_NET_ACCOUNTS" "$TOTAL_NET_CHANGE"
        else
            printf "Net Change:             %'d accounts (+%.2f SOL)\n" "$TOTAL_NET_ACCOUNTS" "$TOTAL_NET_CHANGE"
        fi
    else
        if [ "$TOTAL_NET_ACCOUNTS" -ge 0 ]; then
            printf "Net Change:             +%'d accounts (%.2f SOL)\n" "$TOTAL_NET_ACCOUNTS" "$TOTAL_NET_CHANGE"
        else
            printf "Net Change:             %'d accounts (%.2f SOL)\n" "$TOTAL_NET_ACCOUNTS" "$TOTAL_NET_CHANGE"
        fi
    fi
    echo "=========================================="
    
    echo "Query completed!"
    exit 0
fi

# Handle inspect mode
if [ -n "$INSPECT_EPOCH" ]; then
    echo "Querying stake accounts delegated to vote account: $VOTE_PUBKEY"
    echo "Using RPC endpoint: $RPC_URL"
    echo ""
    echo "Inspecting epoch $INSPECT_EPOCH (showing state as if it were the current epoch)..."
    echo ""
    
    # Calculate stats for the specific epoch
    ACTIVATING_EPOCH_COUNT=$(echo "$DATA" | jq --arg epoch "$INSPECT_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber == ($epoch | tonumber))) | length')
    DEACTIVATING_EPOCH_COUNT=$(echo "$DATA" | jq --arg epoch "$INSPECT_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber == ($epoch | tonumber))) | length')
    ACTIVATING_EPOCH_STAKE=$(echo "$DATA" | jq -r --arg epoch "$INSPECT_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber == ($epoch | tonumber)) | .account.data.parsed.info.stake.delegation.stake | tonumber) | if length > 0 then add / 1000000000 else 0 end')
    DEACTIVATING_EPOCH_STAKE=$(echo "$DATA" | jq -r --arg epoch "$INSPECT_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber == ($epoch | tonumber)) | .account.data.parsed.info.stake.delegation.stake | tonumber) | if length > 0 then add / 1000000000 else 0 end')
    
    # Calculate active accounts for this specific epoch (activated by this epoch and not deactivated by this epoch)
    ACTIVE_ACCOUNTS_THIS_EPOCH=$(echo "$DATA" | jq --arg epoch "$INSPECT_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber <= ($epoch | tonumber)) | select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber > ($epoch | tonumber))) | length')
    
    # Calculate active stake for this specific epoch
    ACTIVE_STAKE_THIS_EPOCH=$(echo "$DATA" | jq -r --arg epoch "$INSPECT_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber <= ($epoch | tonumber)) | select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber > ($epoch | tonumber)) | .account.data.parsed.info.stake.delegation.stake | tonumber) | if length > 0 then add / 1000000000 else 0 end')
    
    # Calculate deactivating stake for this specific epoch
    DEACTIVATING_STAKE_THIS_EPOCH=$(echo "$DATA" | jq -r --arg epoch "$INSPECT_EPOCH" '.result | map(select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber == ($epoch | tonumber)) | .account.data.parsed.info.stake.delegation.stake | tonumber) | if length > 0 then add / 1000000000 else 0 end')
    
    # Display summary for the inspected epoch
    echo "=========================================="
    printf "%*s\n" $(( (42 + ${#INSPECT_EPOCH}) / 2 )) "STAKE ACCOUNTS SUMMARY FOR EPOCH $INSPECT_EPOCH"
    echo "=========================================="
    echo ""
    
    printf "Active Accounts:          %'d (100.0%%)\n" "$ACTIVE_ACCOUNTS_THIS_EPOCH"
    printf "Deactivating This Epoch:  %'d accounts (%.1f%% of active)\n" "$DEACTIVATING_EPOCH_COUNT" "$(echo "scale=1; $DEACTIVATING_EPOCH_COUNT * 100 / $ACTIVE_ACCOUNTS_THIS_EPOCH" | bc -l)"
    echo ""
    printf "Active Stake:             %.2f SOL\n" "$ACTIVE_STAKE_THIS_EPOCH"
    printf "Deactivating Stake:        %.2f SOL\n" "$DEACTIVATING_STAKE_THIS_EPOCH"
    echo ""
    printf "This Epoch (Epoch %s):\n" "$INSPECT_EPOCH"
    printf "  Activating:             %'d accounts (%.2f SOL)\n" "$ACTIVATING_EPOCH_COUNT" "$ACTIVATING_EPOCH_STAKE"
    printf "  Deactivating:           %'d accounts (%.2f SOL)\n" "$DEACTIVATING_EPOCH_COUNT" "$DEACTIVATING_EPOCH_STAKE"
    NET_CHANGE=$(echo "scale=2; $ACTIVATING_EPOCH_STAKE - $DEACTIVATING_EPOCH_STAKE" | bc -l)
    if (( $(echo "$NET_CHANGE >= 0" | bc -l) )); then
        printf "  Net Change:             +%.2f SOL\n" "$NET_CHANGE"
    else
        printf "  Net Change:             %.2f SOL\n" "$NET_CHANGE"
    fi
    echo ""
    
    # Check if just summary is requested
    if [ "$JUST_SUMMARY" = true ]; then
        echo ""
        echo "Query completed!"
        exit 0
    fi
    
    # Display Active Stake Accounts Table for the inspected epoch
    echo "=========================================="
    echo "           ACTIVE STAKE ACCOUNTS"
    echo "=========================================="
    echo ""
    
    if [ "$SHOW_ALL" = true ]; then
        DISPLAY_COUNT=$ACTIVE_ACCOUNTS_THIS_EPOCH
        echo "Showing ALL $ACTIVE_ACCOUNTS_THIS_EPOCH active stake accounts (sorted by stake amount, largest first):"
    else
        DISPLAY_COUNT=$SHOW_COUNT
        if [ "$ACTIVE_ACCOUNTS_THIS_EPOCH" -gt "$SHOW_COUNT" ]; then
            echo "Showing top $SHOW_COUNT active stake accounts (sorted by stake amount, largest first):"
        else
            echo "Showing all $ACTIVE_ACCOUNTS_THIS_EPOCH active stake accounts (sorted by stake amount, largest first):"
        fi
    fi
    
    echo ""
    echo "Authorized Staker	Stake (SOL)	Activation Epoch"
    echo ""
    
    # Sort active accounts by stake amount (largest first) and display for the inspected epoch
    echo "$DATA" | jq -r --arg epoch "$INSPECT_EPOCH" '
      .result | 
      map(select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber <= ($epoch | tonumber)) | select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber > ($epoch | tonumber))) |
      sort_by(.account.data.parsed.info.stake.delegation.stake | tonumber) | 
      reverse |
      .[] | 
      .account.data.parsed.info.meta.authorized.staker + "\t" + 
      (.account.data.parsed.info.meta.authorized.staker | ascii_downcase) + "\t" +
      (.account.data.parsed.info.stake.delegation.stake | tonumber / 1000000000 | tostring) + "\t" + 
      .account.data.parsed.info.stake.delegation.activationEpoch
    ' | while IFS=$'\t' read -r staker staker_lower stake activation; do
        printf "%s\t%s\t%s\n" "$staker" "$stake" "$activation"
    done | head -n "$DISPLAY_COUNT" | column -t -s $'\t'
    
    if [ "$SHOW_ALL" = false ] && [ "$ACTIVE_ACCOUNTS_THIS_EPOCH" -gt "$SHOW_COUNT" ]; then
        echo ""
        echo "... and $((ACTIVE_ACCOUNTS_THIS_EPOCH - SHOW_COUNT)) more active stake accounts"
    fi
    
    echo ""
    
    # Display Current Epoch Changes Table for the inspected epoch
    if [ "$ACTIVATING_EPOCH_COUNT" -gt 0 ] || [ "$DEACTIVATING_EPOCH_COUNT" -gt 0 ]; then
        echo "=========================================="
        echo "        CURRENT EPOCH CHANGES (Epoch $INSPECT_EPOCH)"
        echo "=========================================="
        echo ""
        
        # Show activating accounts
        if [ "$ACTIVATING_EPOCH_COUNT" -gt 0 ]; then
            echo "Activating This Epoch ($ACTIVATING_EPOCH_COUNT accounts, $ACTIVATING_EPOCH_STAKE SOL):"
            echo ""
            if [ "$ACTIVATING_EPOCH_COUNT" -gt "$DISPLAY_COUNT" ]; then
                echo "Showing top $DISPLAY_COUNT activating accounts (sorted by stake amount, largest first):"
            else
                echo "Showing all $ACTIVATING_EPOCH_COUNT activating accounts (sorted by stake amount, largest first):"
            fi
            echo ""
            echo "Authorized Staker	Stake (SOL)	Activation Epoch"
            echo ""
            
            echo "$DATA" | jq -r --arg epoch "$INSPECT_EPOCH" '
              .result | 
              map(select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber == ($epoch | tonumber))) |
              sort_by(.account.data.parsed.info.stake.delegation.stake | tonumber) | 
              reverse |
              .[] | 
              .account.data.parsed.info.meta.authorized.staker + "\t" + 
              (.account.data.parsed.info.meta.authorized.staker | ascii_downcase) + "\t" +
              (.account.data.parsed.info.stake.delegation.stake | tonumber / 1000000000 | tostring) + "\t" + 
              .account.data.parsed.info.stake.delegation.activationEpoch
            ' | while IFS=$'\t' read -r staker staker_lower stake activation; do
                printf "%s\t%s\t%s\n" "$staker" "$stake" "$activation"
            done | head -n "$DISPLAY_COUNT" | column -t -s $'\t'
            echo ""
        fi
        
        # Show deactivating accounts
        if [ "$DEACTIVATING_EPOCH_COUNT" -gt 0 ]; then
            echo "Deactivating This Epoch ($DEACTIVATING_EPOCH_COUNT accounts, $DEACTIVATING_EPOCH_STAKE SOL):"
            echo ""
            if [ "$DEACTIVATING_EPOCH_COUNT" -gt "$DISPLAY_COUNT" ]; then
                echo "Showing top $DISPLAY_COUNT deactivating accounts (sorted by stake amount, largest first):"
            else
                echo "Showing all $DEACTIVATING_EPOCH_COUNT deactivating accounts (sorted by stake amount, largest first):"
            fi
        echo ""
        echo "Authorized Staker	Stake (SOL)	Deactivation Epoch"
        echo ""
            
            echo "$DATA" | jq -r --arg epoch "$INSPECT_EPOCH" '
              .result | 
              map(select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber == ($epoch | tonumber))) |
              sort_by(.account.data.parsed.info.stake.delegation.stake | tonumber) | 
              reverse |
              .[] | 
              .account.data.parsed.info.meta.authorized.staker + "\t" + 
              (.account.data.parsed.info.meta.authorized.staker | ascii_downcase) + "\t" +
              (.account.data.parsed.info.stake.delegation.stake | tonumber / 1000000000 | tostring) + "\t" + 
              .account.data.parsed.info.stake.delegation.deactivationEpoch
            ' | while IFS=$'\t' read -r staker staker_lower stake deactivation; do
                printf "%s\t%s\t%s\n" "$staker" "$stake" "$deactivation"
            done | head -n "$DISPLAY_COUNT" | column -t -s $'\t'
            echo ""
        fi
    else
        echo "=========================================="
        echo "        CURRENT EPOCH CHANGES (Epoch $INSPECT_EPOCH)"
        echo "=========================================="
        echo ""
        echo "No stake accounts are activating or deactivating in epoch $INSPECT_EPOCH."
        echo ""
    fi
    
    if [ "$SHOW_ALL" = false ]; then
        echo "Use --show-all to display all accounts or --show <N> to show top N accounts"
    fi
    
    echo ""
    echo "Query completed!"
    exit 0
fi

# Display summary
echo "=========================================="
printf "%*s\n" $(( (42 + ${#CURRENT_EPOCH}) / 2 )) "STAKE ACCOUNTS SUMMARY FOR EPOCH $CURRENT_EPOCH"
echo "=========================================="
echo ""


printf "Active Accounts:          %'d (100.0%%)\n" "$ACTIVE_COUNT"
printf "Deactivating This Epoch:  %'d accounts (%.1f%% of active)\n" "$DEACTIVATING_THIS_EPOCH_COUNT" "$(echo "scale=1; $DEACTIVATING_THIS_EPOCH_COUNT * 100 / $ACTIVE_COUNT" | bc -l)"
echo ""
printf "Active Stake:             %.2f SOL\n" "$ACTIVE_STAKE"
printf "Deactivating Stake:       %.2f SOL\n" "$DEACTIVATING_STAKE"
echo ""
printf "This Epoch (Epoch %s):\n" "$CURRENT_EPOCH"
printf "  Activating:             %'d accounts (%.2f SOL)\n" "$ACTIVATING_THIS_EPOCH_COUNT" "$ACTIVATING_THIS_EPOCH_STAKE"
printf "  Deactivating:           %'d accounts (%.2f SOL)\n" "$DEACTIVATING_THIS_EPOCH_COUNT" "$DEACTIVATING_THIS_EPOCH_STAKE"
NET_CHANGE=$(echo "scale=2; $ACTIVATING_THIS_EPOCH_STAKE - $DEACTIVATING_THIS_EPOCH_STAKE" | bc -l)
if (( $(echo "$NET_CHANGE >= 0" | bc -l) )); then
    printf "  Net Change:             +%.2f SOL\n" "$NET_CHANGE"
else
    printf "  Net Change:             %.2f SOL\n" "$NET_CHANGE"
fi
echo ""
printf "Activation Epoch Range:   %s - %s\n" "$EARLIEST_ACTIVATION" "$LATEST_ACTIVATION"
echo ""

# Display Active Stake Accounts Table
echo "=========================================="
echo "           ACTIVE STAKE ACCOUNTS"
echo "=========================================="
echo ""

if [ "$SHOW_ALL" = true ]; then
    DISPLAY_COUNT=$ACTIVE_COUNT
    echo "Showing ALL $ACTIVE_COUNT active stake accounts (sorted by stake amount, largest first):"
else
    DISPLAY_COUNT=$SHOW_COUNT
    if [ "$ACTIVE_COUNT" -gt "$SHOW_COUNT" ]; then
        echo "Showing top $SHOW_COUNT active stake accounts (sorted by stake amount, largest first):"
    else
        echo "Showing all $ACTIVE_COUNT active stake accounts (sorted by stake amount, largest first):"
    fi
fi

echo ""
echo "Authorized Staker	Stake (SOL)	Activation Epoch"
echo ""

# Sort active accounts by stake amount (largest first) and display
echo "$DATA" | jq -r '
  .result | 
  map(select(.account.data.parsed.info.stake.delegation.deactivationEpoch == "18446744073709551615")) |
  sort_by(.account.data.parsed.info.stake.delegation.stake | tonumber) | 
  reverse |
  .[] | 
  .account.data.parsed.info.meta.authorized.staker + "\t" + 
  (.account.data.parsed.info.meta.authorized.staker | ascii_downcase) + "\t" +
  (.account.data.parsed.info.stake.delegation.stake | tonumber / 1000000000 | tostring) + "\t" + 
  .account.data.parsed.info.stake.delegation.activationEpoch
' | while IFS=$'\t' read -r staker staker_lower stake activation; do
    printf "%s\t%s\t%s\n" "$staker" "$stake" "$activation"
done | head -n "$DISPLAY_COUNT" | column -t -s $'\t'

if [ "$SHOW_ALL" = false ] && [ "$ACTIVE_COUNT" -gt "$SHOW_COUNT" ]; then
    echo ""
    echo "... and $((ACTIVE_COUNT - SHOW_COUNT)) more active stake accounts"
fi

echo ""

# Display Current Epoch Changes Table
if [ "$ACTIVATING_THIS_EPOCH_COUNT" -gt 0 ] || [ "$DEACTIVATING_THIS_EPOCH_COUNT" -gt 0 ]; then
    echo "=========================================="
    echo "        CURRENT EPOCH CHANGES (Epoch $CURRENT_EPOCH)"
    echo "=========================================="
    echo ""
    
    # Show activating accounts
    if [ "$ACTIVATING_THIS_EPOCH_COUNT" -gt 0 ]; then
        echo "Activating This Epoch ($ACTIVATING_THIS_EPOCH_COUNT accounts, $ACTIVATING_THIS_EPOCH_STAKE SOL):"
        echo ""
        if [ "$ACTIVATING_THIS_EPOCH_COUNT" -gt "$DISPLAY_COUNT" ]; then
            echo "Showing top $DISPLAY_COUNT activating accounts (sorted by stake amount, largest first):"
        else
            echo "Showing all $ACTIVATING_THIS_EPOCH_COUNT activating accounts (sorted by stake amount, largest first):"
        fi
        echo ""
        echo "Authorized Staker	Stake (SOL)	Activation Epoch"
        echo ""
        
        echo "$DATA" | jq -r --arg current_epoch "$CURRENT_EPOCH" '
          .result | 
          map(select(.account.data.parsed.info.stake.delegation.activationEpoch | tonumber == ($current_epoch | tonumber))) |
          sort_by(.account.data.parsed.info.stake.delegation.stake | tonumber) | 
          reverse |
          .[] | 
          .account.data.parsed.info.meta.authorized.staker + "\t" + 
          (.account.data.parsed.info.meta.authorized.staker | ascii_downcase) + "\t" +
          (.account.data.parsed.info.stake.delegation.stake | tonumber / 1000000000 | tostring) + "\t" + 
          .account.data.parsed.info.stake.delegation.activationEpoch
        ' | while IFS=$'\t' read -r staker staker_lower stake activation; do
            printf "%s\t%s\t%s\n" "$staker" "$stake" "$activation"
        done | head -n "$DISPLAY_COUNT" | column -t -s $'\t'
        echo ""
    fi
    
    # Show deactivating accounts
    if [ "$DEACTIVATING_THIS_EPOCH_COUNT" -gt 0 ]; then
        echo "Deactivating This Epoch ($DEACTIVATING_THIS_EPOCH_COUNT accounts, $DEACTIVATING_THIS_EPOCH_STAKE SOL):"
        echo ""
        if [ "$DEACTIVATING_THIS_EPOCH_COUNT" -gt "$DISPLAY_COUNT" ]; then
            echo "Showing top $DISPLAY_COUNT deactivating accounts (sorted by stake amount, largest first):"
        else
            echo "Showing all $DEACTIVATING_THIS_EPOCH_COUNT deactivating accounts (sorted by stake amount, largest first):"
        fi
        echo ""
        echo "Authorized Staker	Stake (SOL)	Deactivation Epoch"
        echo ""
        
        echo "$DATA" | jq -r --arg current_epoch "$CURRENT_EPOCH" '
          .result | 
          map(select(.account.data.parsed.info.stake.delegation.deactivationEpoch | tonumber == ($current_epoch | tonumber))) |
          sort_by(.account.data.parsed.info.stake.delegation.stake | tonumber) | 
          reverse |
          .[] | 
          .account.data.parsed.info.meta.authorized.staker + "\t" + 
          (.account.data.parsed.info.meta.authorized.staker | ascii_downcase) + "\t" +
          (.account.data.parsed.info.stake.delegation.stake | tonumber / 1000000000 | tostring) + "\t" + 
          .account.data.parsed.info.stake.delegation.deactivationEpoch
        ' | while IFS=$'\t' read -r staker staker_lower stake deactivation; do
            printf "%s\t%s\t%s\n" "$staker" "$stake" "$deactivation"
        done | head -n "$DISPLAY_COUNT" | column -t -s $'\t'
        echo ""
    fi
else
    echo "=========================================="
    echo "        CURRENT EPOCH CHANGES (Epoch $CURRENT_EPOCH)"
    echo "=========================================="
    echo ""
    echo "No stake accounts are activating or deactivating in the current epoch."
    echo ""
fi

if [ "$SHOW_ALL" = false ]; then
    echo "Use --show-all to display all accounts or --show <N> to show top N accounts"
fi

echo ""
echo "Query completed!"
