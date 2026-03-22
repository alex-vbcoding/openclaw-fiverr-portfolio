# Password Manager Integration

Securely retrieve credentials from Bitwarden, 1Password, or Keeper Security without exposing sensitive data.

## Trigger Conditions

Use this skill when the user needs to:
- Retrieve login credentials for a service
- Get TOTP codes for 2FA
- Access API keys or tokens
- Find secure notes or documents
- Check password strength or breaches
- Generate secure passwords
- Audit password reuse

Keywords: "password for", "login to", "credentials", "2FA code", "TOTP", "API key", "vault"

## Instructions

### Supported Password Managers

1. **Bitwarden** (via `bw` CLI)
2. **1Password** (via `op` CLI)
3. **Keeper Security** (via `keeper` CLI)
4. **pass** (Unix password manager)

### Security Model

**🔒 CRITICAL: This skill NEVER returns passwords in plaintext to the conversation.**

Instead, it:
- Copies passwords to clipboard (auto-clear after 45s)
- Fills forms via browser automation
- Provides passwords to other tools (SSH, API calls) without exposing them
- Returns masked values in chat (e.g., "••••••••")

### Setup

#### Bitwarden
```bash
# Install CLI
npm install -g @bitwarden/cli

# Login (one-time)
bw login

# Unlock vault (session-based)
export BW_SESSION=$(bw unlock --raw)
```

#### 1Password
```bash
# Install CLI
brew install 1password-cli

# Sign in (one-time)
op signin

# Subsequent sessions
eval $(op signin)
```

#### Keeper
```bash
# Install CLI
pip install keepercommander

# Login
keeper login
```

### Basic Operations

**Search for credentials (Bitwarden):**
```bash
# Search by name
bw list items --search "github" --session $BW_SESSION | \
  jq '.[] | {name, username: .login.username, id}'
```

**Retrieve specific credential (Bitwarden):**
```bash
# Get password (copy to clipboard, don't print)
bw get password "github.com" --session $BW_SESSION | pbcopy

# Get username
bw get username "github.com" --session $BW_SESSION
```

**Get TOTP code (Bitwarden):**
```bash
bw get totp "github.com" --session $BW_SESSION
# Output: 123456 (6-digit code)
```

**1Password equivalent:**
```bash
# Get password
op item get "GitHub" --fields password --session $OP_SESSION

# Get TOTP
op item get "GitHub" --otp --session $OP_SESSION
```

### Safe Password Delivery

**Method 1: Clipboard (auto-clear):**
```bash
# Copy password and auto-clear after 45 seconds
PASSWORD=$(bw get password "$SITE" --session $BW_SESSION)
echo -n "$PASSWORD" | pbcopy
(sleep 45 && pbcopy < /dev/null &)
echo "Password copied to clipboard (auto-clears in 45s)"
```

**Method 2: Environment variable (process-scoped):**
```bash
# Use for SSH or API calls without exposing
export API_KEY=$(bw get password "API_KEY_NAME" --session $BW_SESSION)
curl -H "Authorization: Bearer $API_KEY" https://api.example.com
unset API_KEY
```

**Method 3: Temporary file (encrypted ramdisk):**
```bash
# For applications that need file-based credentials
PASSWORD_FILE=$(mktemp -t password.XXXXXX)
chmod 600 "$PASSWORD_FILE"
bw get password "$SITE" --session $BW_SESSION > "$PASSWORD_FILE"
# Use file...
shred -u "$PASSWORD_FILE"  # Secure delete
```

**Method 4: Browser automation:**
```bash
# Use with browser tool to auto-fill login forms
USERNAME=$(bw get username "$SITE" --session $BW_SESSION)
PASSWORD=$(bw get password "$SITE" --session $BW_SESSION)

# Fill form via browser automation (password never shown)
browser --action fill --selector "#username" --value "$USERNAME"
browser --action fill --selector "#password" --value "$PASSWORD"
browser --action click --selector "button[type=submit]"
```

### Password Generation

**Generate strong password:**
```bash
# Bitwarden
bw generate --length 32 --uppercase --lowercase --number --special

# 1Password
op item create --category=password --generate-password='letters,digits,symbols,32'

# Custom (using OpenSSL)
openssl rand -base64 32 | tr -d "=+/" | cut -c1-32
```

### Vault Management

**List all items:**
```bash
bw list items --session $BW_SESSION | \
  jq '.[] | {name, username: .login.username, folder: .folderId}'
```

**Search by folder:**
```bash
bw list items --folderid $FOLDER_ID --session $BW_SESSION
```

**Check for weak passwords:**
```bash
# Get all passwords and check strength
bw list items --session $BW_SESSION | \
  jq -r '.[] | select(.login.password != null) | .login.password' | \
  while read pass; do
    # Check length and complexity
    if [ ${#pass} -lt 12 ]; then
      echo "Weak password found (length: ${#pass})"
    fi
  done
```

**Audit password reuse:**
```bash
# Find duplicate passwords (security risk)
bw list items --session $BW_SESSION | \
  jq -r '.[] | select(.login.password != null) | .login.password' | \
  sort | uniq -d
```

### 2FA/TOTP Management

**Get current TOTP code:**
```bash
CODE=$(bw get totp "github.com" --session $BW_SESSION)
echo "Your 2FA code: $CODE (expires in ~30 seconds)"
```

