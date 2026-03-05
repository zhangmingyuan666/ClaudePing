#!/bin/bash
# ClaudePing test script
# Usage: ./test.sh

set -euo pipefail

HOOK_FILE="$HOME/.claude/hooks/notify-claude.sh"

GREEN='\033[0;32m'
NC='\033[0m'

info() { echo -e "${GREEN}[test]${NC} $*"; }

if [[ ! -f "$HOOK_FILE" ]]; then
    echo "Error: notify-claude.sh not found. Run install.sh first."
    exit 1
fi

info "Testing ClaudePing hooks..."
info "Switch to another app first, then press Enter to test notification"
read -p "Press Enter to continue..."

# Test Stop hook
info "Testing Stop hook..."
echo '{"hook_event_name":"Stop","last_assistant_message":"Stop hook test - notification working!"}' | "$HOOK_FILE"

sleep 2

# Test Notification hook (permission prompt simulation)
info "Testing Notification hook..."
echo '{"hook_event_name":"Notification","message":"Do you want to make this edit to file.md?"}' | "$HOOK_FILE"

info "Notifications sent! Check your system notifications."
info ""
info "To test with real Claude Code:"
info "1. Run: claude-internal"
info "2. Ask a question and switch to another app"
info "3. Wait for response - you'll get a notification"
