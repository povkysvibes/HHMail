#!/usr/bin/env bash
# HHMail Setup Script — Hostinger + Himalaya
# Generates ~/.config/himalaya/config.toml for a Hostinger email account.
#
# Interactive:     bash setup.sh
# Non-interactive: bash setup.sh --non-interactive --email EMAIL --name "Name" --password PASS

set -euo pipefail

CONFIG_DIR="$HOME/.config/himalaya"
CONFIG_FILE="$CONFIG_DIR/config.toml"

# ── defaults ──────────────────────────────────────────────────────────────────
NON_INTERACTIVE=false
OPT_EMAIL=""
OPT_NAME=""
OPT_PASSWORD=""
OPT_DOWNLOADS_DIR=""

# ── argument parsing ──────────────────────────────────────────────────────────
usage() {
    cat <<EOF
Usage: setup.sh [OPTIONS]

Options:
  --email EMAIL           Email address (required in non-interactive mode)
  --name "Display Name"   Display name (required in non-interactive mode)
  --password PASS         Email password (required in non-interactive mode)
  --downloads-dir DIR     Downloads directory (default: ~/Downloads)
  --non-interactive       Run without prompts (requires --email, --name, --password)
  --help, -h              Show this help

Examples:
  # Interactive setup (guided prompts):
  bash setup.sh

  # Non-interactive setup (agent/automation use):
  bash setup.sh --non-interactive --email you@domain.com --name "Your Name" --password "secret"
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --email)           OPT_EMAIL="$2";         shift 2 ;;
        --name)            OPT_NAME="$2";          shift 2 ;;
        --password)        OPT_PASSWORD="$2";      shift 2 ;;
        --downloads-dir)   OPT_DOWNLOADS_DIR="$2"; shift 2 ;;
        --non-interactive) NON_INTERACTIVE=true;   shift   ;;
        --help|-h)         usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage >&2; exit 1 ;;
    esac
done

