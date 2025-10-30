#!/bin/bash

# Deployment script for AKS Scaler Function App
set -e

# Configuration
RESOURCE_GROUP_NAME="${1:-rg-aks-scaler}"
LOCATION="${2:-eastus}"
DEPLOYMENT_NAME="aks-scaler-deployment-$(date +%Y%m%d-%H%M%S)"

echo "Deploying AKS Scaler Function App..."
echo "Resource Group: $RESOURCE_GROUP_NAME"
echo "Location: $LOCATION"
echo "Deployment Name: $DEPLOYMENT_NAME"

# Create resource group if it doesn't exist
echo "Ensuring resource group exists..."
az group create --name "$RESOURCE_GROUP_NAME" --location "$LOCATION" --output table

# Deploy Bicep template
echo "Deploying Bicep template..."
az deployment group create \
    --resource-group "$RESOURCE_GROUP_NAME" \
    --template-file main.bicep \
    --parameters @main.parameters.json \
    --name "$DEPLOYMENT_NAME" \
    --output table

# Get the function app name from deployment outputs
FUNCTION_APP_NAME=$(az deployment group show \
    --resource-group "$RESOURCE_GROUP_NAME" \
    --name "$DEPLOYMENT_NAME" \
    --query 'properties.outputs.functionAppName.value' \
    --output tsv)

echo "Function App Name: $FUNCTION_APP_NAME"

# Build and deploy the function code
echo "Building and deploying function code..."

# Create a deployment package
echo "Creating deployment package..."
mkdir -p deploy-temp
cp -r function-app/* deploy-temp/
cp -r scripts deploy-temp/
cd deploy-temp

# Create zip package
zip -r ../function-deployment.zip . -x "*.DS_Store" "*/__pycache__/*"
cd ..

# Deploy the code
echo "Deploying function code to $FUNCTION_APP_NAME..."
az functionapp deployment source config-zip \
    --resource-group "$RESOURCE_GROUP_NAME" \
    --name "$FUNCTION_APP_NAME" \
    --src function-deployment.zip

# Clean up temporary files
rm -rf deploy-temp function-deployment.zip

echo "Deployment completed successfully!"
echo "Function App URL: https://$FUNCTION_APP_NAME.azurewebsites.net"
echo ""
echo "Next steps:"
echo "1. Update the parameters in main.parameters.json with your actual AKS cluster details"
echo "2. Verify the managed identity has proper permissions on your AKS cluster"
echo "3. Monitor the function logs for execution results"