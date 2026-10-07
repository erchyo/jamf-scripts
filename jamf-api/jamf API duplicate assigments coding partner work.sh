#!/bin/zsh

# --- Configuration ---
For API Client authentication
JAMF_CLIENT_ID="your_client_id"
JAMF_CLIENT_SECRET="your_client_secret"

token_response=$(curl --silent --request POST \
     --url "${JAMF_PRO_URL}/api/oauth/token" \
     --header "Content-Type: application/x-www-form-urlencoded" \
   --data "grant_type=client_credentials&client_id=${JAMF_CLIENT_ID}&client_secret=${JAMF_CLIENT_SECRET}")

# --- Functions ---

# Function to obtain Jamf Pro API token
get_jamf_api_token() {
    local token_response
    token_response=$(curl --silent --request POST \
        --url "${JAMF_PRO_URL}/api/v1/auth/token" \
        --user "${JAMF_API_USERNAME}:${JAMF_API_PASSWORD}" \
        --header "accept: application/json" \
        --header "content-type: application/json")

    if [[ -z "$token_response" ]]; then
        echo "Error: Failed to get authentication token. Check Jamf Pro URL, username, and password." >&2
        return 1
    fi

    # Extract the token using jq
    echo "$token_response" | jq -r '.token'
}

# Function to invalidate Jamf Pro API token
invalidate_jamf_api_token() {
    local token="$1"
    curl --silent --request POST \
        --url "${JAMF_PRO_URL}/api/v1/auth/invalidate-token" \
        --header "Authorization: Bearer ${token}" \
        --header "accept: application/json" > /dev/null
}

# --- Main Script Logic ---

echo "Gathering Jamf Pro API authentication token..."
AUTH_TOKEN=$(get_jamf_api_token)

if [[ -z "$AUTH_TOKEN" ]]; then
    exit 1
fi

echo "Successfully obtained API token. Fetching computer inventory..."

# Fetch all computer inventory data
# Using /api/v1/computers-inventory for comprehensive data, you might also use
# /api/v1/computers for a more basic list, but assignedUser is in inventory.
COMPUTER_DATA=$(curl --silent --request GET \
    --url "${JAMF_PRO_URL}/api/v1/computers-inventory" \
    --header "Authorization: Bearer ${AUTH_TOKEN}" \
    --header "accept: application/json")

# Check if data was retrieved
if [[ -z "$COMPUTER_DATA" || "$COMPUTER_DATA" == "null" ]]; then
    echo "Error: Failed to retrieve computer inventory data or no computers found." >&2
    invalidate_jamf_api_token "$AUTH_TOKEN"
    exit 1
fi

echo "Processing computer data to identify users with multiple devices..."

# Process the JSON data using jq
# 1. Filter out computers without an assignedUser
# 2. Extract the username from assignedUser.name
# 3. Group by username and count occurrences
# 4. Select users with a count > 1
# 5. Format the output
USERS_WITH_MULTIPLE_COMPUTERS=$(echo "$COMPUTER_DATA" | jq -r '
    .results[] |
    select(.assignedUser != null and .assignedUser.name != null and .assignedUser.name != "") |
    .assignedUser.name
' | sort | uniq -c | awk '$1 > 1 {print $2 "," $1}')

echo "\n--- Users with Multiple Computers Assigned ---"
if [[ -z "$USERS_WITH_MULTIPLE_COMPUTERS" ]]; then
    echo "No users found with more than one computer assigned."
else
    echo "Username,Computer Count"
    echo "$USERS_WITH_MULTIPLE_COMPUTERS"
fi

# Invalidate the token
echo "\nInvalidating API token..."
invalidate_jamf_api_token "$AUTH_TOKEN"

echo "Script finished."