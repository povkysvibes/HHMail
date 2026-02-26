---
name: HHMail
description: "CLI email client for Hostinger mail accounts using Himalaya. Use `himalaya` to list, read, write, reply, forward, search, and organize emails. Pre-configured for Hostinger IMAP/SMTP servers with correct folder structure."
homepage: https://github.com/pimalaya/himalaya
metadata:
  {
    "openclaw":
      {
        "emoji": "📬",
        "requires": { "bins": ["himalaya"] },
        "install":
          [
            {
              "id": "brew",
              "kind": "brew",
              "formula": "himalaya",
              "bins": ["himalaya"],
              "label": "Install Himalaya (brew)",
            },
          ],
      },
  }
---

# HHMail — Himalaya for Hostinger

HHMail is a Himalaya-based CLI email skill pre-configured for **Hostinger** email accounts.

Hostinger IMAP/SMTP servers and folder paths are set automatically. You just provide your email, display name, and password.

## References

- `references/configuration.md` (Hostinger config details, account naming, folder aliases)
- `references/message-composition.md` (MML syntax for composing emails)
- `scripts/setup.sh` (interactive setup script — easiest way to get started)

---

## Quick Setup (Recommended)

Run the setup script. It will ask for your credentials and generate `~/.config/himalaya/config.toml` automatically:

```bash
bash ~/.claude/skills/HHMail/scripts/setup.sh
```

The script will ask for:
- Your Hostinger email address (e.g. `you@yourdomain.com`)
- Your display name
- Your email password
- Your downloads directory (default: `~/Downloads`)

It derives the account name from your email domain automatically.

---

## Manual Setup

Create `~/.config/himalaya/config.toml` with the block below. Replace the four values marked `<...>`:

```toml
[accounts.<ACCOUNT_NAME>]
default = true
email = "<EMAIL>"
display-name = "<DISPLAY_NAME>"
downloads-dir = "~/Downloads"

backend.type = "imap"
backend.host = "imap.hostinger.com"
backend.port = 993
backend.login = "<EMAIL>"
backend.encryption.type = "tls"
backend.auth.type = "password"
backend.auth.raw = "<PASSWORD>"

message.send.backend.type = "smtp"
message.send.backend.host = "smtp.hostinger.com"
message.send.backend.port = 465
message.send.backend.login = "<EMAIL>"
message.send.backend.encryption.type = "tls"
message.send.backend.auth.type = "password"
message.send.backend.auth.raw = "<PASSWORD>"

[accounts.<ACCOUNT_NAME>.folder.aliases]
inbox = "INBOX"
sent = "INBOX.Sent"
drafts = "INBOX.Drafts"
trash = "INBOX.Trash"
junk = "INBOX.Junk"
```

**Account name rule:** use the domain part of your email without the TLD.
- `you@pavasarisuzkalnu.com` → `pavasarisuzkalnu`
- `hello@mycompany.com` → `mycompany`

Both occurrences of `<ACCOUNT_NAME>` in the config (the section header and the folder aliases header) must match.

---

## Verifying the Setup

```bash
# Check himalaya is installed
himalaya --version

# List your folders (good connectivity test)
himalaya folder list

# List inbox messages
himalaya envelope list
```

---

## Common Operations

### List Folders

```bash
himalaya folder list
```

### List Emails

```bash
# Inbox (default)
himalaya envelope list

# Specific Hostinger folder
himalaya envelope list --folder "INBOX.Sent"
himalaya envelope list --folder "INBOX.Drafts"

# Paginate
himalaya envelope list --page 1 --page-size 20
```

### Search Emails

```bash
himalaya envelope list from someone@example.com subject meeting
```

### Read an Email

```bash
himalaya message read 42
```

### Write a New Email

Interactive (opens $EDITOR):

```bash
himalaya message write
```

Send directly from stdin:

```bash
cat << 'EOF' | himalaya template send
From: you@yourdomain.com
To: recipient@example.com
Subject: Hello

Message body here.
EOF
```

With header flags:

```bash
himalaya message write -H "To:recipient@example.com" -H "Subject:Test" "Body here"
```

### Reply / Reply-All / Forward

```bash
himalaya message reply 42
himalaya message reply 42 --all
himalaya message forward 42
```

### Move / Copy / Delete

```bash
himalaya message move 42 "INBOX.Sent"
himalaya message copy 42 "INBOX.Drafts"
himalaya message delete 42
```

### Manage Flags

```bash
himalaya flag add 42 --flag seen
himalaya flag remove 42 --flag seen
```

### Download Attachments

```bash
himalaya attachment download 42
himalaya attachment download 42 --dir ~/Downloads
```

---

## Multiple Hostinger Accounts

Add additional accounts to the same config file:

```toml
[accounts.domain1]
default = true
email = "user@domain1.com"
# ... full config for domain1 ...

[accounts.domain1.folder.aliases]
inbox = "INBOX"
sent = "INBOX.Sent"
drafts = "INBOX.Drafts"
trash = "INBOX.Trash"
junk = "INBOX.Junk"

[accounts.domain2]
email = "user@domain2.com"
# ... full config for domain2 ...

[accounts.domain2.folder.aliases]
inbox = "INBOX"
sent = "INBOX.Sent"
drafts = "INBOX.Drafts"
trash = "INBOX.Trash"
junk = "INBOX.Junk"
```

Switch between accounts:

```bash
himalaya --account domain2 envelope list
himalaya account list
```

---

## Output Formats

```bash
himalaya envelope list --output json
himalaya envelope list --output plain
```

## Debugging

```bash
RUST_LOG=debug himalaya envelope list
RUST_LOG=trace RUST_BACKTRACE=1 himalaya envelope list
```

## Tips

- Hostinger folder paths use the `INBOX.` prefix (e.g. `INBOX.Sent`, not just `Sent`). The folder aliases handle this transparently — commands like `himalaya envelope list --folder sent` will work.
- For rich emails with attachments, use MML syntax (see `references/message-composition.md`).
- Store passwords more securely using a command: `backend.auth.cmd = "pass show hostinger/myaccount"` (see `references/configuration.md`).
- Use `himalaya --help` or `himalaya <command> --help` for detailed usage.
