#!/bin/bash
# ClaudePing installer - Universal notification system for Claude Code
# Usage: curl -fsSL https://raw.githubusercontent.com/zhangmingyuan666/ClaudePing/main/install.sh | bash
# Or: bash install.sh (when running locally)

set -euo pipefail

# ── Configuration ──────────────────────────────────────────────────────────────
HOOK_DIR="$HOME/.claude/hooks"
HOOK_FILE="$HOOK_DIR/notify-claude.sh"
CLAUDE_SETTINGS="$HOME/.claude/settings.local.json"
SCRIPT_SOURCE="https://raw.githubusercontent.com/zhangmingyuan666/ClaudePing/main/bin/notify-claude.sh"

# ── Colors and formatting ──────────────────────────────────────────────────────
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

info()  { echo -e "${GREEN}[ClaudePing]${NC} $*"; }
warn()  { echo -e "${YELLOW}[ClaudePing]${NC} $*"; }
error() { echo -e "${RED}[ClaudePing]${NC} $*" >&2; }
header() { echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"; }

# ── Platform check ───────────────────────────────────────────────────────────────
OS_TYPE=$(uname)
if [[ "$OS_TYPE" == "Darwin" ]]; then
    PLATFORM="macOS"
elif [[ "$OS_TYPE" == "Linux" ]]; then
    PLATFORM="Linux"
else
    error "Unsupported platform: $OS_TYPE"
    error "ClaudePing requires macOS or Linux"
    exit 1
fi

# ── Welcome message ──────────────────────────────────────────────────────────────
header
echo -e "${BLUE}      ClaudePing${NC}"
echo -e "${BLUE}  Universal notifications for Claude Code${NC}"
header
echo

# ── Step 1: Check prerequisites ─────────────────────────────────────────────────
info "Step 1/4: Checking prerequisites..."

# Check for jq
if command -v jq &>/dev/null; then
    info "  ✓ jq is installed: $(jq --version)"
else
    error "  ✗ jq is required but not installed"
    echo ""
    info "Install jq:"
    if [[ "$PLATFORM" == "macOS" ]]; then
        echo "  brew install jq"
    else
        echo "  sudo apt-get install jq  # Ubuntu/Debian"
        echo "  sudo dnf install jq      # Fedora"
    fi
    exit 1
fi

# ── Step 2: Install notification tool ──────────────────────────────────────────
echo ""
info "Step 2/4: Setting up notifications..."

if [[ "$PLATFORM" == "macOS" ]]; then
    if command -v terminal-notifier &>/dev/null; then
        info "  ✓ terminal-notifier already installed"
    elif command -v brew &>/dev/null; then
        info "  Installing terminal-notifier via Homebrew..."
        brew install terminal-notifier || {
            warn "  Failed to install terminal-notifier"
            warn "  Falling back to osascript (native notifications)"
        }
    else
        warn "  Homebrew not found. Using osascript for notifications"
    fi
elif [[ "$PLATFORM" == "Linux" ]]; then
    if command -v notify-send &>/dev/null; then
        info "  ✓ libnotify already installed"
    else
        warn "  notify-send not found. Install libnotify-bin for desktop notifications"
    fi
fi

# ── Step 3: Install hook script ───────────────────────────────────────────────
echo ""
info "Step 3/4: Installing hook script..."

# Create hooks directory
mkdir -p "$HOOK_DIR"

# Try to get script from local directory first
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd || echo "")"
LOCAL_SCRIPT="$SCRIPT_DIR/bin/notify-claude.sh"

if [[ -f "$LOCAL_SCRIPT" ]]; then
    # Use local file
    cp "$LOCAL_SCRIPT" "$HOOK_FILE"
    chmod +x "$HOOK_FILE"
    info "  ✓ Hook script installed from: $LOCAL_SCRIPT"
elif curl -fsSL "$SCRIPT_SOURCE" -o "$HOOK_FILE" 2>/dev/null; then
    # Download from remote
    chmod +x "$HOOK_FILE"
    info "  ✓ Hook script downloaded from remote"
else
    error "  ✗ Failed to install hook script"
    error "  Local file not found at: $LOCAL_SCRIPT"
    error "  Remote download failed: $SCRIPT_SOURCE"
    exit 1
fi

# ── Step 4: Register Claude Code hooks ─────────────────────────────────────────
echo ""
info "Step 4/4: Registering Claude Code hooks..."

# Create settings directory if needed
mkdir -p "$(dirname "$CLAUDE_SETTINGS")"

# Initialize settings file if it doesn't exist
if [[ ! -f "$CLAUDE_SETTINGS" ]]; then
    echo '{}' > "$CLAUDE_SETTINGS"
fi

# Check ifhooks are already registered
HAS_STOP_HOOK=$(jq -e '.hooks.Stop | any(.[].hooks[].command | contains("notify-claude") or contains("notify-on-stop"))' "$CLAUDE_SETTINGS" 2>/dev/null || echo "false")
HAS_NOTIF_HOOK=$(jq -e '.hooks.Notification // false | any(.[].hooks[].command | contains("notify-claude") or contains("notify-on-stop"))' "$CLAUDE_SETTINGS" 2>/dev/null || echo "false")

