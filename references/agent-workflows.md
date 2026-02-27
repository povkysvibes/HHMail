# Agent Workflows — HHMail Command Reference

Flat command reference for agent use. No prose — copy and run.

---

## Account Name Derivation

Strip everything up to and including `@`, then strip the last `.xxx` TLD suffix.

| Email | Account name |
|-------|-------------|
| `user@company.com` | `company` |
| `admin@my-brand.net` | `my-brand` |
| `info@shop.co.uk` | `shop` |
| `povilas@pavasarisuzkalnu.com` | `pavasarisuzkalnu` |

---

## Setup — Non-Interactive (agent use)

```bash
bash ~/.claude/skills/HHMail/scripts/setup.sh \
  --non-interactive \
  --email "EMAIL" \
  --name "DISPLAY NAME" \
  --password "PASSWORD"
```

Optional flag:
```bash
  --downloads-dir "/path/to/dir"   # default: ~/Downloads
```

**Exit codes:** `0` = success, `1` = failure (stderr has reason)
**Stdout on success:** `ACCOUNT_NAME=derived-name`
**Always double-quote** `--password` — passwords may contain spaces or special characters.

---

## Binary Check

```bash
himalaya --version          # check installed
brew install himalaya       # install via Homebrew if missing
```

---

## Config Check

```bash
# Check config exists
test -f ~/.config/himalaya/config.toml && echo "exists" || echo "missing"

# Test connection (default account)
himalaya folder list

# Test connection (specific account)
himalaya --account ACCOUNT_NAME folder list

# Debug connection failure
RUST_LOG=debug himalaya --account ACCOUNT_NAME folder list
```

---

## Reading Email

```bash
# List inbox (default account, 20 results)
himalaya envelope list

# More results
himalaya envelope list --page-size 50

# Paginate
himalaya envelope list --page 2 --page-size 20

# Specific folder (use alias or full path)
himalaya envelope list --folder sent
himalaya envelope list --folder "INBOX.Sent"

# JSON output (for structured parsing)
himalaya envelope list --output json

# Read a specific email by ID
himalaya message read ID

# Download all attachments from a message
himalaya attachment download ID
himalaya attachment download ID --dir ~/Downloads
```

---

## Sending Email

**Never use `himalaya message write` without flags — it opens `$EDITOR` interactively.**

```bash
# Short body via flags
himalaya message write \
  -H "To:recipient@example.com" \
  -H "Subject:Subject here" \
  "Body text here"

# Multi-line body via stdin
printf "From: FROM_EMAIL\nTo: TO_EMAIL\nSubject: SUBJECT\n\nBody text here." \
  | himalaya template send

# With CC and BCC
printf "From: FROM\nTo: TO\nCc: CC\nBcc: BCC\nSubject: SUBJ\n\nBody." \
  | himalaya template send

# With file attachment (MML syntax)
printf "From: FROM\nTo: TO\nSubject: SUBJ\n\nSee attached.\n\n<#part filename=/path/to/file.pdf><#/part>" \
  | himalaya template send

# With multiple attachments
printf "From: FROM\nTo: TO\nSubject: SUBJ\n\nFiles:\n\n<#part filename=/path/to/a.pdf><#/part>\n<#part filename=/path/to/b.zip><#/part>" \
  | himalaya template send
```

---

## Replying

```bash
# Reply to sender (opens editor — avoid in agent context)
himalaya message reply ID

# Reply-all (opens editor — avoid in agent context)
himalaya message reply ID --all

# Non-interactive reply: fetch message-id then send via template
MSG_ID=$(himalaya message read ID --output json | python3 -c "import sys,json; print(json.load(sys.stdin).get('message-id',''))")
printf "From: FROM\nTo: TO\nIn-Reply-To: ${MSG_ID}\nSubject: Re: ORIGINAL_SUBJECT\n\nReply body here." \
  | himalaya template send
```

---

## Searching

```bash
# Search by sender
himalaya envelope list from sender@example.com

# Search by subject keyword
himalaya envelope list subject keyword

# Combined sender + subject
himalaya envelope list from sender@example.com subject meeting

# Search in a specific folder
himalaya envelope list --folder sent from someone@example.com
```

---

## Moving / Copying / Deleting

```bash
# Move to folder
himalaya message move ID "INBOX.Sent"

# Copy to folder
himalaya message copy ID "INBOX.Drafts"

# Delete
himalaya message delete ID
```

---

## Flags

```bash
# Mark as read
himalaya flag add ID --flag seen

# Mark as unread
himalaya flag remove ID --flag seen
```

---

## Multiple Accounts

```bash
# List all configured accounts
himalaya account list

# Run any command against a specific account
himalaya --account ACCOUNT_NAME envelope list
himalaya --account ACCOUNT_NAME message read ID
himalaya --account ACCOUNT_NAME folder list
```

---

## Hostinger Folder Reference

| Alias | Real path |
|-------|-----------|
| `inbox` | `INBOX` |
| `sent` | `INBOX.Sent` |
| `drafts` | `INBOX.Drafts` |
| `trash` | `INBOX.Trash` |
| `junk` | `INBOX.Junk` |

Both aliases and full paths work interchangeably in `--folder` flags.
