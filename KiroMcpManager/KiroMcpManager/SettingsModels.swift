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
    /// True for settings the CLI refuses to read from a workspace cli.json.
    let globalOnly: Bool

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
        allowsDecimals: Bool = false,
        globalOnly: Bool = false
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
        self.globalOnly = globalOnly
    }
}

// MARK: - Categories

struct SettingCategoryInfo {
    let name: String
    let icon: String
    let subtitle: String
}

let settingCategories = [
    "General",
    "Chat",
    "Appearance",
    "Notifications",
    "Models",
    "Agents & Workflows",
    "Knowledge",
    "MCP",
    "Tool Search",
    "Key Bindings",
    "Sessions",
    "Voice",
    "API & Auth",
    "Privacy",
    "Advanced",
]

let settingCategoryInfo: [String: SettingCategoryInfo] = [
    "General": SettingCategoryInfo(name: "General", icon: "gearshape", subtitle: "Harness, default agent, updates, and data retention"),
    "Chat": SettingCategoryInfo(name: "Chat", icon: "bubble.left.and.bubble.right", subtitle: "Conversation behavior, compaction, history, and prompts"),
    "Appearance": SettingCategoryInfo(name: "Appearance", icon: "paintbrush", subtitle: "Theme, terminal rendering, accessibility, and busy indicators"),
    "Notifications": SettingCategoryInfo(name: "Notifications", icon: "bell", subtitle: "Desktop alerts, sounds, and transcript announcements"),
    "Models": SettingCategoryInfo(name: "Models", icon: "cpu", subtitle: "Default model, reasoning effort, and model picker"),
    "Agents & Workflows": SettingCategoryInfo(name: "Agents & Workflows", icon: "person.2", subtitle: "Agent upgrades, subagents, workflows, and code review"),
    "Knowledge": SettingCategoryInfo(name: "Knowledge", icon: "books.vertical", subtitle: "Knowledge bases and LSP code intelligence"),
    "MCP": SettingCategoryInfo(name: "MCP", icon: "server.rack", subtitle: "Model Context Protocol timeouts and MCP App views"),
    "Tool Search": SettingCategoryInfo(name: "Tool Search", icon: "magnifyingglass", subtitle: "On-demand MCP tool discovery"),
    "Key Bindings": SettingCategoryInfo(name: "Key Bindings", icon: "keyboard", subtitle: "Classic shortcuts, terminal UI chords, and kmux keys"),
    "Sessions": SettingCategoryInfo(name: "Sessions", icon: "clock.arrow.circlepath", subtitle: "Session dashboard, kmux projects, memory, and usage"),
    "Voice": SettingCategoryInfo(name: "Voice", icon: "mic", subtitle: "Local Whisper transcription and remote voice input"),
    "API & Auth": SettingCategoryInfo(name: "API & Auth", icon: "network", subtitle: "Streaming timeouts and the browser sign-in portal"),
    "Privacy": SettingCategoryInfo(name: "Privacy", icon: "hand.raised", subtitle: "Telemetry and content sharing"),
    "Advanced": SettingCategoryInfo(name: "Advanced", icon: "slider.horizontal.3", subtitle: "Raw records and less common CLI switches"),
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
    allowsDecimals: Bool = false,
    globalOnly: Bool = false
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
        allowsDecimals: allowsDecimals,
        globalOnly: globalOnly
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
    setting("chat.agentEngine", "Agent Engine", .picker, "General",
            "Agent harness for kiro-cli and kiro-cli chat: v3, v2, or v1. Unset starts V3 where it can run. Does not apply to kiro-cli acp.",
            options: options([("v3", "V3"), ("v2", "V2"), ("v1", "V1 (retired Classic)")]), globalOnly: true),
    setting("acp.agentEngine", "ACP Agent Engine", .picker, "General",
            "Agent harness for kiro-cli acp: v3, v2, or v1 (v1 runs V2). The --agent-engine flag overrides it.",
            options: options([("v3", "V3"), ("v2", "V2"), ("v1", "V1 (runs V2)")]), globalOnly: true),
    setting("chat.ui", "Chat UI", .picker, "General",
            "Interface: tui (default) or classic. In CLI 3.0+ classic no longer runs interactively; a launch that selects it is offered V3.",
            options: options([("tui", "TUI"), ("classic", "Classic")]), defaultString: "tui"),
    setting("chat.uiMode", "UI Mode", .picker, "General",
            "Legacy message-rendering mode. Modern sessions use tui; lite is the lightweight UI; structured only shaped Classic output and has no effect in CLI 3.0+.",
            options: options([("tui", "TUI"), ("lite", "Lite"), ("structured", "Structured (legacy)")]), defaultString: "tui"),
    setting("chat.defaultAgent", "Default Agent", .string, "General",
            "Default agent configuration for new sessions (for example default or a custom agent name)."),
    setting("app.disableAutoupdates", "Disable Auto-Updates", .bool, "General",
            "Disable background auto-updates.", defaultBool: false),
    setting("app.warnOnElevatedPrivileges", "Warn on Elevated Privileges", .bool, "General",
            "Warn when Kiro CLI starts as root (macOS/Linux) or Administrator (Windows).",
            defaultBool: true, globalOnly: true),
    setting("cleanup.periodDays", "Data Retention (days)", .number, "General",
            "Days after which old conversations and data are deleted. Leave unset to use the CLI default."),
    setting("hooks.showStatus", "Show Hook Status", .bool, "General",
            "Show hook execution status messages.", defaultBool: true),
    setting("chat.disableTrustAllConfirmation", "Skip Trust-All Confirmation", .bool, "General",
            "Skip the trust-all-tools confirmation gate on startup.", defaultBool: false),
    setting("chat.disableInheritingDefaultResources", "Disable Inherited Resources", .bool, "General",
            "Stop custom agents from inheriting global/workspace steering, skills, and project marker files such as AGENTS.md.",
            defaultBool: false),

    // MARK: Chat
    setting("chat.greeting.enabled", "Show Greeting", .bool, "Chat",
            "Show the greeting message on chat start.", defaultBool: true),
    setting("chat.diffTool", "Diff Tool", .string, "Chat",
            "External diff tool for viewing code changes (Classic only). V3 uses the built-in diff viewer."),
    setting("chat.editMode", "Vi Edit Mode", .optionalBool, "Chat",
            "Enable Vi edit mode (Classic only)."),
    setting("chat.disableMarkdownRendering", "Disable Markdown", .optionalBool, "Chat",
            "Disable markdown formatting (Classic only)."),
    setting("chat.disableGranularTrust", "Disable Granular Trust", .optionalBool, "Chat",
            "Disable tiered trust options for tool approvals (terminal UI only)."),
    setting("chat.autoExpandToolOutput", "Auto-Expand Tool Output", .optionalBool, "Chat",
            "Auto-expand tool output instead of collapsed previews. File-write cards otherwise show up to 40 diff rows."),
    setting("chat.enablePromptHints", "Prompt Hints", .bool, "Chat",
            "Show rotating prompt hints with tips and shortcuts on empty input.", defaultBool: true),
    setting("chat.enableHistoryHints", "History Hints", .optionalBool, "Chat",
            "Show conversation history hints (Classic only)."),
    setting("chat.disableAutoCompaction", "Disable Auto-Compaction", .bool, "Chat",
            "Disable automatic conversation summarization.", defaultBool: false),
    setting("compaction.autoCompactionThreshold", "Compaction Threshold (%)", .number, "Chat",
            "Context usage percentage at which automatic compaction starts in a V3 session (default 80). Accepts 0–100 with up to two decimals.",
            defaultNumber: 80, allowsDecimals: true),
    setting("compaction.excludeMessages", "Compaction Exclude Messages", .number, "Chat",
            "Minimum message pairs to retain during compaction."),
    setting("compaction.excludeContextWindowPercent", "Compaction Exclude Context (%)", .number, "Chat",
            "Minimum percentage of the context window to retain during compaction."),
    setting("chat.disableWrap", "Disable Hard Wrap", .bool, "Chat",
            "Emit chat output without hard line breaks for clean copy-paste. Terminal soft-wrap still applies. Separate from code wrap.",
            defaultBool: false),
    setting("chat.historyMode", "Prompt History Scope", .picker, "Chat",
            "Prompt history scope: session (per-session, default) or global (shared across sessions). Applies on the next session.",
            options: options([("session", "Per session"), ("global", "Global")]), defaultString: "session"),
    setting("chat.enableContextUsageIndicator", "Context Usage Indicator", .optionalBool, "Chat",
            "Show context usage percentage in the prompt (Classic only)."),
    setting("chat.defaultInterruptBehavior", "Follow-up Delivery", .picker, "Chat",
            "Default follow-up delivery mode for new chat sessions: steer the running turn or queue the message.",
            options: options([("steer", "Steer"), ("queue", "Queue")])),
    setting("chat.enableTodoList", "Todo List", .optionalBool, "Chat",
            "Enable the todo list feature in Classic. V3 does not provide todo_list, so this has no effect there."),
    setting("chat.enableCheckpoint", "Checkpoints", .optionalBool, "Chat",
            "Enable checkpoints in Classic. V3 uses /rewind for conversation branches instead."),
    setting("chat.enableDelegate", "Delegate Tool", .optionalBool, "Chat",
            "Enable the delegate tool (Classic only)."),
    setting("chat.enableTangentMode", "Tangent Mode", .optionalBool, "Chat",
            "Enable tangent mode in Classic. V3 provides /tangent natively."),
    setting("introspect.tangentMode", "Introspect Tangent Mode", .optionalBool, "Chat",
            "Auto-enter tangent mode for introspect questions (Classic only)."),
    setting("introspect.progressiveMode", "Introspect Progressive Mode", .bool, "Chat",
            "Use progressive documentation loading instead of semantic search. Skips the model download and returns the documentation index.",
            defaultBool: false),

    // MARK: Appearance
    setting("chat.theme", "Theme", .string, "Appearance",
            "Theme ID: default, classic, or a user theme from ~/.kiro/themes. Use /theme to browse themes and Base16 palettes."),
    setting("chat.outputStyle", "Output Style", .string, "Appearance",
            "V3 response style. Built-in choices include Proactive, Explanatory, and Learning; the active agent can supply others."),
    setting("chat.allowAnimations", "Allow Animations", .bool, "Appearance",
            "Animated spinners and shimmers. When off, indicators show static frames.", defaultBool: true),
    setting("chat.allowAsciiArt", "Allow ASCII Art", .bool, "Appearance",
            "Unicode/braille symbols and box-drawing. When off, falls back to plain ASCII.", defaultBool: true),
    setting("chat.allowIcons", "Allow Icons", .bool, "Appearance",
            "Status indicator icons. When off, uses text-only labels.", defaultBool: true),
    setting("chat.activityTray", "Activity Tray", .optionalBool, "Appearance",
            "Show the activity tray. Unset follows the active theme."),
    setting("chat.codeWrap", "Code Wrap", .optionalBool, "Appearance",
            "Wrap code like prose instead of scrolling code blocks. Unset follows the active theme."),
    setting("chat.syntaxHighlight", "Syntax Highlighting", .optionalBool, "Appearance",
            "Highlight code blocks. Unset follows the active theme."),
    setting("chat.terminalTitle", "Terminal Title", .bool, "Appearance",
            "Set the terminal window/tab title to session information (CLI 3.12+). A /title name takes precedence.",
            defaultBool: true, globalOnly: true),
    setting("chat.preserveScrollback", "Preserve Scrollback", .bool, "Appearance",
            "Preserve terminal history when the interface redraws. Turn off to restore clear-and-repaint behavior.",
            defaultBool: true),
    setting("chat.startFullscreen", "Start Fullscreen", .bool, "Appearance",
            "Start interactive TUI and Lite sessions in fullscreen. Non-interactive runs still start inline.",
            defaultBool: false, globalOnly: true),
    setting("chat.fullscreenWheelRows", "Fullscreen Wheel Rows", .number, "Appearance",
            "Rows the fullscreen transcript moves per mouse wheel event. Valid values: 1, 2, or 3 (default 2).",
            defaultNumber: 2),
    setting("chat.fullscreenCopyOnSelect", "Fullscreen Copy on Select", .bool, "Appearance",
            "Copy dragged text in the fullscreen TUI. Off leaves copying to the terminal.",
            defaultBool: true),
    setting("chat.mouseCapture", "Mouse Capture", .picker, "Appearance",
            "Whether Kiro captures the mouse on every screen: on or off. Off leaves clicks, selection, and wheel to your terminal or tmux. Applies to new sessions.",
            options: options([("on", "On"), ("off", "Off")]), defaultString: "on", globalOnly: true),
    setting("chat.screenReader", "Screen Reader", .picker, "Appearance",
            "Full terminal UI screen reader support: auto (VoiceOver on a local Mac), on, or off. IME input may move while active.",
            options: options([("auto", "Auto"), ("on", "On"), ("off", "Off")]), defaultString: "auto", globalOnly: true),
    setting("chat.highPerformanceMode", "High Performance Mode", .bool, "Appearance",
            "Stream content updates at up to 120 Hz instead of the default 16 ms cadence. Uses more CPU while streaming.",
            defaultBool: false),
    setting("chat.enableCustomSpinnerVerbs", "Custom Spinner Verbs", .bool, "Appearance",
            "Use the verb pool from chat.spinnerVerbs for the busy indicator.", defaultBool: false),
    setting("chat.spinnerVerbs", "Spinner Verb Pool", .spinnerVerbs, "Appearance",
            "Custom busy-indicator verbs. Use append to add to the built-in pool or replace to use only your verbs."),

    // MARK: Notifications
    setting("chat.enableNotifications", "Desktop Notifications", .optionalBool, "Notifications",
            "Enable desktop notification alerts."),
    setting("chat.notificationMethod", "Notification Method", .picker, "Notifications",
            "Notification delivery method: auto, bel, or osc9.",
            options: options([("auto", "Auto"), ("bel", "BEL"), ("osc9", "OSC 9")]), defaultString: "auto"),
    setting("chat.notificationSound", "Notification Sound", .bool, "Notifications",
            "Play Kiro's tone with each notification. The terminal's own alert still sounds.",
            defaultBool: true, globalOnly: true),
    setting("chat.notificationStyle", "Notification Style", .picker, "Notifications",
            "Transcript notification style: alert or plain. This does not choose desktop delivery. Unset follows the active theme.",
            options: options([("alert", "Alert"), ("plain", "Plain")])),
    setting("chat.surveyPrompt", "Survey Prompt", .optionalBool, "Notifications",
            "Show the feedback survey prompt. Unset follows the active theme."),
    setting("chat.mcpInitLine", "MCP Initialization Line", .optionalBool, "Notifications",
            "Show the MCP initialization line on the welcome screen. Unset follows the active theme."),
    setting("chat.startupAnnouncement", "Startup Announcement", .optionalBool, "Notifications",
            "Show the startup announcement. Unset follows the active theme."),

    // MARK: Models
    setting("chat.defaultModel", "Default Model", .string, "Models",
            "Default AI model for conversations (for example claude-sonnet-4.6). Use /model set-current-as-default in a session."),
    setting("chat.enableThinking", "Thinking Tool", .optionalBool, "Models",
            "Enable the thinking tool for complex reasoning. Distinct from chat.showThinking, which displays the model's own reasoning blocks."),
    setting("chat.showThinking", "Show Thinking", .picker, "Models",
            "How reasoning blocks appear: expanded (default), collapsed, or off. Legacy true/false values are read as collapsed/off.",
            options: options([("expanded", "Expanded"), ("collapsed", "Collapsed"), ("off", "Off")]), defaultString: "expanded"),
    setting("chat.showThinkingTips", "Thinking Tips", .bool, "Models",
            "Show a feature tip below the thinking indicator while waiting.", defaultBool: true),
    setting("chat.modelDefaults", "Model Defaults", .modelDefaults, "Models",
            "Per-model defaults (effort, thinking, max_tokens) applied to new sessions. Claude models use output_config; GPT models use reasoning."),
    setting("chat.modelPicker.sortBy", "Model Picker Sort", .picker, "Models",
            "Sort order in the /model picker.",
            options: options([("last-used", "Last used"), ("cost", "Cost"), ("company", "Company")])),
    setting("chat.modelPicker.hiddenModels", "Hidden Models", .stringArray, "Models",
            "Model IDs the /model picker leaves out.", presets: modelPresets),

    // MARK: Agents & Workflows
    setting("chat.enableAutoAgentUpgrade", "Auto-Upgrade Agents", .bool, "Agents & Workflows",
            "Upgrade V2-format agents to V3 when a V3 session starts. Turn off to keep legacy agent files unchanged.",
            defaultBool: true, globalOnly: true),
    setting("chat.enableSubagent", "Subagents", .optionalBool, "Agents & Workflows",
            "Enable the subagent feature."),
    setting("chat.enableWorkflows", "Workflows", .bool, "Agents & Workflows",
            "Enable declarative Workflows in V3 sessions. Restart Kiro CLI after changing.", defaultBool: false),
    setting("chat.workflowLaunch", "Workflow Use", .picker, "Agents & Workflows",
            "When V3 starts Workflows: only when asked, only for large tasks, or as much as possible.",
            options: options([
                ("when-asked", "Only when asked"),
                ("large-tasks", "Only for large tasks"),
                ("delegate-all", "As much as possible"),
            ]), defaultString: "when-asked"),
    setting("chat.enableAutoBackground", "Auto Background", .bool, "Agents & Workflows",
            "Move a shell command still running after 60 seconds to the background in V3. Applies to new sessions.",
            defaultBool: true, globalOnly: true),
    setting("chat.enableSessionRecap", "Session Recap", .bool, "Agents & Workflows",
            "Generate an automatic recap after you have been away for three minutes. Each recap is one billed model call.",
            defaultBool: false),
    setting("chat.enableCodeReview", "Kiro Reviewer", .bool, "Agents & Workflows",
            "Enable Kiro reviewer and /review on the V3 engine where the rollout reaches. Takes effect the next time Kiro starts.",
            defaultBool: false),
    setting("chat.codeReviewLaunch", "Reviewer Mode", .picker, "Agents & Workflows",
            "When Kiro reviewer runs: only when asked, before opening a pull request, or fix until clean.",
            options: options([
                ("when-asked", "Only when asked"),
                ("before-pr", "Before opening a PR"),
                ("autofix", "Fix until clean"),
            ]), defaultString: "when-asked"),
    setting("chat.workflow.continueInterrupted", "Continue Interrupted Workflows", .optionalBool, "Agents & Workflows",
            "Continue interrupted workflows after reconnecting."),
    setting("chat.workflowMonitor.mouseEnabled", "Workflow Monitor Mouse", .optionalBool, "Agents & Workflows",
            "Enable mouse controls in the workflow monitor."),
    setting("chat.specReview.mouseEnabled", "Spec Review Mouse", .optionalBool, "Agents & Workflows",
            "Enable mouse controls in spec review."),

    // MARK: Knowledge
    setting("chat.enableKnowledge", "Knowledge Base", .optionalBool, "Knowledge",
            "Enable knowledge base functionality. V3 enables knowledge by default; V1/V2 require this to be on."),
    setting("chat.enableCodeIntelligence", "Code Intelligence", .optionalBool, "Knowledge",
            "Enable V3 code intelligence (LSP-backed navigation and semantic indexes)."),
    setting("knowledge.defaultIncludePatterns", "Include Patterns", .stringArray, "Knowledge",
            "Default file patterns to include when indexing.", presets: [
                ArrayPreset(label: "Rust", value: "*.rs"),
                ArrayPreset(label: "Python", value: "**/*.py"),
                ArrayPreset(label: "JavaScript", value: "**/*.js"),
                ArrayPreset(label: "TypeScript", value: "**/*.ts"),
                ArrayPreset(label: "Markdown", value: "**/*.md"),
                ArrayPreset(label: "Text", value: "**/*.txt"),
            ]),
    setting("knowledge.defaultExcludePatterns", "Exclude Patterns", .stringArray, "Knowledge",
            "Default file patterns to exclude when indexing.", presets: [
                ArrayPreset(label: "target/", value: "target/**"),
                ArrayPreset(label: "node_modules/", value: "node_modules/**"),
                ArrayPreset(label: "__pycache__/", value: "__pycache__/**"),
                ArrayPreset(label: ".git/", value: ".git/**"),
            ]),
    setting("knowledge.maxFiles", "Max Files", .number, "Knowledge",
            "Maximum files for indexing."),
    setting("knowledge.chunkSize", "Chunk Size", .number, "Knowledge",
            "Text chunk size for processing."),
    setting("knowledge.chunkOverlap", "Chunk Overlap", .number, "Knowledge",
            "Overlap between text chunks."),
    setting("knowledge.indexType", "Index Type", .picker, "Knowledge",
            "Type of knowledge index: Fast (BM25 keyword search) or Best (semantic search).",
            options: options([("Fast", "Fast (BM25)"), ("Best", "Best (Semantic)")])),

    // MARK: MCP
    setting("mcp.initTimeout", "Init Timeout (ms)", .number, "MCP",
            "MCP server initialization timeout in milliseconds (default 5000).", defaultNumber: 5000),
    setting("mcp.noInteractiveTimeout", "Non-Interactive Timeout (ms)", .number, "MCP",
            "MCP initialization timeout in milliseconds for non-interactive runs (default 30000).",
            defaultNumber: 30000),
    setting("mcp.loadedBefore", "Loaded Before", .optionalBool, "MCP",
            "Track previously loaded MCP servers."),
    setting("chat.enableMcpAppViews", "MCP App Views", .optionalBool, "MCP",
            "Open MCP App views in the browser in interactive V3 sessions. Unset follows the environment; applies on the next Kiro start.",
            globalOnly: true),
    setting("chat.mcpAppPreview", "MCP App Preview", .picker, "MCP",
            "What an MCP App tool card shows: auto (preview or one-use link), text (link only), or off (raw result). Applies on the next Kiro start.",
            options: options([("auto", "Auto"), ("text", "Text link"), ("off", "Off")]),
            defaultString: "auto", globalOnly: true),

    // MARK: Tool Search
    setting("toolSearch.enabled", "Tool Search", .optionalBool, "Tool Search",
            "Control Tool Search for on-demand MCP tool discovery. V3 loads tools on demand when no value is saved; V2 defaults to off."),
    setting("toolSearch.minPct", "Min Context (%)", .number, "Tool Search",
            "Activate when MCP tool specs exceed this percentage of the context window (V2 default 5). V3 reads this only when toolSearch.enabled is also saved.",
            defaultNumber: 5, allowsDecimals: true),
    setting("toolSearch.minTokens", "Min Tokens", .number, "Tool Search",
            "Activate when MCP tool specs exceed this token count (V2 default 50000). V3 reads this only when toolSearch.enabled is also saved.",
            defaultNumber: 50000),

    // MARK: Key Bindings
    setting("chat.skimCommandKey", "Skim Command Key", .string, "Key Bindings",
            "Key for the fuzzy search command (Classic only)."),
    setting("chat.autocompletionKey", "Autocompletion Key", .string, "Key Bindings",
            "Key for autocompletion hint acceptance (Classic only)."),
    setting("chat.tangentModeKey", "Tangent Mode Key", .string, "Key Bindings",
            "Key for the tangent mode toggle (Classic only)."),
    setting("chat.delegateModeKey", "Delegate Mode Key", .string, "Key Bindings",
            "Key for the delegate command (Classic only)."),
    setting("chat.keybindings.cancelStream", "Cancel Stream", .string, "Key Bindings",
            "Cancel the current agent response while it streams (default esc). Invalid values fall back to the built-in default.",
            defaultString: "esc"),
    setting("chat.keybindings.closeMenu", "Close Menu", .string, "Key Bindings",
            "Close overlay panels and pickers (default esc).", defaultString: "esc"),
    setting("chat.keybindings.quit", "Quit", .string, "Key Bindings",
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
    setting("chat.keybindings.toggleInterruptBehavior", "Toggle Follow-up Delivery", .string, "Key Bindings",
            "Toggle follow-up delivery mode between steer and queue (default ctrl+s).",
            defaultString: "ctrl+s"),
    setting("chat.keybindings.toggleSessionDashboard", "Toggle Session Dashboard", .string, "Key Bindings",
            "Key binding to toggle the session dashboard."),
    setting("chat.keybindings.kmuxPrefix", "kmux Prefix", .string, "Key Bindings",
            "Global chord that opens the kmux palette and enters kmux from chat (default ctrl+q). Invalid or terminal-reserved values use the default.",
            defaultString: "ctrl+q"),
    setting("chat.keybindings.kmuxKeys", "kmux Key Map", .json, "Key Bindings",
            "JSON object mapping kmux actions to a chord, a list of chords, or null. Example: {\"tangent\":\"ctrl+f\",\"split-right\":[\"ctrl+s\",\"%\"]}."),

    // MARK: Sessions
    setting("chat.sessionDashboard.scope", "Session Scope", .picker, "Sessions",
            "V3 /sessions directory scope: current lists sessions from the current directory; all lists every workspace.",
            options: options([("current", "Current directory"), ("all", "All workspaces")]), defaultString: "current"),
    setting("chat.sessionDashboard.indexResponses", "Index Responses", .bool, "Sessions",
            "Index assistant responses for /sessions search. Titles and prompts are always indexed; tool output never is.",
            defaultBool: true),
    setting("chat.sessionDashboard.groupBy", "Session Grouping", .string, "Sessions",
            "Session dashboard grouping mode."),
    setting("chat.sessionDashboard.sortBy", "Session Sorting", .string, "Sessions",
            "Session dashboard sorting mode."),
    setting("chat.kmux.idleStopMinutes", "kmux Idle Stop (minutes)", .number, "Sessions",
            "Stop an unplaced, idle, off-screen kmux session after this many whole minutes (default 30, minimum 1).",
            defaultNumber: 30),
    setting("chat.sessionAwareness", "Session Awareness", .bool, "Sessions",
            "Let kmux sessions list, search, and read your other sessions.", defaultBool: true),
    setting("chat.sessionMessaging", "Session Messaging", .bool, "Sessions",
            "Let kmux sessions send and receive messages with other sessions.", defaultBool: true),
    setting("chat.localSessions", "Local Sessions", .bool, "Sessions",
            "Let Kiro start and message local helper sessions in kmux.", defaultBool: true),
    setting("chat.cloudSessions", "Cloud Sessions", .bool, "Sessions",
            "Let Kiro start and message cloud helper sessions in kmux.", defaultBool: true),
    setting("memory.mode", "Memory Access", .picker, "Sessions",
            "Default memory access for new sessions: read_write (use and create), read_only (use only), or disabled.",
            options: options([
                ("read_write", "Use and create"),
                ("read_only", "Use only"),
                ("disabled", "Don't use"),
            ]), defaultString: "disabled"),
    setting("memory.reflection", "Memory Reflection", .optionalBool, "Sessions",
            "Automatic memory updates for new sessions. Takes effect only with read_write access."),
    setting("chat.turnUsage.thisTurn", "Turn Usage: This Turn", .bool, "Sessions",
            "Show this turn's credit usage in the turn summary line.", defaultBool: true),
    setting("chat.turnUsage.thisSession", "Turn Usage: This Session", .bool, "Sessions",
            "Show the session's cumulative credit usage in the turn summary line.", defaultBool: true),
    setting("chat.turnUsage.time", "Turn Usage: Duration", .bool, "Sessions",
            "Show the turn duration in the turn summary line.", defaultBool: true),
    setting("chat.memories.scope", "/memories Scopes", .stringArray, "Sessions",
            "Scopes the /memories list shows.", presets: [
                ArrayPreset(label: "Global", value: "global"),
                ArrayPreset(label: "Repository", value: "repo"),
                ArrayPreset(label: "Other", value: "other"),
            ]),
    setting("chat.memories.sortBy", "/memories Sort Key", .string, "Sessions",
            "Sort key for the /memories list."),
    setting("chat.memories.sortDirection", "/memories Sort Direction", .picker, "Sessions",
            "Sort direction for the /memories list.",
            options: options([("desc", "Newest first"), ("asc", "Oldest first")])),

    // MARK: Voice
    setting("voice.modelSize", "Whisper Model", .picker, "Voice",
            "Local Whisper model size: base (about 148 MB, faster) or small (about 466 MB, more accurate).",
            options: options([("base", "Base"), ("small", "Small")]), defaultString: "base"),
    setting("voice.language", "Transcription Language", .string, "Voice",
            "Transcription language (for example en or es). Use auto to detect.", defaultString: "en"),
    setting("voice.silenceTimeout", "Silence Timeout (s)", .number, "Voice",
            "Seconds of silence before recording auto-stops (default 5).", defaultNumber: 5),
    setting("voice.maxSessionTime", "Max Recording (s)", .number, "Voice",
            "Maximum recording length in seconds (default 300).", defaultNumber: 300),
    setting("voice.autoSubmit", "Auto-Submit Transcription", .bool, "Voice",
            "Submit the transcription automatically instead of placing it in the input for review.",
            defaultBool: true),
    setting("voice.serverUrl", "Voice Server URL", .string, "Voice",
            "Remote voice server URL for cloud desktops. KIRO_VOICE_SERVER_URL overrides it for one launch."),

    // MARK: API & Auth
    setting("api.timeout", "Streaming Timeout (s)", .number, "API & Auth",
            "Overall timeout in seconds for a streaming response (default 3600).", defaultNumber: 3600),
    setting("api.streamIdleSoftTimeout", "Idle Warning (s)", .number, "API & Auth",
            "Seconds of response-stream silence before a stall warning is shown (default 60).",
            defaultNumber: 60),
    setting("api.streamIdleHardTimeout", "Idle Cancel (s)", .number, "API & Auth",
            "Seconds of response-stream silence before the stalled request is cancelled (default 300).",
            defaultNumber: 300),
    setting("api.subagentTimeout", "Subagent Idle Timeout (s)", .number, "API & Auth",
            "Seconds a subagent can sit idle before it times out (default 3600). Use 0 to disable.",
            defaultNumber: 3600),
    setting("auth.portalUrl", "Sign-in Portal URL", .string, "API & Auth",
            "HTTPS sign-in portal opened by kiro-cli login. An administrator policy, managed setting, or KIRO_AUTH_PORTAL_URL takes precedence.",
            globalOnly: true),

    // MARK: Privacy
    setting("telemetry.enabled", "Telemetry", .optionalBool, "Privacy",
            "Enable or disable telemetry collection."),
    setting("telemetryClientId", "Telemetry Client ID", .string, "Privacy",
            "Legacy client identifier for telemetry."),
    setting("codeWhisperer.shareCodeWhispererContentWithAWS", "Share Content with AWS", .optionalBool, "Privacy",
            "Allow your content to be used for service improvement."),

    // MARK: Advanced
    setting("chat.verbosity.tui", "TUI Verbosity Record", .json, "Advanced",
            "Saved TUI output-details record. A saved record overrides the theme's verbosity preset. Edit as a JSON object."),
    setting("chat.verbosity.lite", "Lite Verbosity Record", .json, "Advanced",
            "Lite UI verbosity configuration. Edit as a JSON object."),
    setting("chat.statusLine.tui", "TUI Status Line", .json, "Advanced",
            "TUI status-line visibility overrides. Edit as a JSON object."),
    setting("chat.statusLine.lite", "Lite Status Line", .json, "Advanced",
            "Lite status-line visibility overrides. Edit as a JSON object."),
    setting("chat.showTasks", "Show Task Progress", .optionalBool, "Advanced",
            "Show task progress."),
    setting("chat.enableC2s", "Code Analysis (Code-to-Spec)", .bool, "Advanced",
            "Kiro Code Analysis on the V3 engine where the rollout reaches. On by default; set off to turn it off.",
            defaultBool: true),
]

// Convenience lookups used by the UI.
let knownSettingsByKey: [String: SettingDefinition] = Dictionary(
    uniqueKeysWithValues: knownSettings.map { ($0.key, $0) }
)

func settings(in category: String) -> [SettingDefinition] {
    knownSettings.filter { $0.category == category }
}