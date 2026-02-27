---
name: HHMail
description: "CLI email client for Hostinger mail accounts using Himalaya. Handles setup, sending, receiving, replying, searching, and organising emails — fully agent-driven, no manual terminal commands required from the user."
metadata:
  openclaw:
    emoji: "📬"
    requires:
      bins:
        - himalaya
    install:
      - id: brew
        kind: brew
        formula: himalaya
        bins:
          - himalaya
        label: "Install Himalaya (brew)"
---

# HHMail — Himalaya for Hostinger

> This skill is **agent-driven**. The agent handles installation, configuration, and all email operations. The user does not need to run any terminal commands.

## References

- `references/agent-workflows.md` — flat command reference (read, send, search, multi-account)
- `references/configuration.md` — full Hostinger TOML config details and password options
- `references/message-composition.md` — MML syntax for rich emails and attachments
- `scripts/setup.sh` — setup script (called by agent; also works standalone interactively)

---

## Agent: How to Use This Skill

Read this section fully before acting. Follow the decision trees in order.

---

### Setup Flow

Run this flow whenever the user asks to set up email, or when email commands fail because no config exists.

**Step 1 — Check binary**

```bash
himalaya --version
```

- If installed: continue.
- If missing: the OpenClaw install block should have handled it. If still absent, tell the user and stop.

**Step 2 — Check config**

```bash
test -f ~/.config/himalaya/config.toml && echo "exists" || echo "missing"
```

- If missing → go to Step 3.
- If exists → run `himalaya folder list` to test it.
  - If it succeeds → config is valid. Skip to email operations.
  - If it fails → tell the user the config may have wrong credentials. Ask if they want to reconfigure. If yes → go to Step 3.

**Step 3 — Gather credentials from the user**

Ask in a single message (do not send separate messages for each field):

> "To set up your Hostinger email, I need:
> 1. Your email address (e.g. `you@yourdomain.com`)
> 2. Your display name (shown in the From field)
> 3. Your email password
> 4. Downloads directory for attachments (press Enter for `~/Downloads`)"

**Step 4 — Write config**

Derive the account name: strip everything up to and including `@`, then strip the last `.xxx` TLD.
- `you@company.com` → `company`
- `you@my-brand.net` → `my-brand`

Call the setup script with the collected values:

```bash
bash ~/.claude/skills/HHMail/scripts/setup.sh \
  --non-interactive \
  --email "EMAIL" \
  --name "DISPLAY_NAME" \
  --password "PASSWORD" \
  --downloads-dir "DOWNLOADS_DIR"
```

- Exit code `0`: config written. Stdout contains `ACCOUNT_NAME=name` — save this for subsequent commands.
- Exit code `1`: report the error output to the user. Offer to retry.

**Step 5 — Confirm and report**

```bash
himalaya --account ACCOUNT_NAME folder list
```

If it succeeds, tell the user their email is set up and ready. Give them examples of what they can ask for (check inbox, send an email, etc.).

---

### Reading Email

When the user asks to check, read, or open emails:

```bash
# Show inbox (default)
himalaya envelope list

# More results
himalaya envelope list --page-size 50

# Show a specific folder
himalaya envelope list --folder sent
himalaya envelope list --folder "INBOX.Sent"

# Read a specific email (ID from the envelope list)
himalaya message read ID

# Download attachments
himalaya attachment download ID
```

Present the results in a readable summary. For email body output, summarise the content rather than dumping raw text unless the user asks for the full message.

**Hostinger folder names** (both aliases and full paths work):

| Say | Command uses |
|-----|-------------|
| inbox | `INBOX` |
| sent | `INBOX.Sent` |
| drafts | `INBOX.Drafts` |
| trash | `INBOX.Trash` |
| junk | `INBOX.Junk` |

---

### Sending Email

**Never use `himalaya message write` without flags** — it opens `$EDITOR` interactively and blocks.

For short messages (single-line body):

```bash
himalaya message write \
  -H "To:RECIPIENT" \
  -H "Subject:SUBJECT" \
  "BODY"
```

For multi-line or formatted messages:

```bash
printf "From: FROM_EMAIL\nTo: TO_EMAIL\nSubject: SUBJECT\n\nBODY" \
  | himalaya template send
```

For messages with file attachments (MML syntax):

```bash
printf "From: FROM\nTo: TO\nSubject: SUBJECT\n\nSee attached.\n\n<#part filename=/path/to/file.pdf><#/part>" \
  | himalaya template send
```

Confirm the send to the user. If the command errors, show the error and ask if they want to retry.

---

### Replying to Email

First read the email to show the user what they are replying to:

```bash
himalaya message read ID
```

Then send the reply non-interactively using the original message ID:

```bash
# Get the message-id header
MSG_ID=$(himalaya message read ID --output json | python3 -c "import sys,json; print(json.load(sys.stdin).get('message-id',''))")

# Send reply
printf "From: FROM\nTo: ORIGINAL_SENDER\nIn-Reply-To: ${MSG_ID}\nSubject: Re: ORIGINAL_SUBJECT\n\nREPLY_BODY" \
  | himalaya template send
```

If `python3` is unavailable, skip the `In-Reply-To` header — the reply will still send, just without threading.

---

### Searching Email

```bash
# By sender
himalaya envelope list from sender@example.com

# By subject keyword
himalaya envelope list subject keyword

# Both
himalaya envelope list from sender@example.com subject meeting

# In a specific folder
himalaya envelope list --folder sent from someone@example.com
```

Show matching results to the user in a readable list.

---

### Multiple Accounts

```bash
# List all configured accounts
himalaya account list

# Use a specific account for any command
himalaya --account ACCOUNT_NAME envelope list
himalaya --account ACCOUNT_NAME message read ID
```

When the user has multiple accounts, always confirm which account to use before acting.

---

<!-- USER DOCUMENTATION BELOW — informational only, not agent instructions -->

---

## What This Skill Does

HHMail connects Himalaya CLI to your Hostinger email account. The agent handles:
- Installing Himalaya if needed
- Writing the config file with your Hostinger IMAP/SMTP settings
- All email operations: reading, sending, replying, searching, organising

You just tell the agent what you need in plain language.

---

## Manual Config Reference

If you need to inspect or edit the config yourself, it lives at `~/.config/himalaya/config.toml`. Full Hostinger template:

```toml
[accounts.yourdomain]
default = true
email = "you@yourdomain.com"
display-name = "Your Name"
downloads-dir = "~/Downloads"

backend.type = "imap"
backend.host = "imap.hostinger.com"
backend.port = 993
backend.login = "you@yourdomain.com"
backend.encryption.type = "tls"
backend.auth.type = "password"
backend.auth.raw = "your-password"

message.send.backend.type = "smtp"
message.send.backend.host = "smtp.hostinger.com"
message.send.backend.port = 465
message.send.backend.login = "you@yourdomain.com"
message.send.backend.encryption.type = "tls"
message.send.backend.auth.type = "password"
message.send.backend.auth.raw = "your-password"

[accounts.yourdomain.folder.aliases]
inbox = "INBOX"
sent = "INBOX.Sent"
drafts = "INBOX.Drafts"
trash = "INBOX.Trash"
junk = "INBOX.Junk"
```

See `references/configuration.md` for password manager and keychain options.

---

## Verifying the Setup

```bash
himalaya --version              # confirm himalaya is installed
himalaya folder list            # list folders (tests IMAP connection)
himalaya envelope list          # list inbox messages
```

---

## Debugging

```bash
RUST_LOG=debug himalaya folder list
RUST_LOG=trace RUST_BACKTRACE=1 himalaya envelope list
```
