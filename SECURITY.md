# Security Guidelines

## Password Management

### ⚠️ NEVER commit passwords to Git!

This project requires a sudo password for automated deployments. Follow these guidelines to keep it secure:

### Method 1: Using .env file (Recommended)

1. Copy the example file:
   ```bash
   cp .env.example .env
   ```

2. Edit `.env` and set your credentials:
   ```bash
   DEVOPS_SUDO_PASS=your-actual-password
   ALERT_EMAIL=your-email@gmail.com
   ALERT_SMTP_PASSWORD=your-gmail-app-password
   ```

3. Generate Alertmanager config:
   ```bash
   ./scripts/generate_alertmanager_config.sh
   ```

4. The `.env` and `alertmanager.yml` files are in `.gitignore` and will NOT be committed

### Method 2: Environment Variable

Export the variable in your shell:
```bash
export DEVOPS_SUDO_PASS='your-password'
./scripts/deploy_everything.sh
```

### Method 3: Inline (Less Secure)

Pass it directly when running scripts:
```bash
DEVOPS_SUDO_PASS='your-password' ./scripts/deploy_everything.sh
```

## Files with Password Protection

The following files have been configured to NOT contain hardcoded passwords:

- ✅ `Vagrantfile` - Uses environment variable with safe default
- ✅ `scripts/deploy_logging.sh` - Requires DEVOPS_SUDO_PASS
- ✅ `scripts/deploy_exporters.sh` - Requires DEVOPS_SUDO_PASS
- ✅ `scripts/deploy_everything.sh` - Loads from .env or environment
- ✅ `monitoring/alertmanager/alertmanager.yml` - Generated from template (in .gitignore)
- ✅ `.env` - Added to `.gitignore`

### Email Credentials (Alertmanager)

Alertmanager needs Gmail credentials for sending alerts:

1. **Gmail App Password**: Generate at https://myaccount.google.com/apppasswords
2. **Add to .env**: `ALERT_EMAIL` and `ALERT_SMTP_PASSWORD`
3. **Generate config**: Run `./scripts/generate_alertmanager_config.sh`
4. **Safe template**: `alertmanager.yml.example` is committed (no credentials)
5. **Real config**: `alertmanager.yml` is in .gitignore (NOT committed)

## What's Committed vs. Not Committed

### ✅ Committed (Safe):
- `.env.example` - Template with placeholder values
- `.gitignore` - Includes `.env` and `.env.local`
- Scripts that READ from environment variables
- Configuration files WITHOUT credentials

### ❌ NOT Committed (Sensitive):
- `.env` - Your actual password
- `.env.local` - Local overrides
- Any file with actual credentials

## Checking Before Commit

Before pushing to GitHub, always verify:

```bash
# Check what will be committed
git status

# Make sure .env is NOT in the list
git diff --cached

# Double-check for exposed passwords
grep -r "DEVOPS_SUDO_PASS=" --exclude-dir=.git --exclude=.env.example .
```

## Emergency: Password Already Committed

If you accidentally committed a password:

1. **Change the password immediately** on all VMs
2. Remove from Git history:
   ```bash
   # Remove file from all history
   git filter-branch --force --index-filter \
     "git rm --cached --ignore-unmatch .env" \
     --prune-empty --tag-name-filter cat -- --all
   
   # Force push (WARNING: Destructive!)
   git push origin --force --all
   ```

3. **Rotate all credentials** affected by the leak

## Best Practices

1. ✅ Always use `.env` file for local development
2. ✅ Never hardcode passwords in scripts
3. ✅ Use environment variables for sensitive data
4. ✅ Review changes before committing (`git diff`)
5. ✅ Keep `.env.example` updated but with placeholders
6. ✅ Document required environment variables
7. ❌ Never commit `.env` files
8. ❌ Never share credentials in chat/email
9. ❌ Never log passwords in CI/CD output

## CI/CD Secrets

For Jenkins or other CI/CD systems:

1. Store passwords in Jenkins Credentials
2. Inject as environment variables in Jenkinsfile
3. Never print `DEVOPS_SUDO_PASS` in logs
4. Use masked credential bindings

Example Jenkinsfile:
```groovy
environment {
    DEVOPS_SUDO_PASS = credentials('devops-sudo-password')
}
```
