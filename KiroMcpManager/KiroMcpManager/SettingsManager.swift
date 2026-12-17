import AppKit
import Foundation

@Observable
final class SettingsManager {
    private(set) var values: [String: AnyCodableValue] = [:]
    private(set) var errorMessage: String?

    private let settingsFileName = "cli.json"
    private let bookmarkKey = "mcpDirBookmark" // Reuse same bookmark as MCP config

    var hasBookmark: Bool {
        UserDefaults.standard.data(forKey: bookmarkKey) != nil
    }

    init() {}

    /// Creates a manager seeded with in-memory values. Used by tests to exercise
    /// the pure accessors without requiring file-system access.
    init(values: [String: AnyCodableValue]) {
        self.values = values
    }

    private func resolveDirectory() -> URL? {
        guard let data = UserDefaults.standard.data(forKey: bookmarkKey) else { return nil }
        do {
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: data,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            if isStale {
                let newData = try url.bookmarkData(
                    options: .withSecurityScope,
                    includingResourceValuesForKeys: nil,
                    relativeTo: nil
                )
                UserDefaults.standard.set(newData, forKey: bookmarkKey)
            }
            return url
        } catch {
            errorMessage = "Bookmark error: \(error.localizedDescription)"
            return nil
        }
    }

    private func withSettingsURL<T>(_ body: (URL) throws -> T) -> T? {
        guard let dir = resolveDirectory() else { return nil }
        guard dir.startAccessingSecurityScopedResource() else {
            errorMessage = "Could not access folder"
            return nil
        }
        defer { dir.stopAccessingSecurityScopedResource() }
        // cli.json is in ~/.kiro/settings/ (same folder as mcp.json)
        let settingsURL = dir.appendingPathComponent(settingsFileName)
        return try? body(settingsURL)
    }

    func loadSettings() {
        let outcome: Result<[String: AnyCodableValue], Error>? = withSettingsURL { url in
            do {
                guard FileManager.default.fileExists(atPath: url.path) else { return .success([:]) }
                let data = try Data(contentsOf: url)
                let decoded = try JSONDecoder().decode([String: AnyCodableValue].self, from: data)
                return .success(decoded)
            } catch {
                return .failure(error)
            }
        }

        switch outcome {
        case .success(let decoded):
            values = decoded
            errorMessage = nil
        case .failure(let error):
            values = [:]
            errorMessage = "Could not parse \(settingsFileName): \(error.localizedDescription)"
        case .none:
            values = [:]
            // No bookmark / access failure. Preserve any errorMessage set by resolveDirectory.
        }
    }

    func getValue(for key: String) -> AnyCodableValue? {
        values[key]
    }

    func getBool(for key: String) -> Bool? {
        if case .bool(let v) = values[key] { return v }
        return nil
    }

    func getString(for key: String) -> String? {
        if case .string(let v) = values[key] { return v }
        return nil
    }

    func getNumber(for key: String) -> Double? {
        switch values[key] {
        case .int(let v): return Double(v)
        case .double(let v): return v
        default: return nil
        }
    }

    func getStringArray(for key: String) -> [String] {
        guard case .array(let items) = values[key] else { return [] }
        return items.compactMap { if case .string(let s) = $0 { return s } else { return nil } }
    }

    /// Reads a picker value, including the legacy boolean representation of
    /// `chat.showThinking` (true = collapsed, false = off).
    func getPickerValue(for key: String) -> String? {
        if key == "chat.showThinking" {
            switch values[key] {
            case .string(let v): return v
            case .bool(let v): return v ? "collapsed" : "off"
            default: return nil
            }
        }
        return getString(for: key)
    }

    func setValue(_ value: AnyCodableValue, for key: String) {
        let outcome: Result<Void, Error>? = withSettingsURL { url in
            do {
                var current: [String: AnyCodableValue] = [:]
                if FileManager.default.fileExists(atPath: url.path) {
                    let data = try Data(contentsOf: url)
                    current = try JSONDecoder().decode([String: AnyCodableValue].self, from: data)
                }
                current[key] = value

                let encoder = JSONEncoder()
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
                try encoder.encode(current).write(to: url)
                return .success(())
            } catch {
                return .failure(error)
            }
        }

        switch outcome {
        case .success:
            loadSettings()
        case .failure(let error):
            errorMessage = "Failed to update \(settingsFileName): \(error.localizedDescription)"
        case .none:
            break // withSettingsURL has already set errorMessage describing the access failure.
        }
    }

