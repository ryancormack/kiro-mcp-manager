import SwiftUI

struct MenuContentView: View {
    @Bindable var manager: MCPConfigManager
    @Bindable var settingsManager: SettingsManager

    @State private var selectedTab = 0
    @State private var showingAddServer = false
    @State private var editingTarget: ServerEditTarget?

    var body: some View {
        Group {
            if let target = editingTarget {
                AddServerView(manager: manager, editing: target, onDismiss: { editingTarget = nil })
            } else if showingAddServer {
                AddServerView(manager: manager, editing: nil, onDismiss: { showingAddServer = false })
            } else {
                mainContentView
            }
        }
        .frame(width: 640)
        .onAppear {
            if manager.hasBookmark {
                manager.loadConfig()
                settingsManager.loadSettings()
            }
        }
    }

    private var mainContentView: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !manager.hasBookmark {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Grant access to your Kiro settings folder")
                        .font(.headline)
                    Text("Select ~/.kiro/settings so the app can read and write mcp.json and cli.json. The permission is remembered across launches.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Select Settings Folder…") {
                        manager.requestFileAccess()
                    }
                }
                .padding(16)
            } else {
                Picker("", selection: $selectedTab) {
                    Text("MCP Servers").tag(0)
                    Text("CLI Settings").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)

                Divider()

                if selectedTab == 0 {
                    ScrollView(.vertical, showsIndicators: true) {
                        MCPServersView(
                            manager: manager,
                            onEdit: { name, server in
                                editingTarget = ServerEditTarget(name: name, server: server)
                            }
                        )
                    }
                    .frame(minHeight: 80, maxHeight: 480)
                } else {
                    SettingsSection(manager: settingsManager)
                        .frame(height: 520)
                }
            }

            Divider().padding(.vertical, 4)

            HStack(spacing: 10) {
                if selectedTab == 0 {
                    Button("Add Server…") {
                        showingAddServer = true
                    }
                    Button("Edit Config…") {
                        manager.openInEditor()
                    }
                } else {
                    Button("Edit Settings…") {
                        settingsManager.openInEditor()
                    }
                    Button("Docs") {
                        NSWorkspace.shared.open(URL(string: "https://kiro.dev/docs/reference/settings/")!)
                    }
                }
                Spacer()
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 8)
        }
    }
}

// MARK: - MCP servers

private struct MCPServersView: View {
    @Bindable var manager: MCPConfigManager
    let onEdit: (String, McpServer) -> Void