**Auto-submit 2FA:**
```bash
# Combined with browser automation
TOTP=$(bw get totp "$SITE" --session $BW_SESSION)
browser --action fill --selector "#totp-code" --value "$TOTP"
browser --action click --selector "button.verify"
```

### Secure Notes & Documents

**Retrieve secure note:**
```bash
bw get item "SSH Private Key" --session $BW_SESSION | \
  jq -r '.notes' > ~/.ssh/id_rsa_temp
chmod 600 ~/.ssh/id_rsa_temp
```

**Get API documentation:**
```bash
# Store API docs, credentials together
bw get item "Stripe API" --session $BW_SESSION | jq -r '{
  apiKey: .fields[] | select(.name=="API Key").value,
  docs: .notes
}'
```

### Session Management

**Check session status:**
```bash
# Bitwarden
if [ -z "$BW_SESSION" ] || ! bw unlock --check --session $BW_SESSION 2>/dev/null; then
  echo "Vault locked. Please unlock:"
  export BW_SESSION=$(bw unlock --raw)
fi
```

**Lock vault after timeout:**
```bash
# Auto-lock after 15 minutes of inactivity
(sleep 900 && bw lock &)
```

### Integration Examples

**SSH with vault-stored key:**
```bash
HOSTNAME=$(bw get username "server.example.com" --session $BW_SESSION)
KEY_PASS=$(bw get password "SSH Key Passphrase" --session $BW_SESSION)

# Use key with passphrase from vault
ssh-add ~/.ssh/id_rsa <<< "$KEY_PASS"
ssh "$HOSTNAME"
```

**API authenticated requests:**
```bash
# Get API key from vault, make request, never expose key
API_KEY=$(bw get password "OpenAI API" --session $BW_SESSION)
RESPONSE=$(curl -s -H "Authorization: Bearer $API_KEY" https://api.openai.com/v1/models)
unset API_KEY
echo "$RESPONSE" | jq '.data[].id'
```

**Database connection:**
```bash
DB_PASS=$(bw get password "PostgreSQL Production" --session $BW_SESSION)
PGPASSWORD="$DB_PASS" psql -h db.example.com -U admin -d production
unset DB_PASS PGPASSWORD
```

### Best Practices

1. **Never log passwords** - Use masked output: `echo "Password: ••••••••"`
2. **Clear clipboard** - Auto-clear after 45-60 seconds
3. **Lock on idle** - Auto-lock vault after timeout
4. **Audit regularly** - Check for weak/reused passwords
5. **Use TOTP over SMS** - More secure 2FA
6. **Rotate credentials** - Especially after exposure
7. **Separate vaults** - Personal vs work vs shared

### Error Handling

- **Vault locked:** Prompt user to unlock with master password
- **Item not found:** Suggest similar names, fuzzy match
- **Session expired:** Re-authenticate automatically if possible
- **Multiple matches:** List options for user to choose
- **Network error (cloud vaults):** Fallback to cached/offline mode

## Configuration

See `references/vault-config.json` for vault settings and preferences.

## References

- `references/vault-config.json` - Vault connection settings
- `references/security-policy.json` - Auto-lock, clipboard clear timings
- `scripts/vault-health.sh` - Check for weak/reused passwords
- `scripts/emergency-access.sh` - Emergency credential recovery

## Limitations

- Requires CLI tools installed (`bw`, `op`, `keeper`)
- Master password needed for vault unlock
- Cloud vaults need internet connectivity
- Some features require premium subscriptions
- Biometric unlock may not work in headless mode

## Example Interactions

**User:** "Get my GitHub password"  
**Agent:** *Retrieves from vault, copies to clipboard*  
"✓ GitHub password copied to clipboard.
- Username: john.doe@example.com
- Password: •••••••••••••• (clipboard, auto-clears in 45s)
- 2FA: TOTP available

Need the 2FA code too?"

**User:** "Yes, give me the 2FA code"  
**Agent:** *Generates TOTP*  
"Your GitHub 2FA code: **582 914**
(Expires in 23 seconds, refreshes to new code after)"

**User:** "Log me into AWS console"  
**Agent:** *Opens browser, retrieves credentials, auto-fills securely*  
"✓ Logging into AWS Console...
- Account: Production (123456789012)
- User: admin@company.com
- Region: us-east-1

[Browser opened and credentials filled automatically]
Waiting for 2FA prompt..."

**User:** "Check my password security"  
**Agent:** *Audits vault*  
"🔐 Vault Security Audit:

**Summary:**
- Total items: 247
- Weak passwords: 12 ⚠️
- Reused passwords: 8 ⚠️
- No 2FA enabled: 34 ⚠️

**Top Issues:**
1. 'Old Email' - password only 6 characters
2. 'Netflix' - password reused on 3 sites
3. 'Bank Account' - no 2FA configured!

**Recommendations:**
- Update weak passwords (I can generate strong ones)
- Enable 2FA on financial accounts
- Unique passwords for each service

Want me to help fix these?"

**User:** "Generate a strong password for my new account"  
**Agent:** *Generates secure password*  
"✓ Generated strong password (32 characters):
`Kx9#mP2$vL8@nQ5!rT7&wZ4*jH6^bN3%`

Copied to clipboard (auto-clears in 45s).

Characteristics:
- Length: 32
- Uppercase: ✓
- Lowercase: ✓
- Numbers: ✓
- Symbols: ✓
- Entropy: ~191 bits (excellent)

Save this to your vault?"
