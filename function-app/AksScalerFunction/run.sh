#!/bin/bash

# Azure Function handler script that executes the node pool scaling logic
set -e

# Log function execution
echo "$(date): AKS Scaler Function triggered"

# Check if Azure CLI is available, install if not
if ! command -v az &> /dev/null; then
    echo "Installing Azure CLI..."
    curl -sL https://aka.ms/InstallAzureCLIDeb | bash
fi

# Login using managed identity
echo "Logging in with managed identity..."
az login --identity

# Set the subscription
az account set --subscription "$AZURE_SUBSCRIPTION_ID"

# Execute the main scaling script
SCRIPT_PATH="/home/site/wwwroot/scripts/increase-node-pool-mins.sh"

if [ -f "$SCRIPT_PATH" ]; then
    echo "Executing scaling script: $SCRIPT_PATH"
    chmod +x "$SCRIPT_PATH"
    bash "$SCRIPT_PATH"
else
    echo "Error: Scaling script not found at $SCRIPT_PATH"
    exit 1
fi

echo "$(date): AKS Scaler Function completed"