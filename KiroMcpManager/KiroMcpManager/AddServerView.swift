import SwiftUI

struct AddServerView: View {
    @Bindable var manager: MCPConfigManager
    var editing: ServerEditTarget?
    var onDismiss: () -> Void

    @State private var mode = 0 // 0 = Manual, 1 = Quick Add
    @State private var serverType = 0 // 0 = stdio, 1 = HTTP
    @State private var serverName = ""

    // Manual stdio fields
    @State private var command = ""
    @State private var argValues: [String] = [""]
    @State private var envPairs: [(key: String, value: String)] = [("", "")]

    // Manual HTTP fields
    @State private var url = ""
    @State private var headerPairs: [(key: String, value: String)] = [("", "")]

    // Shared options
    @State private var requestTimeout = ""
    @State private var connectTimeout = ""
    @State private var autoApproveString = ""

    // OAuth (remote)
    @State private var showOAuth = false
    @State private var oauthClientID = ""
    @State private var oauthIssuer = ""
    @State private var oauthRedirectURI = ""
    @State private var oauthClientMetadataURL = ""
    @State private var oauthScopesString = ""
    @State private var oauthMode = ""

    // Quick Add
    @State private var selectedPreset: QuickAddPreset?
    @State private var presetInputs: [String: String] = [:]

    // Validation
    @State private var validationError: String?
    @State private var didLoadEditing = false

    private var isEditing: Bool { editing != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(isEditing ? "Edit Server" : "Add Server")
                .font(.headline)
                .padding(.bottom, 2)

            if !isEditing {
                Picker("", selection: $mode) {
                    Text("Manual").tag(0)
                    Text("Quick Add").tag(1)
                }
                .pickerStyle(.segmented)
            }

            Divider()

            // Only the form fields scroll; the header, validation message,
            // and action buttons stay pinned so the buttons remain reachable.
            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 12) {
                    if mode == 0 || isEditing {
                        manualModeView
                    } else {
                        quickAddModeView
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 2)
            }
            .frame(minHeight: 80, maxHeight: 430)

            if let error = validationError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            HStack {
                Spacer()
                Button("Cancel") {
                    onDismiss()
                }
                .keyboardShortcut(.cancelAction)
                Button(isEditing ? "Save Changes" : "Add Server") {
                    addServer()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(16)
        .onAppear(perform: loadEditingIfNeeded)
    }

    // MARK: - Manual Mode

    private var manualModeView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Type", selection: $serverType) {
                Text("stdio").tag(0)
                Text("HTTP").tag(1)
            }
            .pickerStyle(.segmented)

            LabeledTextField(label: "Server Name", text: $serverName, placeholder: "my-server")