    func setBool(_ value: Bool, for key: String) {
        setValue(.bool(value), for: key)
    }

    /// Sets or clears an optional boolean. `nil` removes the key so the CLI
    /// falls back to its own default (or the active theme).
    func setOptionalBool(_ value: Bool?, for key: String) {
        if let value {
            setBool(value, for: key)
        } else {
            deleteValue(for: key)
        }
    }

    func setString(_ value: String, for key: String) {
        setValue(.string(value), for: key)
    }

    func setNumber(_ value: Int, for key: String) {
        setValue(.int(value), for: key)
    }

    /// Writes an integer-looking value as a JSON integer and a fractional
    /// value as a JSON double. This keeps cli.json clean (70, not 70.0) while
    /// supporting settings such as compaction.autoCompactionThreshold.
    func setDouble(_ value: Double, for key: String) {
        if let intValue = Int(exactly: value) {
            setValue(.int(intValue), for: key)
        } else {
            setValue(.double(value), for: key)
        }
    }

    func setStringArray(_ value: [String], for key: String) {
        setValue(.array(value.map { .string($0) }), for: key)
    }

    func setPickerValue(_ value: String?, for key: String) {
        guard let value, !value.isEmpty else {
            deleteValue(for: key)
            return
        }
        setValue(.string(value), for: key)
    }

    func deleteValue(for key: String) {
        let outcome: Result<Void, Error>? = withSettingsURL { url in
            do {
                guard FileManager.default.fileExists(atPath: url.path) else { return .success(()) }
                let data = try Data(contentsOf: url)
                var current = try JSONDecoder().decode([String: AnyCodableValue].self, from: data)
                current.removeValue(forKey: key)

                let encoder = JSONEncoder()
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
                try encoder.encode(current).write(to: url)
                return .success(())
            } catch {
                return .failure(error)
            }
        }

        switch outcome {
        case .success:
            loadSettings()
        case .failure(let error):
            errorMessage = "Failed to update \(settingsFileName): \(error.localizedDescription)"
        case .none:
            break // withSettingsURL has already set errorMessage describing the access failure.
        }
    }

    // MARK: - Raw JSON values