# ── colours (disabled in non-interactive mode) ────────────────────────────────
if [[ "$NON_INTERACTIVE" == "false" ]] && [[ -t 1 ]]; then
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[1;33m'
    CYAN='\033[0;36m'
    BOLD='\033[1m'
    RESET='\033[0m'
else
    RED=''; GREEN=''; YELLOW=''; CYAN=''; BOLD=''; RESET=''
fi

info()    { echo -e "${CYAN}${BOLD}→${RESET} $*"; }
success() { echo -e "${GREEN}${BOLD}✓${RESET} $*"; }
warn()    { echo -e "${YELLOW}${BOLD}!${RESET} $*"; }
error()   { echo -e "${RED}${BOLD}✗${RESET} $*" >&2; }

# ── helpers ───────────────────────────────────────────────────────────────────

# Derive account name from email: user@pavasarisuzkalnu.com → pavasarisuzkalnu
derive_account_name() {
    local email="$1"
    local domain="${email##*@}"       # pavasarisuzkalnu.com
    local name="${domain%.*}"         # pavasarisuzkalnu  (strips last .xxx)
    # Sanitise: lowercase, replace anything not alphanumeric/hyphen with hyphen
    echo "$name" | tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9-' '-' | sed 's/-$//'
}

check_himalaya() {
    if ! command -v himalaya &>/dev/null; then
        error "Himalaya is not installed."
        echo
        echo "Install it with one of:"
        echo "  brew install himalaya"
        echo "  cargo install himalaya"
        echo "  https://github.com/pimalaya/himalaya/releases"
        exit 1
    fi
    success "Himalaya found: $(himalaya --version 2>&1 | head -1)"
}

prompt() {
    local var_name="$1"
    local prompt_text="$2"
    local default="${3:-}"
    local value

    if [[ -n "$default" ]]; then
        read -rp "$(echo -e "${BOLD}${prompt_text}${RESET} [${default}]: ")" value
        value="${value:-$default}"
    else
        while [[ -z "${value:-}" ]]; do
            read -rp "$(echo -e "${BOLD}${prompt_text}${RESET}: ")" value
            [[ -z "$value" ]] && warn "This field is required."
        done
    fi

    printf -v "$var_name" '%s' "$value"
}

prompt_password() {
    local var_name="$1"
    local value value2

    while true; do
        read -rsp "$(echo -e "${BOLD}Email password${RESET}: ")" value
        echo
        read -rsp "$(echo -e "${BOLD}Confirm password${RESET}: ")" value2
        echo
        if [[ "$value" == "$value2" ]]; then
            break
        fi
        warn "Passwords do not match. Try again."
    done

    printf -v "$var_name" '%s' "$value"
}

backup_existing_config() {
    if [[ -f "$CONFIG_FILE" ]]; then
        local backup="${CONFIG_FILE}.bak.$(date +%Y%m%d%H%M%S)"
        warn "Existing config found. Backing up to: $backup"
        cp "$CONFIG_FILE" "$backup"
    fi
}

# ── account block writer ───────────────────────────────────────────────────────

write_account_block() {
    local account_name="$1"
    local email="$2"
    local display_name="$3"
    local password="$4"
    local downloads_dir="$5"
    local is_default="$6"   # "true" or "false"

    cat <<TOML

[accounts.${account_name}]
default = ${is_default}
email = "${email}"
display-name = "${display_name}"
downloads-dir = "${downloads_dir}"

backend.type = "imap"
backend.host = "imap.hostinger.com"
backend.port = 993
backend.login = "${email}"
backend.encryption.type = "tls"
backend.auth.type = "password"
backend.auth.raw = "${password}"

message.send.backend.type = "smtp"
message.send.backend.host = "smtp.hostinger.com"
message.send.backend.port = 465
message.send.backend.login = "${email}"
message.send.backend.encryption.type = "tls"
message.send.backend.auth.type = "password"
message.send.backend.auth.raw = "${password}"

[accounts.${account_name}.folder.aliases]
inbox = "INBOX"
sent = "INBOX.Sent"
drafts = "INBOX.Drafts"
trash = "INBOX.Trash"
junk = "INBOX.Junk"
TOML
}

# ═════════════════════════════════════════════════════════════════════════════
# NON-INTERACTIVE MODE
# ═════════════════════════════════════════════════════════════════════════════

if [[ "$NON_INTERACTIVE" == "true" ]]; then

    # Validate required flags
    missing=()
    [[ -z "$OPT_EMAIL"    ]] && missing+=("--email")
    [[ -z "$OPT_NAME"     ]] && missing+=("--name")
    [[ -z "$OPT_PASSWORD" ]] && missing+=("--password")
    if [[ ${#missing[@]} -gt 0 ]]; then
        error "Missing required flags in non-interactive mode: ${missing[*]}"
        usage >&2
        exit 1
    fi

    EMAIL="$OPT_EMAIL"
    DISPLAY_NAME="$OPT_NAME"
    PASSWORD="$OPT_PASSWORD"
    DOWNLOADS_DIR="${OPT_DOWNLOADS_DIR:-$HOME/Downloads}"
    DOWNLOADS_DIR="${DOWNLOADS_DIR/#\~/$HOME}"

    check_himalaya

    ACCOUNT_NAME="$(derive_account_name "$EMAIL")"

    # Determine append vs fresh
    APPEND_MODE=false
    if [[ -f "$CONFIG_FILE" ]]; then
        # Error if account already exists
        if grep -q "^\[accounts\.${ACCOUNT_NAME}\]" "$CONFIG_FILE" 2>/dev/null; then
            error "Account '${ACCOUNT_NAME}' already exists in $CONFIG_FILE"
            error "Remove it manually or use a different email address."
            exit 1
        fi
        APPEND_MODE=true
        IS_DEFAULT="false"
    else
        IS_DEFAULT="true"
    fi

    mkdir -p "$CONFIG_DIR"

    if [[ "$APPEND_MODE" == "true" ]]; then
        write_account_block \
            "$ACCOUNT_NAME" "$EMAIL" "$DISPLAY_NAME" "$PASSWORD" "$DOWNLOADS_DIR" "$IS_DEFAULT" \
            >> "$CONFIG_FILE"
    else
        {
            echo "# Himalaya config — generated by HHMail setup.sh on $(date)"
            write_account_block \
                "$ACCOUNT_NAME" "$EMAIL" "$DISPLAY_NAME" "$PASSWORD" "$DOWNLOADS_DIR" "true"
        } > "$CONFIG_FILE"
    fi

    chmod 600 "$CONFIG_FILE"

    # Test connection — always run in non-interactive mode
    if himalaya --account "$ACCOUNT_NAME" folder list >/dev/null 2>&1; then
        echo "ACCOUNT_NAME=${ACCOUNT_NAME}"
        exit 0
    else
        error "Config written but connection test failed for account '${ACCOUNT_NAME}'."
        error "Check credentials or run: RUST_LOG=debug himalaya --account ${ACCOUNT_NAME} folder list"
        exit 1
    fi
fi

# ═════════════════════════════════════════════════════════════════════════════
# INTERACTIVE MODE (original flow, fully preserved)
# ═════════════════════════════════════════════════════════════════════════════

echo
echo -e "${BOLD}${CYAN}╔══════════════════════════════════════╗${RESET}"
echo -e "${BOLD}${CYAN}║   HHMail Setup — Hostinger + Himalaya ║${RESET}"
echo -e "${BOLD}${CYAN}╚══════════════════════════════════════╝${RESET}"
echo

check_himalaya
echo

# ── check for append mode ──────────────────────────────────────────────────────
APPEND_MODE=false
if [[ -f "$CONFIG_FILE" ]]; then
    echo -e "Config file already exists at ${BOLD}$CONFIG_FILE${RESET}"
    echo
    echo "What would you like to do?"
    echo "  [1] Add a new account to the existing config"
    echo "  [2] Replace the config with a fresh setup"
    echo "  [3] Cancel"
    read -rp "Choice [1]: " choice
    choice="${choice:-1}"

    case "$choice" in
        1) APPEND_MODE=true ;;
        2) backup_existing_config ;;
        3) info "Setup cancelled."; exit 0 ;;
        *) warn "Invalid choice. Treating as add (1)."; APPEND_MODE=true ;;
    esac
    echo
