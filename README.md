ClaudePing - Universal macOS/Linux notifications for Claude Code

> Get notified when Claude completes responses, asks for permission, or waits for your input — even when you're working in another app.

<div align="center">

**One-line installation**

```bash
curl -fsSL https://raw.githubusercontent.com/zhangmingyuan666/ClaudePing/main/install.sh | bash
```

</div>

## 💡 Why This Exists?

While working with Claude Code, we often find ourselves waiting for responses while multitasking—checking documentation in browsers, responding to messages, or working in other apps. Unlike native IDE notifications, Claude Code didn't have a way to alert us when it finished thinking.

This project was inspired by [microsoft/vscode#267459](https://github.com/microsoft/vscode/issues/267459), which highlighted a common developer pain point: **the need for OS-level notifications when long-running tasks complete**, especially when the IDE isn't the active application.

ClaudePing solves this for Claude Code by leveraging its hooks mechanism to deliver real notifications—no matter where you're working.

## 🎯 Features

- ✨ **Universal notifications** - Works in Terminal, VSCode, Cursor, and any Claude Code environment
- 🚀 **Zero configuration** - One command installs everything
- 🔔 **Smart summaries** - Notifications include Claude's response preview (first 80 characters)
- ⏰ **Timely alerts** - Get notified when Claude completes responses, asks for permission (file edits, web search, etc.), AND when waiting for your input
- 🛡️ **Safe installation** - Automatic backups of existing settings
- 🎨 **Rich notifications** - Sound alerts and proper app attribution

## 📋 Prerequisites

- **macOS** (10.9+)
- [Claude Code CLI](https://code.claude.com) installed
- `jq` (JSON processor) - for handling Claude's transcript data

### Installing dependencies

```bash
# Install jq (required)
brew install jq

# Install Homebrew if needed:
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```
**Linux (Ubuntu/Debian):**
```bash
sudo apt-get install jq libnotify-bin
```

**Linux (Fedora):**
```bash
sudo dnf install jq libnotify
```

> 💡 **Note:** Support for Linux and Windows is planned. If you're interested in contributing platform-specific support, we'd love your help!

## 🚀 Quick Start

### 1. Install

```bash
curl -fsSL https://raw.githubusercontent.com/zhangmingyuan666/ClaudePing/main/install.sh | bash
```

This automatically:
- ✅ Checks and installs notification tools
- ✅ Downloads the hook script
- ✅ Registers Claude Code Stop hook and Notification hook (all events)
- ✅ Backs up your existing settings

### 2. First-Time Setup (Important!)

After installation, it's recommended to **manually run the test command once** to trigger the system notification permission prompt:

```bash
echo '{"hook_event_name":"Stop","last_assistant_message":"Your test message here"}' | ~/.claude/hooks/notify-claude.sh
```

Then **grant notification permissions** for ClaudePing:

- **macOS**: A permission dialog may appear — click **Allow**. If not, go to **System Settings → Notifications**, find `terminal-notifier` (or `Terminal` / `Script Editor`), and enable **Allow Notifications**.
- **Linux**: Notifications typically work out of the box. If not, ensure `libnotify` is installed and your desktop environment supports notifications.

> **Why?** macOS requires explicit user consent before an app can send notifications. Running the command above ensures the system prompts you for permission, so you won't miss any notifications during real usage.

### 3. Restart Claude Sessions

Restart any running Claude Code sessions for the hook to take effect.

### 4. Test It

```bash
# Test the notification system
echo '{"hook_event_name":"Stop","last_assistant_message":"Installation successful! Your notifications are working."}' | ~/.claude/hooks/notify-claude.sh
```

### 5. Use It

Now when you use Claude Code:
1. Ask Claude a question
2. Switch to another app
3. Wait for the notification when Claude responds or waits for input

## 🔧 How It Works

ClaudePing uses two Claude Code hooks to keep you informed:

```
Claude completes a response       Claude needs your attention
          ↓                                    ↓
    Stop event triggers             Notification event (all types)
          ↓                                    ↓
   notify-claude.sh executes        notify-claude.sh executes
          ↓                                    ↓
  Extract response summary           Use notification message
          ↓                                    ↓
   Send system notification           Send system notification
```

### Notification Timing

You'll receive notifications at these key moments:

1. **Stop Hook** - When Claude completes a full response
   - Title: Project name (e.g., "claude-ping")
   - Includes a preview of Claude's response (first 80 characters)

2. **Notification Hook (all events)** - When Claude needs your attention, including:
   - **Permission prompts** - e.g., "Do you want to make this edit to file.md?"
   - **Tool confirmations** - e.g., WebSearch, file read/write approvals
   - **Idle prompt** - When Claude is waiting for your next input

### Technical Details

This tool uses Claude Code's **Stop** and **Notification** hooks mechanism. The Notification hook is registered **without a matcher**, so it captures all notification events. The script:

1. Reads the hook event JSON from stdin
2. Determines the hook type (Stop or Notification)
3. Extracts the appropriate message:
   - **Stop hook**: Extracts response from `last_assistant_message` or transcript file
   - **Notification hook**: Uses the `message` field directly
4. Sends a system notification using:
   - **macOS**: `terminal-notifier` → `osascript` (native), `sound default`
   - **Linux**: `notify-send`, `icon="dialog-information"`

## 📁 Project Structure

```
claude-ping/
├── install.sh              # One-command installer (works via curl)
├── README.md               # This file
└── bin/
    └── notify-claude.sh    # Core notification hook script
```

### Installation Artifacts

After installation, these files are created/modified:

```
~/.claude/
├── hooks/
│   └── notify-claude.sh    # Hook script (executable)
└── settings.local.json     # Claude Code configuration (Stop + Notification hooks registered)
```

## 🧪 Testing

### Manual Test

```bash
# Test Stop hook
echo '{"hook_event_name":"Stop","last_assistant_message":"Your test message here"}' | ~/.claude/hooks/notify-claude.sh

# Test Notification hook (e.g., permission prompt)
echo '{"hook_event_name":"Notification","message":"Do you want to make this edit to file.md?"}' | ~/.claude/hooks/notify-claude.sh
```

### Test with Real Transcript

```bash
# Start Claude Code
claude-internal

# Ask a question and switch to another app
# You should receive a notification when Claude responds
```

### Test Installation

Run the installer with `--test` flag:
```bash
bash install.sh --test
```

## 🐛 Troubleshooting

### Not getting notifications?

1. **Check the hook script:**
   ```bash
   cat ~/.claude/hooks/notify-claude.sh
   ```

2. **Test the script directly:**
   ```bash
   echo '{"hook_event_name":"Stop","last_assistant_message":"test"}' | ~/.claude/hooks/notify-claude.sh
   ```

3. **Check Claude settings:**
   ```bash
   cat ~/.claude/settings.local.json
   ```

4. **Restart Claude sessions** - The hook only applies to new sessions

### macOS notification permissions

On macOS, you may need to allow notifications for `terminal-notifier` or `terminal`:

1. Open **System Settings** → **Notifications**
2. Find `terminal-notifier` or `Terminal`
3. Enable notifications

### Restore backup settings

If something goes wrong, use the automatic backup:
```bash
# List backup files
ls -la ~/.claude/settings.local.json.backup.*

# Restore a specific backup
cp ~/.claude/settings.local.json.backup.<timestamp> ~/.claude/settings.local.json
```

## 🗑️ Uninstall

To remove the notification system:

1. Remove the hooks from settings:
   ```bash
   edit ~/.claude/settings.local.json
   # Remove the Stop and Notification hook entries
   ```

2. Delete the hook script:
   ```bash
   rm ~/.claude/hooks/notify-claude.sh
   ```

3. (Optional) Uninstall notification tools:
   ```bash
   # macOS
   brew uninstall terminal-notifier

   # Linux
   sudo apt-get remove libnotify-bin
   ```

## 🌐 Platform Support

| Platform | Status |
|----------|--------|
| macOS + Claude Code | ✅ Currently supported |
| Linux + Claude Code | ⏳ Coming soon |
| Windows + Claude Code | ⏳ Coming soon |
| Other AI coding environments | ⏳ Future work |

**Note:** This project currently provides full support for macOS with Claude Code. Support for Linux, Windows, and other AI coding environments (like Cursor, Windsurf, Codeium) is planned—contributions welcome! If you'd like to add support for your platform or environment, see [Contributing](#-contributing).

## 📝 Configuration

### Customize notification sound

Edit the hook script to change the sound:

**macOS (terminal-notifier):**
```bash
-sound Ping      # Use named sound
-sound none      # Disable sound
```

**macOS (osascript):**
```bash
sound name "Ping"    # Use named sound
sound name "none"    # Disable sound
```

### Adjust summary length

In `notify-claude.sh`, modify the character limit:

```bash
if [[ ${#SUMMARY} -gt 80 ]]; then    # Change 80 to your preferred length
    SUMMARY="${SUMMARY:0:80}..."
fi
```

## 🤝 Contributing

Contributions are welcome! Please feel free to submit issues or pull requests.

## 📄 License

MIT License - see LICENSE file for details

## 🙏 acknowledgments

- Built with [Claude Code](https://code.claude.com) hook system
- Uses [terminal-notifier](https://github.com/julienXX/terminal-notifier) on macOS
- Uses [libnotify](https://developer.gnome.org/libnotify/) on Linux

## 📞 Support

- Report issues: [GitHub Issues](https://github.com/zhangmingyuan666/ClaudePing/issues)
- Documentation: [Claude Code Hooks](https://code.claude.com/docs/hooks)

---

**Made with ❤️ for the Claude Code community**