HOOKS_UPDATED=0

# Initialize hooks object if it doesn't exist
if ! jq -e '.hooks' "$CLAUDE_SETTINGS" &>/dev/null; then
    temp_settings=$(mktemp)
    jq '.hooks = {}' "$CLAUDE_SETTINGS" > "$temp_settings"
    mv "$temp_settings" "$CLAUDE_SETTINGS"
fi

# Register Stop hook
if [[ "$HAS_STOP_HOOK" != "true" ]]; then
    BACKUP_FILE="$CLAUDE_SETTINGS.backup.$(date +%s)"
    cp "$CLAUDE_SETTINGS" "$BACKUP_FILE"

    temp_settings=$(mktemp)
    if jq '.hooks.Stop += [{"hooks": [{"type": "command", "command": "'"$HOOK_FILE"'", "timeout": 10}]}]' "$CLAUDE_SETTINGS" > "$temp_settings" 2>/dev/null; then
        mv "$temp_settings" "$CLAUDE_SETTINGS"
        info "  ✓ Stop hook registered"
        info "  ℹ  Backup saved to: $BACKUP_FILE"
        HOOKS_UPDATED=1
    else
        error "  ✗ Failed to register Stop hook"
        rm -f "$temp_settings"
        exit 1
    fi
else
    info "  ✓ Stop hook already registered"
fi

# Register Notification hook (all events - including permission prompts, idle, etc.)
if [[ "$HAS_NOTIF_HOOK" != "true" ]]; then
    temp_settings=$(mktemp)
    if jq '.hooks.Notification += [{"hooks": [{"type": "command", "command": "'"$HOOK_FILE"'", "timeout": 10}]}]' "$CLAUDE_SETTINGS" > "$temp_settings" 2>/dev/null; then
        mv "$temp_settings" "$CLAUDE_SETTINGS"
        info "  ✓ Notification hook registered (all events)"
        HOOKS_UPDATED=1
    else
        error "  ✗ Failed to register Notification hook"
        rm -f "$temp_settings"
        exit 1
    fi
else
    info "  ✓ Notification hook already registered"
fi

# ── Installation complete ─────────────────────────────────────────────────────
echo ""
header
echo -e "${GREEN}  ✓ Installation Complete!${NC}"
header
echo ""
info "Your Claude Code notification system is now configured."
echo ""
echo -e "${BLUE}How it works:${NC}"
echo "  • When Claude completes a response (Stop hook)"
echo "  • When Claude needs your attention (Notification hook - all events)"
echo "  • Covers: permission prompts, idle input, tool confirmations, and more"
echo "  • Works in Terminal, VSCode, Cursor, and any Claude Code environment"
echo "  • Notifications include a summary of Claude's message"
echo ""
echo -e "${BLUE}Get started:${NC}"
echo "  1. Start a new Claude Code session (or restart existing ones)"
echo "  2. Ask Claude a question"
echo "  3. Switch to another app and wait"
echo "  4. You'll receive notifications when Claude responds"
echo ""
echo -e "${BLUE}Test it (Stop hook):${NC}"
echo "    echo '{\"hook_event_name\":\"Stop\",\"last_assistant_message\":\"Test notification\"}' | $HOOK_FILE"
echo ""
echo -e "${BLUE}Test it (Notification hook):${NC}"
echo "    echo '{\"hook_event_name\":\"Notification\",\"message\":\"Claude is waiting for your input\"}' | $HOOK_FILE"
echo ""
echo -e "${BLUE}Files modified:${NC}"
echo "  • $HOOK_FILE"
echo "  • $CLAUDE_SETTINGS"
echo ""
echo -e "${BLUE}Uninstall:${NC}"
echo "  Edit $CLAUDE_SETTINGS and remove the hooks entries"
echo "  Delete $HOOK_FILE"
echo ""

# ── Test notification & trigger permission prompt ─────────────────────────────
info "Sending a test notification to trigger system permission prompt..."
echo '{"hook_event_name":"Stop","last_assistant_message":"ClaudePing installed successfully! Your notifications are working."}' | "$HOOK_FILE" || true

echo ""
if [[ "$PLATFORM" == "macOS" ]]; then
    warn "If you see a notification permission dialog, please click 'Allow'."
    warn "If not, go to System Settings → Notifications and enable notifications"
    warn "for 'terminal-notifier' (or 'Terminal' / 'Script Editor')."
elif [[ "$PLATFORM" == "Linux" ]]; then
    info "You should see a desktop notification. If not, ensure libnotify is installed."
fi
echo ""

# Additional test with --test flag
if [[ "${1:-}" == "--test" ]]; then
    sleep 2
    info "Testing Notification hook..."
    echo '{"hook_event_name":"Notification","message":"Claude is waiting for your input"}' | "$HOOK_FILE" || true
fi
