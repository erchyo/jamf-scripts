#!/bin/bash

# Define the username to delete
#username_to_delete="username_to_delete"
# jamf specific variable to be defined in the policy
username_to_delete="$4"

# Check if the specified user exists
if id "$username_to_delete" &>/dev/null; then
    echo "Deleting user: $username_to_delete"
else
    echo "User $username_to_delete does not exist."
    exit 1
fi

# Backup the user's home directory (optional but recommended)
# tar -czf "/path/to/backup/$username_to_delete.tar.gz" -C "/Users/" "$username_to_delete"

# Delete the user's account
sudo dscl . delete "/Users/$username_to_delete"
sudo rm -rf "/Users/$username_to_delete"

# Check if the user's account is successfully deleted
if id "$username_to_delete" &>/dev/null; then
    echo "Failed to delete the user: $username_to_delete"
else
    echo "User $username_to_delete has been deleted."
fi

exit 0
