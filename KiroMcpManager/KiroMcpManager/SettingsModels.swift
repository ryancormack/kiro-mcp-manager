import Foundation

// MARK: - Setting model

enum SettingType {
    /// A boolean with a known default. The control shows the effective value
    /// (the default when the key is absent) and writes an explicit override.
    case bool
    /// A boolean whose effective value is unknown, environment-dependent, or
    /// inherited from the active theme. The control offers Default / On / Off
    /// so an unset key is never misrepresented as "off".
    case optionalBool
    case string
    case number
    case stringArray
    case picker
    case modelDefaults
    case spinnerVerbs
    /// A raw JSON object, edited as text. Used for the handful of settings
    /// whose shape is a free-form record (verbosity, status line, kmux keys).
    case json
}

struct ArrayPreset: Identifiable {
    let id = UUID()
    let label: String
    let value: String
}

struct PickerOption {
    let value: String
    let label: String
}

struct SettingDefinition: Identifiable {
    var id: String { key }

    let key: String
    let label: String
    let type: SettingType
    let category: String
    let hint: String
    let presets: [ArrayPreset]
    let options: [PickerOption]
    /// Effective value when the key is absent. Used by `.bool` controls.
    let defaultBool: Bool?
    /// Placeholder/effective value when the key is absent.
    let defaultNumber: Double?
    /// Default selection shown by pickers when the key is absent.
    let defaultString: String?
    let allowsDecimals: Bool

    init(
        key: String,
        label: String,
        type: SettingType,
        category: String,
        hint: String,
        presets: [ArrayPreset] = [],
        options: [PickerOption] = [],
        defaultBool: Bool? = nil,
        defaultNumber: Double? = nil,
        defaultString: String? = nil,
        allowsDecimals: Bool = false
    ) {
        self.key = key
        self.label = label
        self.type = type
        self.category = category
        self.hint = hint
        self.presets = presets
        self.options = options
        self.defaultBool = defaultBool
        self.defaultNumber = defaultNumber
        self.defaultString = defaultString
        self.allowsDecimals = allowsDecimals
    }

    /// True when the CLI refuses to read this key from a workspace cli.json.
    var globalOnly: Bool { globalOnlySettingKeys.contains(key) }

    /// Extra lifecycle/scope badges shown next to the label.
    var badges: [String] {
        var result: [String] = []
        if classicOnlySettingKeys.contains(key) { result.append("Classic") }
        if legacySettingKeys.contains(key) { result.append("Legacy") }
        if internalSettingKeys.contains(key) { result.append("Internal") }
        return result
    }
}

// MARK: - Categories

struct SettingCategoryInfo {
    let name: String
    let icon: String
    let subtitle: String
}

let settingCategories = [
    "CLI & App",
    "Chat & Context",
    "Appearance & Output",
    "Notifications",
    "Models & Reasoning",
    "Agents & Workflows",
    "Knowledge & Code Intelligence",
    "MCP & Tool Search",
    "Key Bindings",
    "Sessions & kmux",
    "Memory",
    "Voice",
    "API & Auth",
    "Privacy & Security",
    "Advanced & Legacy",
]

let settingCategoryInfo: [String: SettingCategoryInfo] = [
    "CLI & App": SettingCategoryInfo(name: "CLI & App", icon: "gearshape", subtitle: "Agent harness, chat interface, updates, and hook status"),
    "Chat & Context": SettingCategoryInfo(name: "Chat & Context", icon: "bubble.left.and.bubble.right", subtitle: "Conversation behavior, compaction, history, and follow-ups"),
    "Appearance & Output": SettingCategoryInfo(name: "Appearance & Output", icon: "paintbrush", subtitle: "Theme, terminal rendering, tool output, and summaries"),
    "Notifications": SettingCategoryInfo(name: "Notifications", icon: "bell", subtitle: "Desktop alerts, delivery, sound, and transcript style"),
    "Models & Reasoning": SettingCategoryInfo(name: "Models & Reasoning", icon: "cpu", subtitle: "Model choice, reasoning display, per-model defaults, and picker"),
    "Agents & Workflows": SettingCategoryInfo(name: "Agents & Workflows", icon: "person.2", subtitle: "Agent defaults, subagents, workflows, reviewer, and background jobs"),
    "Knowledge & Code Intelligence": SettingCategoryInfo(name: "Knowledge & Code Intelligence", icon: "books.vertical", subtitle: "Knowledge bases and LSP code intelligence"),
    "MCP & Tool Search": SettingCategoryInfo(name: "MCP & Tool Search", icon: "server.rack", subtitle: "MCP timeouts, MCP App views, and on-demand tool discovery"),
    "Key Bindings": SettingCategoryInfo(name: "Key Bindings", icon: "keyboard", subtitle: "Classic keys, terminal UI chords, and kmux overrides"),
    "Sessions & kmux": SettingCategoryInfo(name: "Sessions & kmux", icon: "clock.arrow.circlepath", subtitle: "Session dashboard, retention, recap, and kmux access"),
    "Memory": SettingCategoryInfo(name: "Memory", icon: "brain", subtitle: "Memory access, automatic updates, and the memory list"),
    "Voice": SettingCategoryInfo(name: "Voice", icon: "mic", subtitle: "Local Whisper transcription and remote voice input"),
    "API & Auth": SettingCategoryInfo(name: "API & Auth", icon: "network", subtitle: "Streaming timeouts and the browser sign-in portal"),
    "Privacy & Security": SettingCategoryInfo(name: "Privacy & Security", icon: "hand.raised", subtitle: "Telemetry, content sharing, and elevated-privilege safeguards"),
    "Advanced & Legacy": SettingCategoryInfo(name: "Advanced & Legacy", icon: "slider.horizontal.3", subtitle: "Classic controls, raw records, and internal bookkeeping"),
]

