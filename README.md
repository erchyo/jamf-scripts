# jamf-scripts

Shell scripts for macOS device management via Jamf Pro, built up 2021–present.

## Structure

| Folder | Contents |
|---|---|
| `app-installs/` | Slack, 1Password, and other app installers |
| `apple-id-icloud/` | Managed Apple ID detection, iCloud status EAs |
| `browsers/` | Chrome, Firefox installers and config |
| `certificates/` | Certificate cleanup, AD cert removal, keychain work |
| `crowdstrike/` | Falcon sensor install, FDA, agent ID, config check |
| `device-naming/` | Hostname/naming scripts (US/UK/India/SSM-aware) |
| `dock/` | Dock management via dockutil |
| `extension-attributes/` | Jamf EAs for app usage, uptime, iCloud, Office, etc. |
| `filevault/` | FileVault key reissue, bootstrap token escrow |
| `jamf-api/` | API-driven scripts: managed status, groups, assignments |
| `mdm-migration/` | Mosyle removal scripts (used during MDM migration) |
| `microsoft-office/` | Office kill/cleanup scripts |
| `misc/` | System config, logout, user management, utilities |
| `networking/` | WiFi/SSID detection and cleanup, IPv6 |
| `rosetta/` | Rosetta 2 silent install for Apple Silicon |
| `setup-your-mac/` | DEPNotify and Setup Your Mac enrollment workflows |
| `software-updates/` | macOS update enforcement, Nudge, swupdate |
| `vpn/` | Zscaler, Pritunl, Tunnelblick scripts |
| `drafts/` | Work-in-progress scripts, not production-ready |

## Credentials

Scripts that previously contained hardcoded API credentials have been sanitized. Any script with a `⚠️ CREDENTIAL WARNING` header requires you to supply values for:

- `YOUR_CLIENT_ID_HERE` — Jamf Pro API client ID
- `YOUR_CLIENT_SECRET_HERE` — Jamf Pro API client secret
- `YOUR_PASSWORD_HERE` — service account password

Use environment variables or a secrets manager rather than hardcoding these values.

Affected scripts: `jamf-api/Users with multiple computers jamf run for csv.sh`, `jamf-api/create multi_owner_devcie csv.sh`, `jamf-api/check for stale YES entris for multi_owner_device EA.sh`, `jamf-api/download all jamf pkg's via api call.sh`, `jamf-api/Update Set_Jamf_Pro_Computers_To_Managed_Status.sh`, `misc/export variables.sh`, `misc/update_static_group_from_serials.sh`

## Notes

- Scripts are written for Jamf Pro and target macOS 12+
- Some scripts use Jamf script parameters (`$4`, `$5`, etc.) — see inline comments
- Company-specific domain names and SSIDs have been genericized to `mycompany`
- `drafts/` contains WIP scripts kept for reference only
