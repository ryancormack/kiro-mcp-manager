import Foundation

// MARK: - AnyCodableValue

/// A type-erased Codable value that preserves any JSON structure during round-trip encoding.
enum AnyCodableValue: Codable, Sendable, Equatable {
    case string(String)
    case int(Int)
    case double(Double)
    case bool(Bool)
    case array([AnyCodableValue])
    case object([String: AnyCodableValue])
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let v = try? container.decode(Bool.self) {
            self = .bool(v)
        } else if let v = try? container.decode(Int.self) {
            self = .int(v)
        } else if let v = try? container.decode(Double.self) {
            self = .double(v)
        } else if let v = try? container.decode(String.self) {
            self = .string(v)
        } else if let v = try? container.decode([AnyCodableValue].self) {
            self = .array(v)
        } else if let v = try? container.decode([String: AnyCodableValue].self) {
            self = .object(v)
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported JSON value")
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let v): try container.encode(v)
        case .int(let v): try container.encode(v)
        case .double(let v): try container.encode(v)
        case .bool(let v): try container.encode(v)
        case .array(let v): try container.encode(v)
        case .object(let v): try container.encode(v)
        case .null: try container.encodeNil()
        }
    }
}

// MARK: - McpServer

/// Represents a single MCP server entry, preserving all fields for round-trip fidelity.
struct McpServer: Codable, Sendable {
    var fields: [String: AnyCodableValue]

    init(fields: [String: AnyCodableValue]) {
        self.fields = fields
    }

    init(from decoder: Decoder) throws {
        fields = try [String: AnyCodableValue](from: decoder)
    }

    func encode(to encoder: Encoder) throws {
        try fields.encode(to: encoder)
    }

    var isDisabled: Bool {
        if case .bool(let v) = fields["disabled"] { return v }
        return false
    }

    mutating func setDisabled(_ value: Bool) {
        fields["disabled"] = .bool(value)
    }

    var isLocal: Bool { fields["command"] != nil }
    var isRemote: Bool { fields["url"] != nil }

    var serverType: String { isRemote ? "Remote" : "Local" }

    var command: String? {
        if case .string(let v) = fields["command"] { return v }
        return nil
    }

    var args: [String] { stringArray(forKey: "args") }

    var url: String? {
        if case .string(let v) = fields["url"] { return v }
        return nil
    }

    var env: [String: String] { stringMap(forKey: "env") }
    var headers: [String: String] { stringMap(forKey: "headers") }

    var disabledTools: [String] { stringArray(forKey: "disabledTools") }

    mutating func setDisabledTools(_ tools: [String]) {
        if tools.isEmpty {
            fields.removeValue(forKey: "disabledTools")
        } else {
            fields["disabledTools"] = .array(tools.map { .string($0) })
        }
    }

    func isToolDisabled(_ tool: String) -> Bool {
        disabledTools.contains(tool)
    }

    /// Tool names Kiro may run without prompting. `"*"` auto-approves all tools.
    var autoApprove: [String] { stringArray(forKey: "autoApprove") }

    mutating func setAutoApprove(_ tools: [String]) {
        if tools.isEmpty {
            fields.removeValue(forKey: "autoApprove")
        } else {
            fields["autoApprove"] = .array(tools.map { .string($0) })
        }
    }

    /// Per-tool-call limit in milliseconds (Kiro CLI 3.12+).
    var requestTimeout: Int? {
        if case .int(let v) = fields["requestTimeout"] { return v }
        return nil
    }

    mutating func setRequestTimeout(_ value: Int?) {
        if let value {
            fields["requestTimeout"] = .int(value)
        } else {
            fields.removeValue(forKey: "requestTimeout")
        }
    }

    /// Connection timeout in milliseconds. `timeout` wins over `timeoutMs`.
    var timeout: Int? {
        if case .int(let v) = fields["timeout"] { return v }
        if case .int(let v) = fields["timeoutMs"] { return v }
        return nil
    }

    /// The legacy spelling, read only when `timeout` is absent.
    var timeoutMs: Int? {
        if case .int(let v) = fields["timeoutMs"] { return v }
        return nil
    }

    /// Top-level OAuth scopes. V3 (3.4+) prefers these over oauth.oauthScopes.
    var oauthScopes: [String] { stringArray(forKey: "oauthScopes") }

    var oauth: [String: AnyCodableValue]? {
        if case .object(let v) = fields["oauth"] { return v }
        return nil
    }

    private func stringArray(forKey key: String) -> [String] {
        guard case .array(let arr) = fields[key] else { return [] }
        return arr.compactMap { if case .string(let s) = $0 { return s } else { return nil } }
    }

    private func stringMap(forKey key: String) -> [String: String] {
        guard case .object(let obj) = fields[key] else { return [:] }
        var result: [String: String] = [:]
        for (name, value) in obj {
            if case .string(let text) = value { result[name] = text }
        }
        return result
    }
}

// MARK: - McpConfig

/// Top-level config. Keeps every top-level key (for example `identityProvider`)
/// so a save never drops configuration the app does not model.
struct McpConfig: Codable, Sendable {
    var fields: [String: AnyCodableValue]

    init(mcpServers: [String: McpServer]) {
        self.fields = ["mcpServers": Self.encodeServers(mcpServers)]
    }

    init(fields: [String: AnyCodableValue]) {
        self.fields = fields
    }

    init(from decoder: Decoder) throws {
        fields = try [String: AnyCodableValue](from: decoder)
    }

    func encode(to encoder: Encoder) throws {
        try fields.encode(to: encoder)
    }

    var mcpServers: [String: McpServer] {
        get {
            guard case .object(let obj) = fields["mcpServers"] else { return [:] }
            var result: [String: McpServer] = [:]
            for (name, value) in obj {
                if case .object(let serverFields) = value {
                    result[name] = McpServer(fields: serverFields)
                }
            }
            return result
        }
        set {
            fields["mcpServers"] = Self.encodeServers(newValue)
        }
    }

    private static func encodeServers(_ servers: [String: McpServer]) -> AnyCodableValue {
        var obj: [String: AnyCodableValue] = [:]
        for (name, server) in servers {
            obj[name] = .object(server.fields)
        }
        return .object(obj)
    }
}