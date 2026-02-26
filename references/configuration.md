# HHMail Configuration Reference (Hostinger)

Configuration file location: `~/.config/himalaya/config.toml`

---

## Hostinger Account Setup

### Account Name Convention

The account name (section key) is derived from the **domain part of your email, without the TLD**:

| Email | Account name |
|-------|-------------|
| `povilas@pavasarisuzkalnu.com` | `pavasarisuzkalnu` |
| `hello@mycompany.com` | `mycompany` |
| `info@mybrand.net` | `mybrand` |

This name appears in two places in the config — **both must match**:
- `[accounts.<NAME>]`
- `[accounts.<NAME>.folder.aliases]`

---

## Full Hostinger Configuration

```toml
[accounts.pavasarisuzkalnu]
default = true
email = "povilas@pavasarisuzkalnu.com"
display-name = "povilas"
downloads-dir = "~/Downloads"

backend.type = "imap"
backend.host = "imap.hostinger.com"
backend.port = 993
backend.login = "povilas@pavasarisuzkalnu.com"
backend.encryption.type = "tls"
backend.auth.type = "password"
backend.auth.raw = "your-password-here"

message.send.backend.type = "smtp"
message.send.backend.host = "smtp.hostinger.com"
message.send.backend.port = 465
message.send.backend.login = "povilas@pavasarisuzkalnu.com"
message.send.backend.encryption.type = "tls"
message.send.backend.auth.type = "password"
message.send.backend.auth.raw = "your-password-here"

[accounts.pavasarisuzkalnu.folder.aliases]
inbox = "INBOX"
sent = "INBOX.Sent"
drafts = "INBOX.Drafts"
trash = "INBOX.Trash"
junk = "INBOX.Junk"
```

**Critical Hostinger settings:**
- IMAP port: **993** with `tls` (not start-tls)
- SMTP port: **465** with `tls` (not 587 / not start-tls)
- Folder prefix: **`INBOX.`** (e.g. `INBOX.Sent`, `INBOX.Drafts`)
- Folder aliases key: **`folder.aliases`** (plural — `folder.alias` without the `s` will not work)

---

## Password Options

### Raw password (simple, less secure)

```toml
backend.auth.raw = "your-password"
message.send.backend.auth.raw = "your-password"
```

Suitable for personal machines or testing. Avoid committing the config file to version control.

### Password from command (recommended)

Store the password in a password manager and retrieve it with a shell command:

```toml
backend.auth.type = "password"
backend.auth.cmd = "pass show hostinger/myaccount"

message.send.backend.auth.type = "password"
message.send.backend.auth.cmd = "pass show hostinger/myaccount"
```

Examples using macOS Keychain:

```toml
backend.auth.cmd = "security find-generic-password -a you@domain.com -s hostinger-imap -w"
message.send.backend.auth.cmd = "security find-generic-password -a you@domain.com -s hostinger-smtp -w"
```

Store the password in macOS Keychain first:

```bash
security add-generic-password -a you@domain.com -s hostinger-imap -w "your-password"
security add-generic-password -a you@domain.com -s hostinger-smtp -w "your-password"
```

### System keyring

```toml
backend.auth.type = "password"
backend.auth.keyring = "hostinger-imap-myaccount"
```

Then store the password:

```bash
himalaya account configure myaccount
```

---

## Multiple Hostinger Accounts

```toml
[accounts.domain1]
default = true
email = "user@domain1.com"
display-name = "User"
downloads-dir = "~/Downloads"

backend.type = "imap"
backend.host = "imap.hostinger.com"
backend.port = 993
backend.login = "user@domain1.com"
backend.encryption.type = "tls"
backend.auth.type = "password"
backend.auth.raw = "password1"

message.send.backend.type = "smtp"
message.send.backend.host = "smtp.hostinger.com"
message.send.backend.port = 465
message.send.backend.login = "user@domain1.com"
message.send.backend.encryption.type = "tls"
message.send.backend.auth.type = "password"
message.send.backend.auth.raw = "password1"

[accounts.domain1.folder.aliases]
inbox = "INBOX"
sent = "INBOX.Sent"
drafts = "INBOX.Drafts"
trash = "INBOX.Trash"
junk = "INBOX.Junk"


[accounts.domain2]
email = "admin@domain2.com"
display-name = "Admin"
downloads-dir = "~/Downloads"

backend.type = "imap"
backend.host = "imap.hostinger.com"
backend.port = 993
backend.login = "admin@domain2.com"
backend.encryption.type = "tls"
backend.auth.type = "password"
backend.auth.raw = "password2"

message.send.backend.type = "smtp"
message.send.backend.host = "smtp.hostinger.com"
message.send.backend.port = 465
message.send.backend.login = "admin@domain2.com"
message.send.backend.encryption.type = "tls"
message.send.backend.auth.type = "password"
message.send.backend.auth.raw = "password2"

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
```

---

## Hostinger Folder Reference

Hostinger uses the `INBOX.` prefix for all non-inbox folders:

| Alias | Real folder path |
|-------|-----------------|
| `inbox` | `INBOX` |
| `sent` | `INBOX.Sent` |
| `drafts` | `INBOX.Drafts` |
| `trash` | `INBOX.Trash` |
| `junk` | `INBOX.Junk` |

With aliases configured, you can use the short names:

```bash
himalaya envelope list --folder sent
himalaya envelope list --folder drafts
```

Or the full path:

```bash
himalaya envelope list --folder "INBOX.Sent"
```

---

## Optional Settings

### Signature

```toml
[accounts.myaccount]
signature = "Best regards,\nYour Name"
signature-delim = "-- \n"
```

### Custom downloads directory

```toml
[accounts.myaccount]
downloads-dir = "~/Downloads/email"
```

### Editor for composing

Set via environment variable (not in config):

```bash
export EDITOR="vim"
# or
export EDITOR="nano"
```