// MARK: - Catalog

private func setting(
    _ key: String,
    _ label: String,
    _ type: SettingType,
    _ category: String,
    _ hint: String,
    presets: [ArrayPreset] = [],
    options: [PickerOption] = [],
    defaultBool: Bool? = nil,
    defaultNumber: Double? = nil,
    defaultString: String? = nil,
    allowsDecimals: Bool = false
) -> SettingDefinition {
    SettingDefinition(
        key: key,
        label: label,
        type: type,
        category: category,
        hint: hint,
        presets: presets,
        options: options,
        defaultBool: defaultBool,
        defaultNumber: defaultNumber,
        defaultString: defaultString,
        allowsDecimals: allowsDecimals
    )
}

private func options(_ pairs: [(String, String)]) -> [PickerOption] {
    pairs.map { PickerOption(value: $0.0, label: $0.1) }
}

private let modelPresets = [
    ArrayPreset(label: "Claude Sonnet 4.6", value: "claude-sonnet-4.6"),
    ArrayPreset(label: "Claude Opus 4.8", value: "claude-opus-4.8"),
    ArrayPreset(label: "GPT-5.6 Sol", value: "gpt-5.6-sol"),
]

let knownSettings: [SettingDefinition] = [
    // MARK: General
    setting("chat.agentEngine", "Agent Harness (CLI)", .picker, "CLI & App",
            "Agent harness for kiro-cli and kiro-cli chat: v3, v2, or v1. Unset starts V3 where it can run. Does not apply to kiro-cli acp.",
            options: options([("v3", "V3"), ("v2", "V2"), ("v1", "V1 (retired Classic)")])),
    setting("acp.agentEngine", "Agent Harness (ACP)", .picker, "CLI & App",
            "Agent harness for kiro-cli acp: v3, v2, or v1 (v1 runs V2). The --agent-engine flag overrides it.",
            options: options([("v3", "V3"), ("v2", "V2"), ("v1", "V1 (runs V2)")])),
    setting("chat.ui", "Chat Interface", .picker, "CLI & App",
            "Interface: tui (default) or classic. In CLI 3.0+ classic no longer runs interactively; a launch that selects it is offered V3.",
            options: options([("tui", "TUI"), ("classic", "Classic (retired)")]), defaultString: "tui"),
    setting("chat.uiMode", "Legacy Message Rendering", .picker, "Advanced & Legacy",
            "Legacy message-rendering mode. Modern sessions use tui; lite is the lightweight UI; structured only shaped Classic output and has no effect in CLI 3.0+.",
            options: options([("tui", "TUI"), ("lite", "Lite"), ("structured", "Structured (legacy)")]), defaultString: "tui"),
    setting("chat.defaultAgent", "Default Agent", .string, "Agents & Workflows",
            "Default agent configuration for new sessions (for example default or a custom agent name)."),
    setting("app.disableAutoupdates", "Disable Auto-Updates", .bool, "CLI & App",
            "Disable background auto-updates.", defaultBool: false),
    setting("app.warnOnElevatedPrivileges", "Warn on Elevated Privileges", .bool, "Privacy & Security",
            "Warn when Kiro CLI starts as root (macOS/Linux) or Administrator (Windows).",
            defaultBool: true),
    setting("cleanup.periodDays", "Delete Old Conversations After (days)", .number, "Sessions & kmux",
            "Days after which old conversations and data are deleted. Leave unset to use the CLI default."),
    setting("hooks.showStatus", "Show Hook Status", .bool, "CLI & App",
            "Show hook execution status messages.", defaultBool: true),
    setting("chat.disableTrustAllConfirmation", "Skip Trust-All Confirmation", .bool, "Privacy & Security",
            "Skip the trust-all-tools confirmation gate on startup.", defaultBool: false),
    setting("chat.disableInheritingDefaultResources", "Disable Agent Resource Inheritance", .bool, "Agents & Workflows",
            "Stop custom agents from inheriting global/workspace steering, skills, and project marker files such as AGENTS.md.",
            defaultBool: false),

    // MARK: Chat
    setting("chat.greeting.enabled", "Show Greeting", .bool, "Chat & Context",
            "Show the greeting message on chat start.", defaultBool: true),
    setting("chat.diffTool", "Diff Tool", .string, "Advanced & Legacy",
            "External diff tool for viewing code changes (Classic only). V3 uses the built-in diff viewer."),
    setting("chat.editMode", "Vi Edit Mode", .optionalBool, "Advanced & Legacy",
            "Enable Vi edit mode (Classic only)."),
    setting("chat.disableMarkdownRendering", "Disable Markdown Rendering", .optionalBool, "Advanced & Legacy",
            "Disable markdown formatting (Classic only)."),
    setting("chat.disableGranularTrust", "Disable Tiered Tool Trust", .optionalBool, "Chat & Context",
            "Disable tiered trust options for tool approvals (terminal UI only)."),
    setting("chat.autoExpandToolOutput", "Auto-Expand Tool Output", .optionalBool, "Appearance & Output",
            "Auto-expand tool output instead of collapsed previews. File-write cards otherwise show up to 40 diff rows."),
    setting("chat.enablePromptHints", "Show Tips on Empty Prompt", .bool, "Appearance & Output",
            "Show rotating prompt hints with tips and shortcuts on empty input.", defaultBool: true),
    setting("chat.enableHistoryHints", "History Hints", .optionalBool, "Advanced & Legacy",
            "Show conversation history hints (Classic only)."),
    setting("chat.disableAutoCompaction", "Disable Automatic Conversation Compaction", .bool, "Chat & Context",
            "Disable automatic conversation summarization.", defaultBool: false),
    setting("compaction.autoCompactionThreshold", "Compaction Threshold (%)", .number, "Chat & Context",
            "Context usage percentage at which automatic compaction starts in a V3 session (default 80). Accepts 0–100 with up to two decimals.",
            defaultNumber: 80, allowsDecimals: true),
    setting("compaction.excludeMessages", "Minimum Message Pairs Kept During Compaction", .number, "Chat & Context",
            "Minimum message pairs to retain during compaction."),
    setting("compaction.excludeContextWindowPercent", "Minimum Context Window Kept (%)", .number, "Chat & Context",
            "Minimum percentage of the context window to retain during compaction."),
    setting("chat.disableWrap", "Disable Hard Wrap", .bool, "Appearance & Output",
            "Emit chat output without hard line breaks for clean copy-paste. Terminal soft-wrap still applies. Separate from code wrap.",
            defaultBool: false),
    setting("chat.historyMode", "Prompt History Scope", .picker, "Chat & Context",
            "Prompt history scope: session (per-session, default) or global (shared across sessions). Applies on the next session.",
            options: options([("session", "Per session"), ("global", "Global")]), defaultString: "session"),
    setting("chat.enableContextUsageIndicator", "Context Usage Indicator", .optionalBool, "Advanced & Legacy",
            "Show context usage percentage in the prompt (Classic only)."),
    setting("chat.defaultInterruptBehavior", "Default Follow-up Mode (Steer/Queue)", .picker, "Chat & Context",
            "Default follow-up delivery mode for new chat sessions: steer the running turn or queue the message.",
            options: options([("steer", "Steer"), ("queue", "Queue")])),
    setting("chat.enableTodoList", "Todo List", .optionalBool, "Advanced & Legacy",
            "Enable the todo list feature in Classic. V3 does not provide todo_list, so this has no effect there."),
    setting("chat.enableCheckpoint", "Checkpoints", .optionalBool, "Advanced & Legacy",
            "Enable checkpoints in Classic. V3 uses /rewind for conversation branches instead."),
    setting("chat.enableDelegate", "Delegate Tool", .optionalBool, "Advanced & Legacy",
            "Enable the delegate tool (Classic only)."),
    setting("chat.enableTangentMode", "Tangent Mode", .optionalBool, "Advanced & Legacy",
            "Enable tangent mode in Classic. V3 provides /tangent natively."),
    setting("introspect.tangentMode", "Introspect Tangent Mode", .optionalBool, "Advanced & Legacy",
            "Auto-enter tangent mode for introspect questions (Classic only)."),
    setting("introspect.progressiveMode", "Introspect: Progressive Documentation Loading", .bool, "Advanced & Legacy",
            "Use progressive documentation loading instead of semantic search. Skips the model download and returns the documentation index.",
            defaultBool: false),

    // MARK: Appearance
    setting("chat.theme", "Theme", .string, "Appearance & Output",
            "Theme ID: default, classic, or a user theme from ~/.kiro/themes. Use /theme to browse themes and Base16 palettes.",
            presets: [
                ArrayPreset(label: "Default", value: "default"),
                ArrayPreset(label: "Classic", value: "classic"),
            ]),
    setting("chat.outputStyle", "Response Style", .string, "Appearance & Output",
            "V3 response style. Built-in choices include Proactive, Explanatory, and Learning; the active agent can supply others.",
            presets: [
                ArrayPreset(label: "Proactive", value: "proactive"),
                ArrayPreset(label: "Explanatory", value: "explanatory"),
                ArrayPreset(label: "Learning", value: "learning"),
                ArrayPreset(label: "Concise", value: "concise"),
            ]),
    setting("chat.allowAnimations", "Allow Animations", .bool, "Appearance & Output",
            "Animated spinners and shimmers. When off, indicators show static frames.", defaultBool: true),
    setting("chat.allowAsciiArt", "Allow ASCII Art", .bool, "Appearance & Output",
            "Unicode/braille symbols and box-drawing. When off, falls back to plain ASCII.", defaultBool: true),
    setting("chat.allowIcons", "Allow Icons", .bool, "Appearance & Output",
            "Status indicator icons. When off, uses text-only labels.", defaultBool: true),
    setting("chat.activityTray", "Activity Tray", .optionalBool, "Appearance & Output",
            "Show the activity tray. Unset follows the active theme."),
    setting("chat.codeWrap", "Code Wrap", .optionalBool, "Appearance & Output",
            "Wrap code like prose instead of scrolling code blocks. Unset follows the active theme."),
    setting("chat.syntaxHighlight", "Syntax Highlighting", .optionalBool, "Appearance & Output",
            "Highlight code blocks. Unset follows the active theme."),
    setting("chat.terminalTitle", "Terminal Title", .bool, "Appearance & Output",
            "Set the terminal window/tab title to session information (CLI 3.12+). A /title name takes precedence.",
            defaultBool: true),
    setting("chat.preserveScrollback", "Preserve Scrollback", .bool, "Appearance & Output",
            "Preserve terminal history when the interface redraws. Turn off to restore clear-and-repaint behavior.",
            defaultBool: true),
    setting("chat.startFullscreen", "Start Fullscreen", .bool, "Appearance & Output",
            "Start interactive TUI and Lite sessions in fullscreen. Non-interactive runs still start inline.",
            defaultBool: false),
    setting("chat.fullscreenWheelRows", "Fullscreen Wheel Rows", .number, "Appearance & Output",
            "Rows the fullscreen transcript moves per mouse wheel event. Valid values: 1, 2, or 3 (default 2).",
            defaultNumber: 2),
    setting("chat.fullscreenCopyOnSelect", "Fullscreen Copy on Select", .bool, "Appearance & Output",
            "Copy dragged text in the fullscreen TUI. Off leaves copying to the terminal.",
            defaultBool: true),
    setting("chat.mouseCapture", "Mouse Capture", .picker, "Appearance & Output",
            "Whether Kiro captures the mouse on every screen: on or off. Off leaves clicks, selection, and wheel to your terminal or tmux. Applies to new sessions.",
            options: options([("on", "On"), ("off", "Off")]), defaultString: "on"),
    setting("chat.screenReader", "Screen Reader", .picker, "Appearance & Output",
            "Full terminal UI screen reader support: auto (VoiceOver on a local Mac), on, or off. IME input may move while active.",
            options: options([("auto", "Auto"), ("on", "On"), ("off", "Off")]), defaultString: "auto"),
    setting("chat.highPerformanceMode", "High Performance Mode", .bool, "Appearance & Output",
            "Stream content updates at up to 120 Hz instead of the default 16 ms cadence. Uses more CPU while streaming.",
            defaultBool: false),
    setting("chat.enableCustomSpinnerVerbs", "Custom Spinner Verbs", .bool, "Appearance & Output",
            "Use the verb pool from chat.spinnerVerbs for the busy indicator.", defaultBool: false),
    setting("chat.spinnerVerbs", "Spinner Verb Pool", .spinnerVerbs, "Appearance & Output",
            "Custom busy-indicator verbs. Use append to add to the built-in pool or replace to use only your verbs."),

    // MARK: Notifications
    setting("chat.enableNotifications", "Desktop Notifications", .optionalBool, "Notifications",
            "Enable desktop notification alerts."),
    setting("chat.notificationMethod", "Notification Method", .picker, "Notifications",
            "Notification delivery method: auto, bel, or osc9.",
            options: options([("auto", "Auto"), ("bel", "BEL"), ("osc9", "OSC 9")]), defaultString: "auto"),
    setting("chat.notificationSound", "Notification Sound", .bool, "Notifications",
            "Play Kiro's tone with each notification. The terminal's own alert still sounds.",
            defaultBool: true),
    setting("chat.notificationStyle", "Notification Style", .picker, "Notifications",
            "Transcript notification style: alert or plain. This does not choose desktop delivery. Unset follows the active theme.",
            options: options([("alert", "Alert"), ("plain", "Plain")])),
    setting("chat.surveyPrompt", "Survey Prompt", .optionalBool, "Appearance & Output",
            "Show the feedback survey prompt. Unset follows the active theme."),
    setting("chat.mcpInitLine", "MCP Initialization Line", .optionalBool, "Appearance & Output",
            "Show the MCP initialization line on the welcome screen. Unset follows the active theme."),
    setting("chat.startupAnnouncement", "Startup Announcement", .optionalBool, "Appearance & Output",
            "Show the startup announcement. Unset follows the active theme."),

    // MARK: Models
    setting("chat.defaultModel", "Default Model", .string, "Models & Reasoning",
            "Default AI model for conversations (for example claude-sonnet-4.6). Use /model set-current-as-default in a session."),
    setting("chat.enableThinking", "Extended Thinking Tool", .optionalBool, "Models & Reasoning",
            "Enable the thinking tool for complex reasoning. Distinct from chat.showThinking, which displays the model's own reasoning blocks."),
    setting("chat.showThinking", "Reasoning Block Display", .picker, "Models & Reasoning",
            "How reasoning blocks appear: expanded (default), collapsed, or off. Legacy true/false values are read as collapsed/off.",
            options: options([("expanded", "Expanded"), ("collapsed", "Collapsed"), ("off", "Off")]), defaultString: "expanded"),
    setting("chat.showThinkingTips", "Show Tips While Thinking", .bool, "Models & Reasoning",
            "Show a feature tip below the thinking indicator while waiting.", defaultBool: true),
    setting("chat.modelDefaults", "Per-model Defaults", .modelDefaults, "Models & Reasoning",
            "Per-model defaults (effort, thinking, max_tokens) applied to new sessions. Claude models use output_config; GPT models use reasoning."),
    setting("chat.modelPicker.sortBy", "Model Picker Sort", .picker, "Models & Reasoning",
            "Sort order in the /model picker.",
            options: options([("last-used", "Last used"), ("cost", "Cost"), ("company", "Company")])),
    setting("chat.modelPicker.hiddenModels", "Hidden Models", .stringArray, "Models & Reasoning",
            "Model IDs the /model picker leaves out.", presets: modelPresets),

    // MARK: Agents & Workflows
    setting("chat.enableAutoAgentUpgrade", "Auto-upgrade V2 Agents to V3", .bool, "Agents & Workflows",
            "Upgrade V2-format agents to V3 when a V3 session starts. Turn off to keep legacy agent files unchanged.",
            defaultBool: true),
    setting("chat.enableSubagent", "Subagents", .optionalBool, "Agents & Workflows",
            "Enable the subagent feature."),
    setting("chat.enableWorkflows", "Workflows", .bool, "Agents & Workflows",
            "Enable declarative Workflows in V3 sessions. Restart Kiro CLI after changing.", defaultBool: false),
    setting("chat.workflowLaunch", "When to Start Workflows", .picker, "Agents & Workflows",
            "When V3 starts Workflows: only when asked, only for large tasks, or as much as possible.",
            options: options([
                ("when-asked", "Only when asked"),
                ("large-tasks", "Only for large tasks"),
                ("delegate-all", "As much as possible"),
            ]), defaultString: "when-asked"),
    setting("chat.enableAutoBackground", "Auto-background Long Commands", .bool, "Agents & Workflows",
            "Move a shell command still running after 60 seconds to the background in V3. Applies to new sessions.",
            defaultBool: true),
    setting("chat.enableSessionRecap", "Session Recap", .bool, "Sessions & kmux",
            "Generate an automatic recap after you have been away for three minutes. Each recap is one billed model call.",
            defaultBool: false),
    setting("chat.enableCodeReview", "Kiro Reviewer", .bool, "Agents & Workflows",
            "Enable Kiro reviewer and /review on the V3 engine where the rollout reaches. Takes effect the next time Kiro starts.",
            defaultBool: false),
    setting("chat.codeReviewLaunch", "When Kiro Reviewer Runs", .picker, "Agents & Workflows",
            "When Kiro reviewer runs: only when asked, before it pushes or opens a pull request, or fix until clean.",
            options: options([
                ("when-asked", "Only when asked"),
                ("before-pr", "Before pushing or opening a PR"),
                ("autofix", "Fix until clean"),
            ]), defaultString: "when-asked"),
    setting("chat.workflow.continueInterrupted", "Continue Interrupted Workflows", .optionalBool, "Agents & Workflows",
            "Continue interrupted workflows after reconnecting."),
    setting("chat.workflowMonitor.mouseEnabled", "Enable Mouse in Workflow Monitor", .optionalBool, "Agents & Workflows",
            "Enable mouse controls in the workflow monitor."),
    setting("chat.specReview.mouseEnabled", "Enable Mouse in Spec Review", .optionalBool, "Agents & Workflows",
            "Enable mouse controls in spec review."),

    // MARK: Knowledge
    setting("chat.enableKnowledge", "Knowledge Base", .optionalBool, "Knowledge & Code Intelligence",
            "Enable knowledge base functionality. V3 enables knowledge by default; V1/V2 require this to be on."),
    setting("chat.enableCodeIntelligence", "Code Intelligence", .optionalBool, "Knowledge & Code Intelligence",
            "Enable V3 code intelligence (LSP-backed navigation and semantic indexes)."),
    setting("knowledge.defaultIncludePatterns", "Include Patterns", .stringArray, "Knowledge & Code Intelligence",
            "Default file patterns to include when indexing.", presets: [
                ArrayPreset(label: "Rust", value: "*.rs"),
                ArrayPreset(label: "Python", value: "**/*.py"),
                ArrayPreset(label: "JavaScript", value: "**/*.js"),
                ArrayPreset(label: "TypeScript", value: "**/*.ts"),
                ArrayPreset(label: "Markdown", value: "**/*.md"),
                ArrayPreset(label: "Text", value: "**/*.txt"),
            ]),
    setting("knowledge.defaultExcludePatterns", "Exclude Patterns", .stringArray, "Knowledge & Code Intelligence",
            "Default file patterns to exclude when indexing.", presets: [
                ArrayPreset(label: "target/", value: "target/**"),
                ArrayPreset(label: "node_modules/", value: "node_modules/**"),
                ArrayPreset(label: "__pycache__/", value: "__pycache__/**"),
                ArrayPreset(label: ".git/", value: ".git/**"),
            ]),
    setting("knowledge.maxFiles", "Maximum Indexed Files", .number, "Knowledge & Code Intelligence",
            "Maximum files for indexing."),
    setting("knowledge.chunkSize", "Chunk Size", .number, "Knowledge & Code Intelligence",
            "Text chunk size for processing."),
    setting("knowledge.chunkOverlap", "Chunk Overlap", .number, "Knowledge & Code Intelligence",
            "Overlap between text chunks."),
    setting("knowledge.indexType", "Index Type", .picker, "Knowledge & Code Intelligence",
            "Type of knowledge index: Fast (BM25 keyword search) or Best (semantic search).",
            options: options([("Fast", "Fast (BM25)"), ("Best", "Best (Semantic)")])),

    // MARK: MCP
    setting("mcp.initTimeout", "Init Timeout (ms)", .number, "MCP & Tool Search",
            "MCP server initialization timeout in milliseconds (default 5000).", defaultNumber: 5000),
    setting("mcp.noInteractiveTimeout", "Non-Interactive Timeout (ms)", .number, "MCP & Tool Search",
            "MCP initialization timeout in milliseconds for non-interactive runs (default 30000).",
            defaultNumber: 30000),
    setting("mcp.loadedBefore", "Track Previously Loaded MCP Servers", .optionalBool, "Advanced & Legacy",
            "Track previously loaded MCP servers."),
    setting("chat.enableMcpAppViews", "MCP App Views", .optionalBool, "MCP & Tool Search",
            "Open MCP App views in the browser in interactive V3 sessions. Unset follows the environment; applies on the next Kiro start."),
    setting("chat.mcpAppPreview", "MCP App Preview", .picker, "MCP & Tool Search",
            "What an MCP App tool card shows: auto (preview or one-use link), text (link only), or off (raw result). Applies on the next Kiro start.",
            options: options([("auto", "Auto"), ("text", "Text link"), ("off", "Off")]),
            defaultString: "auto"),

    // MARK: Tool Search
    setting("toolSearch.enabled", "Enable Tool Search", .optionalBool, "MCP & Tool Search",
            "Control Tool Search for on-demand MCP tool discovery. V3 loads tools on demand when no value is saved; V2 defaults to off."),
    setting("toolSearch.minPct", "Activation Threshold: Context Window (%)", .number, "MCP & Tool Search",
            "Activate when MCP tool specs exceed this percentage of the context window (V2 default 5). V3 reads this only when toolSearch.enabled is also saved.",
            defaultNumber: 5, allowsDecimals: true),
    setting("toolSearch.minTokens", "Activation Threshold: Tool-spec Tokens", .number, "MCP & Tool Search",
            "Activate when MCP tool specs exceed this token count (V2 default 50000). V3 reads this only when toolSearch.enabled is also saved.",
            defaultNumber: 50000),

    // MARK: Key Bindings
    setting("chat.skimCommandKey", "Fuzzy Search Key (Classic)", .string, "Key Bindings",
            "Key for the fuzzy search command (Classic only)."),
    setting("chat.autocompletionKey", "Autocomplete Acceptance Key (Classic)", .string, "Key Bindings",
            "Key for autocompletion hint acceptance (Classic only)."),
    setting("chat.tangentModeKey", "Tangent Mode Key", .string, "Key Bindings",
            "Key for the tangent mode toggle (Classic only)."),
    setting("chat.delegateModeKey", "Delegate Mode Key", .string, "Key Bindings",
            "Key for the delegate command (Classic only)."),
    setting("chat.keybindings.cancelStream", "Cancel Streaming Response", .string, "Key Bindings",
            "Cancel the current agent response while it streams (default esc). Invalid values fall back to the built-in default.",
            defaultString: "esc"),
    setting("chat.keybindings.closeMenu", "Close Menus and Pickers", .string, "Key Bindings",
            "Close overlay panels and pickers (default esc).", defaultString: "esc"),
    setting("chat.keybindings.quit", "Exit Chat", .string, "Key Bindings",
            "Exit the chat session (default ctrl+c).", defaultString: "ctrl+c"),
    setting("chat.keybindings.moveToBackground", "Move to Background", .string, "Key Bindings",
            "With an empty prompt, move running shell commands to the background (default ctrl+b).",
            defaultString: "ctrl+b"),
    setting("chat.keybindings.viewDiagram", "View Diagram", .string, "Key Bindings",
            "Open a Mermaid diagram that is too wide for the terminal (default ctrl+]).",
            defaultString: "ctrl+]"),
    setting("chat.keybindings.openMcpAppView", "Open MCP App View", .string, "Key Bindings",
            "Open the newest MCP App view in the browser, or list views (default alt+o).",
            defaultString: "alt+o"),
    setting("chat.keybindings.toggleInterruptBehavior", "Toggle Steer/Queue Mode", .string, "Key Bindings",
            "Toggle follow-up delivery mode between steer and queue (default ctrl+s).",
            defaultString: "ctrl+s"),
    setting("chat.keybindings.toggleSessionDashboard", "Toggle Session Dashboard", .string, "Key Bindings",
            "Key binding to toggle the session dashboard."),
    setting("chat.keybindings.kmuxPrefix", "kmux Prefix", .string, "Key Bindings",
            "Global chord that opens the kmux palette and enters kmux from chat (default ctrl+q). Invalid or terminal-reserved values use the default.",
            defaultString: "ctrl+q"),
    setting("chat.keybindings.kmuxKeys", "kmux Key Overrides (JSON)", .json, "Key Bindings",
            "JSON object mapping kmux actions to a chord, a list of chords, or null. Example: {\"tangent\":\"ctrl+f\",\"split-right\":[\"ctrl+s\",\"%\"]}."),

    // MARK: Sessions
    setting("chat.sessionDashboard.scope", "Session Dashboard Scope", .picker, "Sessions & kmux",
            "V3 /sessions directory scope: current lists sessions from the current directory; all lists every workspace.",
            options: options([("current", "Current directory"), ("all", "All workspaces")]), defaultString: "current"),
    setting("chat.sessionDashboard.indexResponses", "Index Agent Responses for Session Search", .bool, "Sessions & kmux",
            "Index assistant responses for /sessions search. Titles and prompts are always indexed; tool output never is.",
            defaultBool: true),
    setting("chat.sessionDashboard.groupBy", "Dashboard Grouping", .picker, "Sessions & kmux",
            "Group sessions by workspace, recency, status, or not at all.",
            options: options([
                ("workspace", "Workspace"),
                ("recency", "Recency"),
                ("status", "Status"),
                ("none", "None"),
            ])),
    setting("chat.sessionDashboard.sortBy", "Dashboard Sort Order", .picker, "Sessions & kmux",
            "Sort sessions by last used, session name, or message count.",
            options: options([
                ("last-used", "Last used"),
                ("name", "Session name"),
                ("messages", "Messages"),
            ])),
    setting("chat.kmux.idleStopMinutes", "Stop Idle kmux Sessions After (minutes)", .number, "Sessions & kmux",
            "Stop an unplaced, idle, off-screen kmux session after this many whole minutes (default 30, minimum 1).",
            defaultNumber: 30),
    setting("chat.sessionAwareness", "Let kmux Sessions Read Other Sessions", .bool, "Sessions & kmux",
            "Let kmux sessions list, search, and read your other sessions.", defaultBool: true),
    setting("chat.sessionMessaging", "Let kmux Sessions Message Each Other", .optionalBool, "Sessions & kmux",
            "Let kmux sessions send and receive messages with other sessions. Off by default outside kmux and its rollout."),
    setting("chat.localSessions", "Allow Local Helper Sessions", .optionalBool, "Sessions & kmux",
            "Let Kiro start and message local helper sessions in kmux. Off by default outside kmux and its rollout."),
    setting("chat.cloudSessions", "Allow Cloud Helper Sessions", .optionalBool, "Sessions & kmux",
            "Let Kiro start and message cloud helper sessions in kmux. Off by default outside kmux and its rollout."),
    setting("memory.mode", "Memory Access", .picker, "Memory",
            "Default memory access for new sessions: read_write (use and create), read_only (use only), or disabled.",
            options: options([
                ("read_write", "Use and create"),
                ("read_only", "Use only"),
                ("disabled", "Don't use"),
            ]), defaultString: "disabled"),
    setting("memory.reflection", "Automatic Memory Updates", .optionalBool, "Memory",
            "Automatic memory updates for new sessions. Takes effect only with read_write access."),
    setting("chat.turnUsage.thisTurn", "Turn Summary: This Turn", .bool, "Appearance & Output",
            "Show this turn's credit usage in the turn summary line.", defaultBool: true),
    setting("chat.turnUsage.thisSession", "Turn Summary: Session Total", .bool, "Appearance & Output",
            "Show the session's cumulative credit usage in the turn summary line.", defaultBool: true),
    setting("chat.turnUsage.time", "Turn Summary: Duration", .bool, "Appearance & Output",
            "Show the turn duration in the turn summary line.", defaultBool: true),
    setting("chat.memories.scope", "Memory List: Scopes", .stringArray, "Memory",
            "Scopes the /memories list shows.", presets: [
                ArrayPreset(label: "Global", value: "global"),
                ArrayPreset(label: "Repository", value: "repo"),
                ArrayPreset(label: "Other", value: "other"),
            ]),
    setting("chat.memories.sortBy", "Memory List: Sort Field", .string, "Memory",
            "Sort key for the /memories list."),
    setting("chat.memories.sortDirection", "Memory List: Sort Direction", .picker, "Memory",
            "Sort direction for the /memories list.",
            options: options([("desc", "Newest first"), ("asc", "Oldest first")])),

    // MARK: Voice
    setting("voice.modelSize", "Whisper Model Size", .picker, "Voice",
            "Local Whisper model size: base (about 148 MB, faster) or small (about 466 MB, more accurate).",
            options: options([("base", "Base"), ("small", "Small")]), defaultString: "base"),
    setting("voice.language", "Transcription Language", .string, "Voice",
            "Transcription language (for example en or es). Use auto to detect.", defaultString: "en"),
    setting("voice.silenceTimeout", "Silence Timeout (s)", .number, "Voice",
            "Seconds of silence before recording auto-stops (default 5).", defaultNumber: 5),
    setting("voice.maxSessionTime", "Maximum Recording Length (s)", .number, "Voice",
            "Maximum recording length in seconds (default 300).", defaultNumber: 300),
    setting("voice.autoSubmit", "Auto-Submit Transcription", .bool, "Voice",
            "Submit the transcription automatically instead of placing it in the input for review.",
            defaultBool: true),
    setting("voice.serverUrl", "Voice Server URL", .string, "Voice",
            "Remote voice server URL for cloud desktops. KIRO_VOICE_SERVER_URL overrides it for one launch."),

    // MARK: API & Auth
    setting("api.timeout", "Streaming Timeout (s)", .number, "API & Auth",
            "Overall timeout in seconds for a streaming response (default 3600).", defaultNumber: 3600),
    setting("api.streamIdleSoftTimeout", "Stream Idle Warning (s)", .number, "API & Auth",
            "Seconds of response-stream silence before a stall warning is shown (default 60).",
            defaultNumber: 60),
    setting("api.streamIdleHardTimeout", "Stream Idle Cancellation (s)", .number, "API & Auth",
            "Seconds of response-stream silence before the stalled request is cancelled (default 300).",
            defaultNumber: 300),
    setting("api.subagentTimeout", "Subagent Idle Timeout (s)", .number, "API & Auth",
            "Seconds a subagent can sit idle before it times out (default 3600). Use 0 to disable.",
            defaultNumber: 3600),
    setting("auth.portalUrl", "Sign-in Portal URL", .string, "API & Auth",
            "HTTPS sign-in portal opened by kiro-cli login. An administrator policy, managed setting, or KIRO_AUTH_PORTAL_URL takes precedence."),

    // MARK: Privacy
    setting("telemetry.enabled", "Telemetry", .optionalBool, "Privacy & Security",
            "Enable or disable telemetry collection."),
    setting("telemetryClientId", "Legacy Telemetry Client ID", .string, "Advanced & Legacy",
            "Legacy client identifier for telemetry."),
    setting("codeWhisperer.shareCodeWhispererContentWithAWS", "Share Content with AWS", .optionalBool, "Privacy & Security",
            "Allow your content to be used for service improvement."),

    // MARK: Advanced
    setting("chat.verbosity.tui", "Tool Output Detail (TUI, JSON)", .json, "Appearance & Output",
            "Saved TUI output-details record. A saved record overrides the theme's verbosity preset. Edit as a JSON object."),
    setting("chat.verbosity.lite", "Tool Output Detail (Lite, JSON)", .json, "Appearance & Output",
            "Lite UI verbosity configuration. Edit as a JSON object."),
    setting("chat.statusLine.tui", "Status Line Items (TUI)", .json, "Appearance & Output",
            "TUI status-line visibility overrides. Edit as a JSON object."),
    setting("chat.statusLine.lite", "Status Line Items (Lite)", .json, "Appearance & Output",
            "Lite status-line visibility overrides. Edit as a JSON object."),
    setting("chat.showTasks", "Show Task Progress", .optionalBool, "Appearance & Output",
            "Show task progress."),
    setting("chat.enableC2s", "Kiro Code Analysis (C2S)", .bool, "Advanced & Legacy",
            "Kiro Code Analysis on the V3 engine where the rollout reaches. On by default; set off to turn it off.",
            defaultBool: true),
    setting("chat.tools.argsMode", "Tool Arguments Display", .picker, "Appearance & Output",
            "Where tool arguments appear in the transcript: off, in the title, inline, or as a block.",
            options: options([
                ("off", "Off"),
                ("title", "In the title"),
                ("inline", "Inline"),
                ("block", "Block"),
            ])),
    setting("chat.tools.showReasoning", "Show Tool Reasoning", .optionalBool, "Appearance & Output",
            "Show the agent's reasoning alongside tool calls."),
    setting("chat.tools.showElapsed", "Show Tool Elapsed Time", .optionalBool, "Appearance & Output",
            "Show elapsed time for each tool call."),
    setting("chat.tools.argsMaxLines", "Tool Argument Line Cap", .number, "Appearance & Output",
            "Maximum displayed lines for tool arguments."),
    setting("chat.tools.argsMaxChars", "Tool Argument Character Cap", .number, "Appearance & Output",
            "Maximum displayed characters for tool arguments."),
    setting("chat.tools.outputMaxLines", "Tool Output Line Cap", .number, "Appearance & Output",
            "Maximum displayed lines for tool output."),
    setting("chat.tools.outputMaxChars", "Tool Output Character Cap", .number, "Appearance & Output",
            "Maximum displayed characters for tool output."),
    setting("chat.tools.persistOutput", "Keep Tool Output", .optionalBool, "Appearance & Output",
            "Keep completed tool output in scrollback."),
    setting("chat.tools.showWriteDiffs", "Show File-write Diffs", .optionalBool, "Appearance & Output",
            "Show diffs for file writes."),
    setting("chat.subagent.showPipeline", "Show Subagent Pipeline", .optionalBool, "Appearance & Output",
            "Show the subagent pipeline in the transcript."),
    setting("chat.subagent.showPrompts", "Show Subagent Prompts", .optionalBool, "Appearance & Output",
            "Show the prompts given to subagents."),
    setting("chat.subagent.showRoles", "Show Subagent Roles", .optionalBool, "Appearance & Output",
            "Show subagent role labels."),
    setting("chat.subagent.showDeps", "Show Subagent Dependencies", .optionalBool, "Appearance & Output",
            "Show dependencies between subagents."),
    setting("chat.subagent.showResponses", "Show Subagent Responses", .optionalBool, "Appearance & Output",
            "Show subagent responses in the transcript."),
]