            if serverType == 0 {
                stdioFieldsView
            } else {
                httpFieldsView
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Permissions & Timeouts")
                    .font(.callout)
                    .foregroundStyle(.secondary)

                LabeledTextField(
                    label: "Auto-Approve Tools (comma-separated)",
                    text: $autoApproveString,
                    placeholder: "tool_one, tool_two, *"
                )

                HStack(spacing: 10) {
                    LabeledTextField(
                        label: "Connect Timeout (ms)",
                        text: $connectTimeout,
                        placeholder: "default"
                    )
                    LabeledTextField(
                        label: "Request Timeout (ms)",
                        text: $requestTimeout,
                        placeholder: "default"
                    )
                }

                Text("Connect timeout limits server startup. Request timeout limits each tool call; 0 means no limit. Both are optional.")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var stdioFieldsView: some View {
        VStack(alignment: .leading, spacing: 10) {
            LabeledTextField(label: "Command", text: $command, placeholder: "node")

            Text("Arguments")
                .font(.callout)
                .foregroundStyle(.secondary)
            Text("One argument per row, so commas and spaces inside an argument are preserved.")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .fixedSize(horizontal: false, vertical: true)
            StringListEditor(items: $argValues, placeholder: "argument")

            Text("Environment Variables")
                .font(.callout)
                .foregroundStyle(.secondary)
            Text("Use ${VARIABLE_NAME} to reference an environment variable. Kiro asks for approval before expanding unapproved variables.")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .fixedSize(horizontal: false, vertical: true)
            KeyValueEditor(pairs: $envPairs, keyPlaceholder: "KEY", valuePlaceholder: "value")
        }
    }

    private var httpFieldsView: some View {
        VStack(alignment: .leading, spacing: 10) {
            LabeledTextField(label: "URL", text: $url, placeholder: "https://example.com/mcp")

            Text("Headers")
                .font(.callout)
                .foregroundStyle(.secondary)
            KeyValueEditor(pairs: $headerPairs, keyPlaceholder: "Header", valuePlaceholder: "value")

            Text("Environment Variables")
                .font(.callout)
                .foregroundStyle(.secondary)
            KeyValueEditor(pairs: $envPairs, keyPlaceholder: "KEY", valuePlaceholder: "value")

            DisclosureGroup(isExpanded: $showOAuth) {
                VStack(alignment: .leading, spacing: 10) {
                    LabeledTextField(label: "Client ID", text: $oauthClientID, placeholder: "pre-registered OAuth client ID")
                    LabeledTextField(label: "Issuer", text: $oauthIssuer, placeholder: "https://auth.example.com")
                    LabeledTextField(label: "Redirect URI", text: $oauthRedirectURI, placeholder: "http://localhost:7778/oauth/callback")
                    LabeledTextField(label: "Client Metadata URL", text: $oauthClientMetadataURL, placeholder: "https://example.com/client.json")
                    LabeledTextField(label: "OAuth Scopes (comma-separated)", text: $oauthScopesString, placeholder: "openid, email")

                    Picker("Sign-in Mode", selection: $oauthMode) {
                        Text("Default (browser)").tag("")
                        Text("Browser").tag("browser")
                        Text("Auto").tag("auto")
                        Text("Enterprise").tag("enterprise")
                        Text("Client credentials").tag("client-credentials")
                    }
                    .font(.callout)

                    Text("Most servers use dynamic client registration and need no OAuth fields. Client secrets are stored by Kiro, not in mcp.json.")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 6)
            } label: {
                Text("OAuth (optional)")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Quick Add Mode

    private var quickAddModeView: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(quickAddPresets) { preset in
                Button(action: { selectPreset(preset) }) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(preset.name)
                                .fontWeight(.medium)
                            Text(preset.description)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if selectedPreset?.id == preset.id {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.blue)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.vertical, 4)
            }

            if let preset = selectedPreset {
                Divider()
                ForEach(preset.requiredFields) { field in
                    LabeledTextField(
                        label: field.isOptional ? "\(field.label) (optional)" : field.label,
                        text: presetInputBinding(for: field.key),
                        placeholder: field.placeholder
                    )
                }
            }
        }
    }

    // MARK: - Editing

    private func loadEditingIfNeeded() {
        guard !didLoadEditing else { return }
        didLoadEditing = true
        guard let editing else { return }

        serverName = editing.name
        let server = editing.server
        serverType = server.isRemote ? 1 : 0
        command = server.command ?? ""
        argValues = server.args.isEmpty ? [""] : server.args
        envPairs = Self.pairs(from: server.env)
        url = server.url ?? ""
        headerPairs = Self.pairs(from: server.headers)
        requestTimeout = server.requestTimeout.map(String.init) ?? ""
        connectTimeout = server.timeout.map(String.init) ?? ""
        autoApproveString = server.autoApprove.joined(separator: ", ")
        oauthScopesString = server.oauthScopes.joined(separator: ", ")

        if let oauth = server.oauth {
            oauthClientID = Self.stringValue(oauth["clientId"])
            oauthIssuer = Self.stringValue(oauth["issuer"])
            oauthRedirectURI = Self.stringValue(oauth["redirectUri"])
            oauthClientMetadataURL = Self.stringValue(oauth["clientMetadataUrl"])
            oauthMode = Self.stringValue(oauth["mode"])
            showOAuth = true
        }
    }

    private static func pairs(from dictionary: [String: String]) -> [(key: String, value: String)] {
        let sorted = dictionary.sorted { $0.key.localizedCaseInsensitiveCompare($1.key) == .orderedAscending }
        if sorted.isEmpty { return [("", "")] }
        return sorted.map { (key: $0.key, value: $0.value) }
    }

    private static func stringValue(_ value: AnyCodableValue?) -> String {
        if case .string(let text) = value { return text }
        return ""
    }

    // MARK: - Actions

    private func selectPreset(_ preset: QuickAddPreset) {
        selectedPreset = preset
        presetInputs = [:]
        for field in preset.requiredFields {
            presetInputs[field.key] = field.defaultValue
        }
    }

    private func presetInputBinding(for key: String) -> Binding<String> {
        Binding(
            get: { presetInputs[key] ?? "" },
            set: { presetInputs[key] = $0 }
        )
    }

    private func addServer() {
        validationError = nil

        if isEditing {
            saveManualServer()
        } else if mode == 0 {
            addManualServer()
        } else {
            addPresetServer()
        }
    }

    private func validatedName() -> String? {
        let trimmedName = serverName.trimmingCharacters(in: .whitespaces)
        guard !trimmedName.isEmpty else {
            validationError = "Server name is required."
            return nil
        }
        let originalName = editing?.name
        if trimmedName != originalName, manager.serverExists(name: trimmedName) {
            validationError = "A server named \"\(trimmedName)\" already exists."
            return nil
        }
        return trimmedName
    }

    private func addManualServer() {
        guard let trimmedName = validatedName() else { return }
        guard let server = buildManualServer() else { return }
        manager.addServer(name: trimmedName, server: server)
        onDismiss()
    }

    private func saveManualServer() {
        guard let editing, let trimmedName = validatedName() else { return }
        guard let server = buildManualServer() else { return }
        manager.updateServer(originalName: editing.name, name: trimmedName, server: server)
        onDismiss()
    }

    private func buildManualServer() -> McpServer? {
        var fields = editing?.server.fields ?? [:]

        if serverType == 0 {
            let trimmedCommand = command.trimmingCharacters(in: .whitespaces)
            guard !trimmedCommand.isEmpty else {
                validationError = "Command is required for stdio servers."
                return nil
            }

            fields["command"] = .string(trimmedCommand)

            let args = Self.normalizedArguments(argValues)
            if args.isEmpty {
                fields.removeValue(forKey: "args")
            } else {
                fields["args"] = .array(args.map { .string($0) })
            }

            let env = Self.buildDictionary(from: envPairs)
            if env.isEmpty {
                fields.removeValue(forKey: "env")
            } else {
                fields["env"] = .object(env.mapValues { .string($0) })
            }

            fields.removeValue(forKey: "url")
            fields.removeValue(forKey: "headers")
            fields.removeValue(forKey: "oauth")
            fields.removeValue(forKey: "oauthScopes")
            if fields["type"] != nil { fields["type"] = .string("stdio") }
        } else {
            let trimmedURL = url.trimmingCharacters(in: .whitespaces)
            guard !trimmedURL.isEmpty else {
                validationError = "URL is required for HTTP servers."
                return nil
            }

            fields["url"] = .string(trimmedURL)

            let headers = Self.buildDictionary(from: headerPairs)
            if headers.isEmpty {
                fields.removeValue(forKey: "headers")
            } else {
                fields["headers"] = .object(headers.mapValues { .string($0) })
            }

            let env = Self.buildDictionary(from: envPairs)
            if env.isEmpty {
                fields.removeValue(forKey: "env")
            } else {
                fields["env"] = .object(env.mapValues { .string($0) })
            }

            fields.removeValue(forKey: "command")
            fields.removeValue(forKey: "args")
            if fields["type"] != nil { fields["type"] = .string("http") }

            applyOAuth(to: &fields)
        }

        // Shared options. Non-empty invalid values are rejected rather than
        // being treated as a reset, which would silently drop a timeout.
        let requestText = requestTimeout.trimmingCharacters(in: .whitespaces)
        let connectText = connectTimeout.trimmingCharacters(in: .whitespaces)
        if !requestText.isEmpty && Self.parseTimeout(requestText) == nil {
            validationError = "Request Timeout must be a non-negative whole number of milliseconds."
            return nil
        }
        if !connectText.isEmpty && Self.parseTimeout(connectText) == nil {
            validationError = "Connect Timeout must be a non-negative whole number of milliseconds."
            return nil
        }

        if let value = Self.parseTimeout(requestText) {
            fields["requestTimeout"] = .int(value)
        } else {
            fields.removeValue(forKey: "requestTimeout")
        }

        // `timeout` is the current spelling and wins over the legacy alias.
        // Remove both when clearing so the effective value cannot linger.
        fields.removeValue(forKey: "timeoutMs")
        if let value = Self.parseTimeout(connectText) {
            fields["timeout"] = .int(value)
        } else {
            fields.removeValue(forKey: "timeout")
        }

        let autoApprove = splitList(autoApproveString)
        if autoApprove.isEmpty {
            fields.removeValue(forKey: "autoApprove")
        } else {
            fields["autoApprove"] = .array(autoApprove.map { .string($0) })
        }

        if editing == nil {
            fields["disabled"] = .bool(false)
        }

        return McpServer(fields: fields)
    }

    private func applyOAuth(to fields: inout [String: AnyCodableValue]) {
        var oauth: [String: AnyCodableValue]
        if case .object(let existing) = fields["oauth"] {
            oauth = existing
        } else {
            oauth = [:]
        }

        setOAuthValue(&oauth, key: "clientId", value: oauthClientID)
        setOAuthValue(&oauth, key: "issuer", value: oauthIssuer)
        setOAuthValue(&oauth, key: "redirectUri", value: oauthRedirectURI)
        setOAuthValue(&oauth, key: "clientMetadataUrl", value: oauthClientMetadataURL)
        setOAuthValue(&oauth, key: "mode", value: oauthMode)

        if oauth.isEmpty {
            fields.removeValue(forKey: "oauth")
        } else {
            fields["oauth"] = .object(oauth)
        }

        let scopes = splitList(oauthScopesString)
        if scopes.isEmpty {
            fields.removeValue(forKey: "oauthScopes")
        } else {
            fields["oauthScopes"] = .array(scopes.map { .string($0) })
        }
    }

    private func setOAuthValue(_ oauth: inout [String: AnyCodableValue], key: String, value: String) {
        let trimmed = value.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty {
            oauth.removeValue(forKey: key)
        } else {
            oauth[key] = .string(trimmed)
        }
    }

    private func addPresetServer() {
        guard let preset = selectedPreset else {
            validationError = "Please select a preset."
            return
        }

        for field in preset.requiredFields {
            if field.isOptional { continue }
            let value = (presetInputs[field.key] ?? "").trimmingCharacters(in: .whitespaces)
            if value.isEmpty {
                validationError = "\(field.label) is required."
                return
            }
        }

        guard let trimmedName = validatedName() else { return }
        let server = preset.buildServer(presetInputs)
        manager.addServer(name: trimmedName, server: server)
        onDismiss()
    }

    static func normalizedArguments(_ values: [String]) -> [String] {
        // Only empty rows are discarded. Whitespace and commas are valid
        // argument content and must survive an edit round trip.
        values.filter { !$0.isEmpty }
    }

    static func parseTimeout(_ text: String) -> Int? {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, let value = Int(trimmed), value >= 0 else { return nil }
        return value
    }

    private func splitList(_ text: String) -> [String] {
        text
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    static func buildDictionary(from pairs: [(key: String, value: String)]) -> [String: String] {
        var result: [String: String] = [:]
        for pair in pairs {
            let key = pair.key.trimmingCharacters(in: .whitespaces)
            // Values are data: preserve intentional leading/trailing spaces.
            if !key.isEmpty {
                result[key] = pair.value
            }
        }
        return result
    }
}

// MARK: - Reusable Components

private struct LabeledTextField: View {
    let label: String
    @Binding var text: String
    let placeholder: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.callout)
                .foregroundStyle(.secondary)
            TextField(placeholder, text: $text)
                .textFieldStyle(.roundedBorder)
                .font(.callout)
        }
    }
}