    var body: some View {
        if let error = manager.errorMessage {
            VStack(alignment: .leading, spacing: 8) {
                Text("Couldn't read MCP configuration")
                    .font(.callout)
                    .fontWeight(.medium)
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
        } else if manager.servers.isEmpty {
            VStack(spacing: 6) {
                Image(systemName: "server.rack")
                    .font(.title2)
                    .foregroundStyle(.secondary)
                Text("No MCP servers configured")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Text("Add a server, or edit ~/.kiro/settings/mcp.json directly.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 32)
        } else {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(manager.servers, id: \.name) { entry in
                    ServerRow(
                        name: entry.name,
                        server: entry.server,
                        disabledTools: manager.tools[entry.name] ?? [],
                        onToggle: { manager.toggleServer(name: entry.name) },
                        onToggleTool: { tool in manager.toggleTool(serverName: entry.name, tool: tool) },
                        onAddTool: { tool in manager.addDisabledTool(serverName: entry.name, tool: tool) },
                        onRemoveAutoApprove: { tool in
                            var approved = entry.server.autoApprove
                            approved.removeAll { $0 == tool }
                            manager.setAutoApprove(serverName: entry.name, tools: approved)
                        },
                        onAddAutoApprove: { tool in
                            manager.addAutoApproveTool(serverName: entry.name, tool: tool)
                        },
                        onEdit: { onEdit(entry.name, entry.server) },
                        onDelete: { manager.deleteServer(name: entry.name) }
                    )
                }
            }
            .padding(.vertical, 2)
        }
    }
}

private struct ServerRow: View {
    let name: String
    let server: McpServer
    let disabledTools: [String]
    let onToggle: () -> Void
    let onToggleTool: (String) -> Void
    let onAddTool: (String) -> Void
    let onRemoveAutoApprove: (String) -> Void
    let onAddAutoApprove: (String) -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    @State private var isExpanded = false
    @State private var newToolName = ""
    @State private var newAutoApproveTool = ""
    @State private var showDeleteConfirmation = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Button(action: { isExpanded.toggle() }) {
                    HStack(spacing: 10) {
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                            .font(.callout)
                            .frame(width: 14)
                            .foregroundStyle(.secondary)
                        Image(systemName: server.isRemote ? "globe" : "terminal")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .frame(width: 18)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(name)
                                .fontWeight(.medium)
                                .lineLimit(1)
                            Text(server.isRemote ? "Remote" : "Local")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 8)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Toggle("", isOn: Binding(
                    get: { !server.isDisabled },
                    set: { _ in onToggle() }
                ))
                .toggleStyle(.switch)
                .labelsHidden()
                .help(server.isDisabled ? "Enable server" : "Disable server")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)

            if isExpanded {
                VStack(alignment: .leading, spacing: 12) {
                    connectionSummary

                    toolSection(
                        title: "Disabled Tools",
                        emptyText: "No tools disabled",
                        tools: disabledTools,
                        fieldPlaceholder: "Tool name to disable",
                        newTool: $newToolName,
                        onAdd: {
                            onAddTool(newToolName)
                            newToolName = ""
                        },
                        onRemove: { tool in onToggleTool(tool) },
                        removeLabel: "Enable",
                        footnote: "Run /mcp in a Kiro session to see each server's tools."
                    )

                    toolSection(
                        title: "Auto-Approve Tools",
                        emptyText: "No tools auto-approved",
                        tools: server.autoApprove,
                        fieldPlaceholder: "Tool name to auto-approve",
                        newTool: $newAutoApproveTool,
                        onAdd: {
                            onAddAutoApprove(newAutoApproveTool)
                            newAutoApproveTool = ""
                        },
                        onRemove: onRemoveAutoApprove,
                        removeLabel: "Remove",
                        footnote: "Auto-approved tools run without a permission prompt. Use * to auto-approve every tool."
                    )

                    Divider()

                    HStack(spacing: 12) {
                        Button("Edit Server…") { onEdit() }
                            .buttonStyle(.borderless)
                        Spacer()
                        if showDeleteConfirmation {
                            Text("Delete \"\(name)\"?")
                                .font(.caption)
                                .fontWeight(.medium)
                            Button("Cancel") { showDeleteConfirmation = false }
                                .controlSize(.small)
                            Button("Delete") { onDelete() }
                                .controlSize(.small)
                                .foregroundStyle(.red)
                        } else {
                            Button(role: .destructive) {
                                showDeleteConfirmation = true
                            } label: {
                                Label("Delete Server", systemImage: "trash")
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.leading, 24)
                .padding(.bottom, 12)
            }

            Divider()
        }
    }

    private var connectionSummary: some View {
        VStack(alignment: .leading, spacing: 3) {
            if let url = server.url {
                Text(url)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            } else if let command = server.command {
                Text(([command] + server.args).joined(separator: " "))
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .truncationMode(.middle)
                    .textSelection(.enabled)
            }
            if server.requestTimeout != nil || server.timeout != nil {
                Text("Timeout: \(server.timeout.map { "\($0) ms connect" } ?? "default") · Request: \(server.requestTimeout.map { "\($0) ms" } ?? "default")")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func toolSection(
        title: String,
        emptyText: String,
        tools: [String],
        fieldPlaceholder: String,
        newTool: Binding<String>,
        onAdd: @escaping () -> Void,
        onRemove: @escaping (String) -> Void,
        removeLabel: String,
        footnote: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)

            if tools.isEmpty {
                Text(emptyText)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(tools, id: \.self) { tool in
                        HStack {
                            Text(tool)
                                .font(.callout.monospaced())
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button(removeLabel) { onRemove(tool) }
                                .buttonStyle(.borderless)
                                .font(.caption)
                        }
                        .padding(.vertical, 2)
                    }
                }
            }

            HStack(spacing: 8) {
                TextField(fieldPlaceholder, text: newTool)
                    .textFieldStyle(.roundedBorder)
                    .font(.callout)
                    .onSubmit(onAdd)
                Button("Add", action: onAdd)
                    .disabled(newTool.wrappedValue.trimmingCharacters(in: .whitespaces).isEmpty)
            }

            Text(footnote)
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Edit target

struct ServerEditTarget: Identifiable {
    let id = UUID()
    let name: String
    let server: McpServer
}