// Convenience lookups used by the UI.
let knownSettingsByKey: [String: SettingDefinition] = Dictionary(
    uniqueKeysWithValues: knownSettings.map { ($0.key, $0) }
)

func settings(in category: String) -> [SettingDefinition] {
    knownSettings.filter { $0.category == category }
}

// MARK: - Scope and lifecycle metadata

/// Verified against `kiro-cli 3.12.0`: these keys reject workspace overrides.
private let globalOnlySettingKeys: Set<String> = Set("""
chat.agentEngine acp.agentEngine chat.ui chat.uiMode app.disableAutoupdates app.warnOnElevatedPrivileges cleanup.periodDays chat.disableTrustAllConfirmation chat.theme chat.allowAnimations chat.allowAsciiArt chat.allowIcons chat.activityTray chat.codeWrap chat.syntaxHighlight chat.terminalTitle chat.preserveScrollback chat.startFullscreen chat.fullscreenWheelRows chat.fullscreenCopyOnSelect chat.mouseCapture chat.screenReader chat.highPerformanceMode chat.enableCustomSpinnerVerbs chat.spinnerVerbs chat.notificationSound chat.notificationStyle chat.surveyPrompt chat.mcpInitLine chat.startupAnnouncement chat.modelPicker.sortBy chat.modelPicker.hiddenModels chat.enableAutoAgentUpgrade chat.workflowLaunch chat.enableAutoBackground chat.enableSessionRecap chat.enableCodeReview chat.codeReviewLaunch chat.workflow.continueInterrupted chat.workflowMonitor.mouseEnabled chat.specReview.mouseEnabled mcp.loadedBefore chat.enableMcpAppViews chat.mcpAppPreview chat.keybindings.cancelStream chat.keybindings.closeMenu chat.keybindings.quit chat.keybindings.moveToBackground chat.keybindings.viewDiagram chat.keybindings.openMcpAppView chat.keybindings.toggleSessionDashboard chat.keybindings.kmuxPrefix chat.keybindings.kmuxKeys chat.sessionDashboard.scope chat.sessionDashboard.indexResponses chat.sessionDashboard.groupBy chat.sessionDashboard.sortBy chat.kmux.idleStopMinutes chat.sessionAwareness chat.sessionMessaging chat.localSessions chat.cloudSessions memory.mode memory.reflection chat.turnUsage.thisTurn chat.turnUsage.thisSession chat.turnUsage.time chat.memories.scope chat.memories.sortBy chat.memories.sortDirection voice.modelSize voice.language voice.autoSubmit voice.serverUrl auth.portalUrl telemetry.enabled telemetryClientId codeWhisperer.shareCodeWhispererContentWithAWS chat.verbosity.tui chat.verbosity.lite chat.statusLine.tui chat.statusLine.lite chat.showTasks chat.enableC2s chat.tools.argsMode chat.tools.showReasoning chat.tools.showElapsed chat.tools.argsMaxLines chat.tools.argsMaxChars chat.tools.outputMaxLines chat.tools.outputMaxChars chat.tools.persistOutput chat.tools.showWriteDiffs chat.subagent.showPipeline chat.subagent.showPrompts chat.subagent.showRoles chat.subagent.showDeps chat.subagent.showResponses
""".components(separatedBy: " "))

/// Classic-only settings. They remain editable for older CLI versions but are
/// grouped under Advanced & Legacy and badged in the UI.
private let classicOnlySettingKeys: Set<String> = Set("""
chat.diffTool chat.editMode chat.disableMarkdownRendering chat.enableHistoryHints chat.enableContextUsageIndicator chat.enableTodoList chat.enableCheckpoint chat.enableDelegate chat.enableTangentMode introspect.tangentMode chat.skimCommandKey chat.autocompletionKey chat.tangentModeKey chat.delegateModeKey
""".components(separatedBy: " "))

private let legacySettingKeys: Set<String> = Set("""
chat.uiMode telemetryClientId
""".components(separatedBy: " "))

private let internalSettingKeys: Set<String> = Set("""
mcp.loadedBefore telemetryClientId chat.enableC2s
""".components(separatedBy: " "))
