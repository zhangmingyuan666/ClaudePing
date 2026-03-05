#!/bin/bash
# notify-claude.sh
# Universal Claude Code hook: Sends system notifications when Claude needs attention
# Supports Stop hook (response complete) and Notification hook (idle_prompt)
# Installed to ~/.claude/hooks/notify-claude.sh by install.sh

set -euo pipefail

# ── Read hook JSON from stdin ────────────────────────────────────────────────
INPUT=$(cat)
HOOK_EVENT=$(echo "$INPUT" | jq -r '.hook_event_name // empty')
CWD=$(echo "$INPUT" | jq -r '.cwd // empty')

# ── Extract project name from cwd (last directory name) ────────────────────
if [[ -n "$CWD" ]]; then
    PROJECT_NAME=$(basename "$CWD")
else
    PROJECT_NAME="Claude"
fi

# ── Determine notification content based on hook type ───────────────────────
SUMMARY="Claude needs your attention"

if [[ "$HOOK_EVENT" == "Notification" ]]; then
    # Notification hook: use message field directly
    SUMMARY=$(echo "$INPUT" | jq -r '.message // "Claude needs your attention"')
elif [[ "$HOOK_EVENT" == "Stop" ]]; then
    # Stop hook: extract from last_assistant_message or transcript
    LAST_HELPER_MESSAGE=$(echo "$INPUT" | jq -r '.last_assistant_message // empty')
    TRANSCRIPT_PATH=$(echo "$INPUT" | jq -r '.transcript_path // empty')

    # Try last_assistant_message field first (most reliable, provided by Claude Code)
    if [[ -n "$LAST_HELPER_MESSAGE" ]]; then
        SUMMARY="$LAST_HELPER_MESSAGE"
    # Fallback: extract from transcript file
    elif [[ -n "$TRANSCRIPT_PATH" && -f "$TRANSCRIPT_PATH" ]] && command -v jq &>/dev/null; then
        LAST_TEXT=$(grep '"role":"assistant"' "$TRANSCRIPT_PATH" 2>/dev/null | tail -1 | \
            jq -r '.message.content // .content // [] |
                    map(select(.type == "text")) |
                    map(.text) |
                    join(" ")' 2>/dev/null || echo "")

        if [[ -n "$LAST_TEXT" ]]; then
            SUMMARY="$LAST_TEXT"
        fi
    fi
fi

# Use project name as title for both hook types
TITLE="$PROJECT_NAME"

# Trim to 80 chars for notification display
if [[ ${#SUMMARY} -gt 80 ]]; then
    SUMMARY="${SUMMARY:0:80}..."
fi

# ── Detect platform ───────────────────────────────────────────────────────────
PLATFORM=$(uname)

# ── Send notification based on platform ──────────────────────────────────────
if [[ "$PLATFORM" == "Darwin" ]]; then
    # macOS: try terminal-notifier, fallback to osascript
    NOTIFIER=""
    for candidate in \
        "$(which terminal-notifier 2>/dev/null)" \
        "/opt/homebrew/bin/terminal-notifier" \
        "/usr/local/bin/terminal-notifier"; do
        if [[ -x "$candidate" ]]; then
            NOTIFIER="$candidate"
            break
        fi
    done

    if [[ -n "$NOTIFIER" ]]; then
        # Use terminal-notifier with enhanced features
        "$NOTIFIER" \
            -title "$TITLE" \
            -message "$SUMMARY" \
            -sound default \
            -group "claude-notify" \
            -sender "com.anthropic.claude-code" \
            2>/dev/null || true
    else
        # Fallback to osascript (native macOS notifications)
        osascript -e "display notification \"$SUMMARY\" with title \"$TITLE\" sound name \"default\"" 2>/dev/null || true
    fi
elif [[ "$PLATFORM" == "Linux" ]]; then
    # Linux: use notify-send (libnotify)
    if command -v notify-send &>/dev/null; then
        notify-send "$TITLE" "$SUMMARY" --icon="dialog-information" --urgency="normal" 2>/dev/null || true
    fi
fi

exit 0