struct KeyValueEditor: View {
    @Binding var pairs: [(key: String, value: String)]
    let keyPlaceholder: String
    let valuePlaceholder: String

    var body: some View {
        VStack(spacing: 6) {
            ForEach(pairs.indices, id: \.self) { index in
                HStack(spacing: 6) {
                    TextField(keyPlaceholder, text: Binding(
                        get: { pairs[index].key },
                        set: { pairs[index].key = $0 }
                    ))
                    .textFieldStyle(.roundedBorder)
                    .font(.callout)

                    TextField(valuePlaceholder, text: Binding(
                        get: { pairs[index].value },
                        set: { pairs[index].value = $0 }
                    ))
                    .textFieldStyle(.roundedBorder)
                    .font(.callout)

                    Button(action: { removePair(at: index) }) {
                        Image(systemName: "minus.circle")
                            .foregroundStyle(.red.opacity(0.7))
                    }
                    .buttonStyle(.borderless)
                    .disabled(pairs.count <= 1)
                }
            }

            HStack {
                Button(action: addPair) {
                    Label("Add", systemImage: "plus.circle")
                        .font(.callout)
                }
                .buttonStyle(.borderless)
                Spacer()
            }
        }
    }

    private func addPair() {
        pairs.append(("", ""))
    }

    private func removePair(at index: Int) {
        guard pairs.count > 1 else { return }
        pairs.remove(at: index)
    }
}
struct StringListEditor: View {
    @Binding var items: [String]
    let placeholder: String

    var body: some View {
        VStack(spacing: 6) {
            ForEach(items.indices, id: \.self) { index in
                HStack(spacing: 6) {
                    TextField(placeholder, text: Binding(
                        get: { items[index] },
                        set: { items[index] = $0 }
                    ))
                    .textFieldStyle(.roundedBorder)
                    .font(.callout)

                    Button(action: { removeItem(at: index) }) {
                        Image(systemName: "minus.circle")
                            .foregroundStyle(.red.opacity(0.7))
                    }
                    .buttonStyle(.borderless)
                    .disabled(items.count <= 1)
                }
            }

            HStack {
                Button(action: { items.append("") }) {
                    Label("Add", systemImage: "plus.circle")
                        .font(.callout)
                }
                .buttonStyle(.borderless)
                Spacer()
            }
        }
    }

    private func removeItem(at index: Int) {
        guard items.count > 1 else { return }
        items.remove(at: index)
    }
}
