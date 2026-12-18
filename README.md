# Kiro MCP Manager

A lightweight macOS menu bar app for managing your [Kiro CLI](https://kiro.dev/docs/cli/) MCP server configuration and CLI settings — including the settings introduced with the V3 agent harness.

No more editing JSON by hand or trying to remember which servers are enabled. Just click the **K** in your menu bar.

![macOS](https://img.shields.io/badge/macOS-14.0+-blue)
![Swift](https://img.shields.io/badge/Swift-5-orange)
![License](https://img.shields.io/badge/license-MIT-green)

## Why?

Kiro CLI uses MCP (Model Context Protocol) servers to extend its capabilities and stores settings in JSON files you'd normally edit by hand.

This app puts that config in your menu bar so you can:

- **Switch between MCP Servers and CLI Settings tabs** with a single click
- **See all your MCP servers** at a glance, with local/remote type and enabled state
- **Toggle servers on and off** without opening an editor
- **Edit an existing server** — command, args, env, URL, headers, OAuth, timeouts, and permissions
- **Disable specific tools** without disabling the whole server
- **Auto-approve trusted tools** per server, including `*` for full trust
- **Add new MCP servers** manually or from quick-add presets
- **Delete MCP servers** you no longer need, with a confirmation prompt
- **Search every documented Kiro CLI setting** and edit it with the right control: toggles, pickers, numbers, arrays, model defaults, or JSON
- **See what you've overridden** with modified indicators, per-category counts, and a Modified-only filter
- **Reset any setting to its CLI default** with one click
- **Open config files** in your default editor when you need to make deeper changes

<p align="center">
  <img src="screenshot.png" alt="Screenshot" width="320">
</p>

## Configuration reloads automatically

Current Kiro CLI versions hot-reload `mcp.json` and agent configuration: when you save a change, only the affected MCP servers reconnect and your conversation context is preserved. There is no need to restart a session after toggling a server.

CLI settings behave according to the setting. Many appearance changes apply immediately; others (for example `chat.agentEngine`, `chat.enableWorkflows`, and MCP App view settings) apply the next time Kiro starts. The app's hints call these out where relevant.

## Installation

### Homebrew (recommended)

```bash
brew tap ryancormack/kiro-mcp-manager
brew install --cask kiro-mcp-manager
```

### Manual download

Download the latest `.zip` from [Releases](https://github.com/ryancormack/kiro-mcp-manager/releases), extract it, and drag `KiroMcpManager.app` to your Applications folder.

### Build from source

1. Clone this repo
2. Open `KiroMcpManager/KiroMcpManager.xcodeproj` in Xcode
3. Build and run (`Cmd+R`)
4. Look for the **K** in your menu bar

### First launch

The app runs in a sandbox for security. On first launch it will ask you to select your Kiro settings folder:

1. Click the **K** in the menu bar
2. Click **Select Settings Folder…**
3. Navigate to `~/.kiro/settings/` and select the **folder**

This grants the app read/write access to that directory. The permission is remembered across launches.

> **Tip:** Press `Cmd+Shift+.` in the file picker to show hidden files like `.kiro`.

## Usage

Click the **K** in your menu bar to open the app. Use the **MCP Servers** and **CLI Settings** tabs to switch between views.

### MCP Servers tab

- Each server shows its **name**, **type** (Local or Remote), and an **on/off toggle**
- Flip a toggle to set `"disabled": true` or `"disabled": false` in the config
- Click the **chevron** next to a server to expand it
- See the effective command or URL and the configured timeouts
- Click **Edit Server…** to change its command, args, env, URL, headers, OAuth, auto-approve list, or timeouts
- Manage **Disabled Tools** and **Auto-Approve Tools** inline
- Click **Delete Server** in the expanded view to remove a server (you will be asked to confirm)
- Click **Add Server…** to add a new server manually or from a quick-add preset
- Click **Edit Config…** to open `mcp.json` in your default editor

The app preserves unknown fields on each server and unknown top-level keys such as `identityProvider`, so saving a change never strips configuration it does not model.

### CLI Settings tab

The settings catalog tracks the [Kiro CLI settings reference](https://kiro.dev/docs/reference/settings/) plus the settings documented for themes, kmux, voice, memory, and code review.

- **Search** by setting name, key, or description
- Turn on **Modified** to see only settings explicitly set in `cli.json`
- Browse categories in the sidebar; a badge shows how many settings are overridden in each
- Every row shows the setting's key and a description, with **Global**, **Classic**, **Legacy**, and **Internal** badges where they apply
- **Output details** controls for tool arguments/output, write diffs, and subagent visibility
- Boolean settings with a known default show their effective value; settings that inherit from the environment or theme use a **Default / On / Off** picker so an unset value is never shown as "off"
- Use the **reset** button on any modified setting to remove it from `cli.json` and return to the CLI default
- **Model Defaults** supports per-model effort levels and full JSON editing for thinking, `max_tokens`, and other model overrides
- Advanced records (`chat.verbosity.*`, `chat.statusLine.*`, `chat.keybindings.kmuxKeys`) have a validated JSON editor
- Click **Edit Settings…** to open `cli.json` in your default editor
- Click **Docs** to open the Kiro CLI settings documentation

The config refreshes every time you open the menu.

### Disabling specific tools

Sometimes you want to keep an MCP server enabled but block certain tools. For example, when Kiro CLI asks to use a tool you'd rather it didn't:

1. Click the **chevron** next to the server name to expand it
2. Under **Disabled Tools**, type the tool name in the text field (exactly as shown in the CLI prompt)
3. Click **Add**

The tool is now in the `disabledTools` array and won't be offered to the agent.

To re-enable a tool, expand the server and click **Enable** next to the tool name.

> **Tip:** Run `/mcp` in a Kiro CLI session to see all available tools for each server.

### Auto-approving tools

Under **Auto-Approve Tools**, add the exact tool names Kiro may run without a permission prompt. Use `*` to auto-approve every tool from that server. This writes the `autoApprove` array described in the [MCP configuration docs](https://kiro.dev/docs/mcp/configuration/).

## How it works

- Reads and writes `~/.kiro/settings/mcp.json` (the [global Kiro MCP config](https://kiro.dev/docs/mcp/configuration/))
- Reads and writes `~/.kiro/settings/cli.json` (the [Kiro CLI settings](https://kiro.dev/docs/reference/settings/))
- A server is **Local** if it has a `command` field, **Remote** if it has a `url` field
- Toggling a server sets the `disabled` field to `true` or `false` — all other config is preserved
- Deleting a server removes its entry from `mcpServers` — this cannot be undone from the app
- Unknown server fields and top-level keys are preserved on every save
- Uses macOS security-scoped bookmarks so the sandboxed app only has access to the folder you granted

## Requirements

- macOS 14.0+
- Xcode 26.0+ (for building from source)

## License

MIT
