#!/bin/bash

# Check if Crowdstrike Falcon agent is loaded
if /Applications/Falcon.app/Contents/Resources/falconctl status | grep -q "Loaded: Yes"; then
  echo "Crowdstrike Falcon agent is already loaded."
else
  # Load the Crowdstrike Falcon agent
  /Applications/Falcon.app/Contents/Resources/falconctl load
  if [ $? -eq 0 ]; then
    echo "Crowdstrike Falcon agent loaded successfully."
  else
    echo "Failed to load Crowdstrike Falcon agent."
    exit 1
  fi
fi

# Get the agentID
agentID=$(/Applications/Falcon.app/Contents/Resources/falconctl stats | grep "agentID" | awk '{print $2}')

# Output the agentID
echo "Crowdstrike Falcon agentID: $agentID"