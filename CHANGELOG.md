# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Full Kiro CLI V3-era settings catalog (157 settings) covering the settings reference plus themes, kmux, voice, memory, and code review
- Searchable settings UI with category sidebar, modified indicators, Modified-only filter, per-category override counts, and one-click reset to CLI defaults
- Default-aware controls: known boolean defaults show their effective value; environment/theme-dependent booleans use Default / On / Off
- Model Defaults editor with per-model effort levels (low, medium, high, xhigh, max), correct Claude `output_config` / GPT `reasoning` shapes, and full JSON editing
- Structured spinner-verb editor and validated JSON editors for verbosity, status line, and kmux key-map records
- Output-details controls for tool argument/output display, tool timing/reasoning, write diffs, and subagent visibility
- Global, Classic, Legacy, and Internal scope badges, with Global verified against CLI 3.12.0 workspace rules
- MCP server editing, including command/args/env, URL/headers/env, OAuth fields, connect/request timeouts, and auto-approve tool lists
- `autoApprove` management in the server list, including `*` for full trust

### Changed
- Settings are reorganized into 15 purpose-led categories (CLI & App, Chat & Context, Appearance & Output, Notifications, Models & Reasoning, Agents & Workflows, Knowledge & Code Intelligence, MCP & Tool Search, Key Bindings, Sessions & kmux, Memory, Voice, API & Auth, Privacy & Security, Advanced & Legacy) with searchable labels, keys, and hints; the panel is wider and no longer cramped
- `chat.showThinking` is now a picker (expanded / collapsed / off) and reads legacy boolean values correctly
- MCP timeout settings are labelled in milliseconds, matching the CLI docs
- `chat.modelDefaults` now writes the documented nested shape instead of the legacy flat `effort` shape
- README updated for MCP configuration hot-reload (the old no-hot-reload warning is obsolete)

### Fixed
- Saving `mcp.json` no longer drops top-level keys the app does not model (for example `identityProvider`)
- Boolean settings whose CLI default is on no longer appear off when unset
- Fractional numeric settings such as `compaction.autoCompactionThreshold` are supported
- New manually added MCP servers no longer get a spurious `type` field

## [1.0.0] - YYYY-MM-DD

### Added
- Menu bar app with MCP server management
- Toggle MCP servers on/off
- View server type (Local/Remote)
- Disable specific tools per server
- Add new MCP servers (manual configuration or quick-add presets)
- Delete MCP servers with confirmation dialog
- Settings management with grouped categories
- Security-scoped bookmarks for sandboxed file access