fi

# ── collect account details ────────────────────────────────────────────────────
info "Enter details for your Hostinger email account:"
echo

prompt EMAIL         "Email address"
prompt DISPLAY_NAME  "Display name"
prompt_password      PASSWORD
prompt DOWNLOADS_DIR "Downloads directory" "$HOME/Downloads"

# Expand ~ manually (read doesn't expand it)
DOWNLOADS_DIR="${DOWNLOADS_DIR/#\~/$HOME}"

ACCOUNT_NAME="$(derive_account_name "$EMAIL")"

echo
info "Account name derived from domain: ${BOLD}${ACCOUNT_NAME}${RESET}"
read -rp "$(echo -e "${BOLD}Use this name? [Y/n]${RESET}: ")" yn
if [[ "${yn,,}" == "n" ]]; then
    prompt ACCOUNT_NAME "Account name (letters, numbers, hyphens only)"
fi

# Determine if this should be the default account
IS_DEFAULT="true"
if [[ "$APPEND_MODE" == "true" ]]; then
    read -rp "$(echo -e "${BOLD}Set as default account? [y/N]${RESET}: ")" default_yn
    [[ "${default_yn,,}" == "y" ]] && IS_DEFAULT="true" || IS_DEFAULT="false"
fi

# ── write config ───────────────────────────────────────────────────────────────
mkdir -p "$CONFIG_DIR"

if [[ "$APPEND_MODE" == "true" ]]; then
    # Check if account already exists
    if grep -q "^\[accounts\.${ACCOUNT_NAME}\]" "$CONFIG_FILE" 2>/dev/null; then
        error "Account '${ACCOUNT_NAME}' already exists in $CONFIG_FILE"
        echo "Edit the config file manually or choose a different account name."
        exit 1
    fi
    write_account_block \
        "$ACCOUNT_NAME" "$EMAIL" "$DISPLAY_NAME" "$PASSWORD" "$DOWNLOADS_DIR" "$IS_DEFAULT" \
        >> "$CONFIG_FILE"
    success "Account '${ACCOUNT_NAME}' appended to $CONFIG_FILE"
else
    # Fresh config
    {
        echo "# Himalaya config — generated by HHMail setup.sh on $(date)"
        write_account_block \
            "$ACCOUNT_NAME" "$EMAIL" "$DISPLAY_NAME" "$PASSWORD" "$DOWNLOADS_DIR" "true"
    } > "$CONFIG_FILE"
    success "Config written to $CONFIG_FILE"
fi

# Secure file permissions
chmod 600 "$CONFIG_FILE"
success "File permissions set to 600 (owner read/write only)"

# ── test connection ─────────────────────────────────────────────────────────────
echo
read -rp "$(echo -e "${BOLD}Test the connection now? [Y/n]${RESET}: ")" test_yn
if [[ "${test_yn,,}" != "n" ]]; then
    echo
    info "Connecting to imap.hostinger.com..."
    if himalaya --account "$ACCOUNT_NAME" folder list 2>&1; then
        echo
        success "Connection successful! Your Hostinger account is ready."
    else
        echo
        warn "Connection test failed. Check your credentials and try again."
        echo "You can also run: RUST_LOG=debug himalaya --account ${ACCOUNT_NAME} folder list"
    fi
fi

echo
echo -e "${BOLD}Quick start commands:${RESET}"
echo "  himalaya envelope list                          # list inbox"
echo "  himalaya envelope list --folder sent            # list sent"
echo "  himalaya message write                          # compose new email"
echo "  himalaya message read <id>                      # read an email"
if [[ "$APPEND_MODE" == "true" ]]; then
    echo "  himalaya --account ${ACCOUNT_NAME} envelope list  # use this account"
fi
echo
success "Setup complete."
