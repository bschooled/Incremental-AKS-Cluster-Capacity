# Incremental AKS Cluster Capacity

Azure Function App that periodically increases AKS node pool minimum capacity with intelligent backoff handling for capacity constraints.

## Overview

This solution deploys an Azure Function App that runs on a schedule (every 30 seconds by default) to incrementally increase the minimum node count of an AKS node pool. It includes exponential backoff logic to handle Azure capacity constraints gracefully.

## Architecture

- **Azure Function App**: Timer-triggered function running on Linux
- **Managed Identity**: System-assigned identity with AKS Contributor permissions  
- **Bash Script**: Core scaling logic with capacity constraint handling
- **Bicep Templates**: Infrastructure as Code for consistent deployments

## Features

- ✅ Scheduled execution (configurable cron expression)
- ✅ Incremental scaling with configurable limits
- ✅ Exponential backoff for capacity constraints
- ✅ Managed Identity authentication
- ✅ Environment variable configuration
- ✅ Comprehensive logging and error handling
- ✅ Infrastructure as Code with Bicep

## Quick Start

### Prerequisites

- Azure CLI installed and logged in
- An existing AKS cluster
- Appropriate permissions to create resources and assign roles

### 1. Configure Parameters

Edit `main.parameters.json` with your specific values:

```json
{
  "aksClusterName": {
    "value": "your-aks-cluster-name"
  },
  "aksNodePoolName": {
    "value": "your-node-pool-name"  
  },
  "aksResourceGroupName": {
    "value": "your-aks-resource-group"
  },
  "maxNodeCount": {
    "value": 10
  },
  "scheduleExpression": {
    "value": "*/30 * * * * *"
  }
}
```

### 2. Deploy

Run the deployment script:

```bash
./deploy.sh [resource-group-name] [location]
```

Example:
```bash
./deploy.sh rg-aks-scaler eastus
```

### 3. Monitor

Check function execution logs:

```bash
az functionapp logs tail --name <function-app-name> --resource-group <resource-group>
```

## Configuration

### Environment Variables

The following environment variables are automatically configured by the Bicep template:

| Variable | Description | Example |
|----------|-------------|---------|
| `AKS_CLUSTER_NAME` | Name of the AKS cluster | `my-aks-cluster` |
| `AKS_NODE_POOL_NAME` | Name of the node pool to scale | `nodepool1` |
| `AKS_RESOURCE_GROUP_NAME` | Resource group containing AKS cluster | `rg-aks-prod` |
| `AZURE_SUBSCRIPTION_ID` | Azure subscription ID | `12345678-1234-1234-1234-123456789012` |
| `MAX_NODE_COUNT` | Maximum minimum node count limit | `10` |
| `INITIAL_MIN_NODE_COUNT` | Starting minimum node count | `1` |
| `SCHEDULE_EXPRESSION` | Cron expression for execution schedule | `*/30 * * * * *` |

### Schedule Expression Examples

| Expression | Description |
|------------|-------------|
| `*/30 * * * * *` | Every 30 seconds |
| `0 */5 * * * *` | Every 5 minutes |
| `0 0 */1 * * *` | Every hour |
| `0 0 9-17 * * 1-5` | Every hour from 9 AM to 5 PM, Monday-Friday |

## Scaling Logic

The scaling algorithm works as follows:

1. **Query Current State**: Retrieves current min/max/actual node counts
2. **Check Limits**: Validates against configured maximum
3. **Increment**: Increases minimum count by 1
4. **Adjust Maximum**: Ensures max count accommodates new minimum
5. **Execute**: Applies the scaling operation
6. **Handle Errors**: Implements backoff for capacity constraints

### Error Handling

- **Capacity Constraints**: Function logs the error and retries on next execution
- **Authentication Issues**: Managed identity permissions are validated
- **Invalid Parameters**: Comprehensive validation with descriptive error messages

## File Structure

```
├── main.bicep                          # Main Bicep template
├── main.parameters.json                # Deployment parameters
├── deploy.sh                           # Deployment script
├── Dockerfile                          # Container configuration
├── function-app/
│   ├── host.json                       # Function app configuration
│   └── AksScalerFunction/
│       ├── function.json               # Timer trigger configuration
│       └── run.sh                      # Function entry point
└── scripts/
    └── increase-node-pool-mins.sh      # Core scaling logic
```

## Security

- **Managed Identity**: No stored credentials required
- **RBAC**: Minimal required permissions (AKS Contributor on cluster RG)
- **HTTPS Only**: Function app enforces HTTPS communication
- **TLS 1.2+**: Minimum TLS version enforced

## Monitoring and Troubleshooting

### Function Logs

```bash
# Stream live logs
az functionapp logs tail --name <function-app-name> --resource-group <resource-group>

# Download logs
az functionapp logs download --name <function-app-name> --resource-group <resource-group>
```

### Common Issues

1. **Permission Errors**: Verify managed identity has AKS Contributor role
2. **Capacity Constraints**: Check Azure region capacity and quotas
3. **Invalid Node Pool**: Ensure node pool name and cluster exist

### Manual Testing

Test the scaling script locally:

```bash
export AKS_CLUSTER_NAME="your-cluster"
export AKS_NODE_POOL_NAME="your-nodepool"
export AKS_RESOURCE_GROUP_NAME="your-rg"
export MAX_NODE_COUNT="10"

./scripts/increase-node-pool-mins.sh
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