    private func prettyJSON(_ value: AnyCodableValue) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        guard let data = try? encoder.encode(value),
              let text = String(data: data, encoding: .utf8) else {
            return ""
        }
        return text
    }

    func getJSONString(for key: String) -> String {
        guard let value = values[key] else { return "" }
        return prettyJSON(value)
    }

    /// Parses and saves any JSON value. Returns nil on success, or a
    /// human-readable error string for the editor to display.
    @discardableResult
    func setJSONString(_ text: String, for key: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            deleteValue(for: key)
            return nil
        }
        do {
            let value = try JSONDecoder().decode(AnyCodableValue.self, from: Data(trimmed.utf8))
            setValue(value, for: key)
            return nil
        } catch {
            return "Invalid JSON: \(error.localizedDescription)"
        }
    }

    // MARK: - Model Defaults

    /// Legacy accessor retained for compatibility: reads the old flat
    /// `{ "model": { "effort": "high" } }` shape.
    func getModelDefaults(for key: String) -> [String: String] {
        guard case .object(let obj) = values[key] else { return [:] }
        var result: [String: String] = [:]
        for (model, value) in obj {
            if case .object(let inner) = value,
               case .string(let effort) = inner["effort"] {
                result[model] = effort
            }
        }
        return result
    }

    /// Legacy setter retained for compatibility with the original shape.
    func setModelDefaults(_ defaults: [String: String], for key: String) {
        var obj: [String: AnyCodableValue] = [:]
        for (model, effort) in defaults {
            obj[model] = .object(["effort": .string(effort)])
        }
        if obj.isEmpty {
            deleteValue(for: key)
        } else {
            setValue(.object(obj), for: key)
        }
    }

    enum ModelEffortLocation {
        case outputConfig // Claude: { "output_config": { "effort": ... } }
        case reasoning    // GPT: { "reasoning": { "effort": ... } }
        case legacy       // Original app shape: { "effort": ... }
    }

    struct ModelOverride {
        let model: String
        let effort: String?
        let location: ModelEffortLocation
    }

    private func modelOverridesObject() -> [String: AnyCodableValue] {
        guard case .object(let obj) = values["chat.modelDefaults"] else { return [:] }
        return obj
    }

    private func writeModelOverrides(_ obj: [String: AnyCodableValue]) {
        if obj.isEmpty {
            deleteValue(for: "chat.modelDefaults")
        } else {
            setValue(.object(obj), for: "chat.modelDefaults")
        }
    }

    private func object(_ value: AnyCodableValue?) -> [String: AnyCodableValue] {
        if case .object(let obj) = value { return obj }
        return [:]
    }

    private func string(_ value: AnyCodableValue?) -> String? {
        if case .string(let text) = value { return text }
        return nil
    }

    private func effortLocation(in model: [String: AnyCodableValue], modelID: String) -> ModelEffortLocation {
        if string(object(model["output_config"])["effort"]) != nil {
            return .outputConfig
        }
        if string(object(model["reasoning"])["effort"]) != nil {
            return .reasoning
        }
        if string(model["effort"]) != nil {
            return .legacy
        }
        return modelID.lowercased().contains("gpt") ? .reasoning : .outputConfig
    }

    func modelOverrides() -> [ModelOverride] {
        modelOverridesObject().keys.sorted().map { model in
            let body = object(modelOverridesObject()[model])
            let location = effortLocation(in: body, modelID: model)
            let effort: String?
            switch location {
            case .outputConfig:
                effort = string(object(body["output_config"])["effort"])
            case .reasoning:
                effort = string(object(body["reasoning"])["effort"])
            case .legacy:
                effort = string(body["effort"])
            }
            return ModelOverride(model: model, effort: effort, location: location)
        }
    }

    func setModelEffort(model: String, effort: String?) {
        var all = modelOverridesObject()
        var body = object(all[model])
        let location = effortLocation(in: body, modelID: model)

        switch location {
        case .outputConfig:
            var nested = object(body["output_config"])
            if let effort {
                nested["effort"] = .string(effort)
            } else {
                nested.removeValue(forKey: "effort")
            }
            if nested.isEmpty {
                body.removeValue(forKey: "output_config")
            } else {
                body["output_config"] = .object(nested)
            }
        case .reasoning:
            var nested = object(body["reasoning"])
            if let effort {
                nested["effort"] = .string(effort)
            } else {
                nested.removeValue(forKey: "effort")
            }
            if nested.isEmpty {
                body.removeValue(forKey: "reasoning")
            } else {
                body["reasoning"] = .object(nested)
            }
        case .legacy:
            if let effort {
                body["effort"] = .string(effort)
            } else {
                body.removeValue(forKey: "effort")
            }
        }

        if body.isEmpty {
            all.removeValue(forKey: model)
        } else {
            all[model] = .object(body)
        }
        writeModelOverrides(all)
    }

    func addModelOverride(model: String) {
        let trimmed = model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var all = modelOverridesObject()
        guard all[trimmed] == nil else { return }
        all[trimmed] = .object([:])
        writeModelOverrides(all)
    }

    func removeModelOverride(model: String) {
        var all = modelOverridesObject()
        all.removeValue(forKey: model)
        writeModelOverrides(all)
    }

    func modelOverrideJSON(for model: String) -> String {
        guard let value = modelOverridesObject()[model] else { return "{}" }
        return prettyJSON(value)
    }

    /// Replaces a single model's override object. Returns nil on success or an
    /// error string for the editor.
    func setModelOverrideJSON(_ text: String, for model: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            removeModelOverride(model: model)
            return nil
        }
        do {
            let value = try JSONDecoder().decode(AnyCodableValue.self, from: Data(trimmed.utf8))
            guard case .object = value else {
                return "The model override must be a JSON object."
            }
            var all = modelOverridesObject()
            all[model] = value
            writeModelOverrides(all)
            return nil
        } catch {
            return "Invalid JSON: \(error.localizedDescription)"
        }
    }

    // MARK: - Spinner verbs

    func getSpinnerVerbs() -> (mode: String, verbs: [String]) {
        guard case .object(let obj) = values["chat.spinnerVerbs"] else {
            return ("append", [])
        }
        let mode = string(obj["mode"]) ?? "append"
        var verbs: [String] = []
        if case .array(let items) = obj["verbs"] {
            verbs = items.compactMap { string($0) }
        }
        return (mode, verbs)
    }

    func setSpinnerVerbs(mode: String, verbs: [String]) {
        if verbs.isEmpty {
            deleteValue(for: "chat.spinnerVerbs")
            return
        }
        setValue(.object([
            "mode": .string(mode),
            "verbs": .array(verbs.map { .string($0) }),
        ]), for: "chat.spinnerVerbs")
    }

    func openInEditor() {
        withSettingsURL { url in
            NSWorkspace.shared.open(url)
        }
    }
}