# Use the Azure Functions base image for custom handlers
FROM mcr.microsoft.com/azure-functions/base:4-appservice

# Install Azure CLI and jq
RUN apt-get update && \
    apt-get install -y curl jq && \
    curl -sL https://aka.ms/InstallAzureCLIDeb | bash && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Copy function app files
COPY function-app/ /home/site/wwwroot/
COPY scripts/ /home/site/wwwroot/scripts/

# Make scripts executable
RUN chmod +x /home/site/wwwroot/scripts/*.sh
RUN chmod +x /home/site/wwwroot/AksScalerFunction/run.sh

# Set the working directory
WORKDIR /home/site/wwwroot