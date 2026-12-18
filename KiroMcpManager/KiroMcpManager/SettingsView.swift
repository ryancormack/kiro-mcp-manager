import SwiftUI

struct SettingsSection: View {
    @Bindable var manager: SettingsManager

    @State private var searchText = ""
    @State private var selectedCategory = settingCategories.first ?? "General"
    @State private var showModifiedOnly = false

    private var isFiltering: Bool {
        !searchText.trimmingCharacters(in: .whitespaces).isEmpty || showModifiedOnly
    }

    private var filteredSettings: [SettingDefinition] {
        let query = searchText.trimmingCharacters(in: .whitespaces).lowercased()
        return knownSettings.filter { setting in
            if showModifiedOnly && manager.getValue(for: setting.key) == nil {
                return false
            }
            guard !query.isEmpty else { return true }
            return setting.label.lowercased().contains(query)
                || setting.key.lowercased().contains(query)
                || setting.hint.lowercased().contains(query)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            filterBar
            Divider()

            if let error = manager.errorMessage {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                Divider()
            }

            if isFiltering {
                filteredResults
            } else {
                categoryBrowser
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: Filter bar

    private var filterBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Search settings", text: $searchText)
                .textFieldStyle(.plain)
                .font(.callout)
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
            }

            Divider().frame(height: 16)

            Toggle(isOn: $showModifiedOnly) {
                Text("Modified")
                    .font(.caption)
            }
            .toggleStyle(.checkbox)
            .help("Show only settings that are explicitly set in cli.json")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    // MARK: Category browser

    private var categoryBrowser: some View {
        HStack(alignment: .top, spacing: 0) {
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: 2) {
                    ForEach(settingCategories, id: \.self) { category in
                        CategoryButton(
                            info: settingCategoryInfo[category]
                                ?? SettingCategoryInfo(name: category, icon: "gearshape", subtitle: ""),
                            isSelected: selectedCategory == category,
                            modifiedCount: modifiedCount(in: category),
                            action: { selectedCategory = category }
                        )
                    }
                }
                .padding(8)
            }
            .frame(width: 184)
            .background(Color(nsColor: .controlBackgroundColor).opacity(0.45))

            Divider()

            VStack(alignment: .leading, spacing: 0) {
                let info = settingCategoryInfo[selectedCategory]
                    ?? SettingCategoryInfo(name: selectedCategory, icon: "gearshape", subtitle: "")
                VStack(alignment: .leading, spacing: 3) {
                    Text(info.name)
                        .font(.headline)
                    Text(info.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 14)
                .padding(.top, 12)
                .padding(.bottom, 10)

                Divider()

                ScrollView(.vertical, showsIndicators: true) {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(settings(in: selectedCategory)) { setting in
                            SettingRow(setting: setting, manager: manager)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(maxHeight: .infinity)
    }

    private func modifiedCount(in category: String) -> Int {
        settings(in: category).filter { manager.getValue(for: $0.key) != nil }.count
    }

    // MARK: Filtered results

    private var filteredResults: some View {
        ScrollView(.vertical, showsIndicators: true) {
            LazyVStack(alignment: .leading, spacing: 0) {
                if filteredSettings.isEmpty {
                    VStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                        Text(showModifiedOnly && searchText.isEmpty
                             ? "No settings are explicitly set"
                             : "No settings match your search")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                } else {
                    ForEach(filteredSettings) { setting in
                        SettingRow(setting: setting, manager: manager, showCategory: true)
                    }
                }
            }
            .padding(.vertical, 2)
        }
        .frame(maxHeight: .infinity)
    }
}

// MARK: - Category button

private struct CategoryButton: View {
    let info: SettingCategoryInfo
    let isSelected: Bool
    let modifiedCount: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: info.icon)
                    .font(.callout)
                    .frame(width: 18)
                    .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
                Text(info.name)
                    .font(.callout)
                    .fontWeight(isSelected ? .semibold : .regular)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if modifiedCount > 0 {
                    Text("\(modifiedCount)")
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Capsule().fill(Color.secondary.opacity(0.15)))
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .contentShape(Rectangle())
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isSelected ? Color.accentColor.opacity(0.14) : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Setting row

private struct SettingRow: View {
    let setting: SettingDefinition
    @Bindable var manager: SettingsManager
    var showCategory: Bool = false

    @State private var isHovering = false

    private var isModified: Bool {
        manager.getValue(for: setting.key) != nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if showCategory {
                Text(setting.category.uppercased())
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundStyle(.tertiary)
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(setting.label)
                            .font(.callout)
                            .fontWeight(.medium)
                        if setting.globalOnly {
                            Badge(text: "Global")
                        }
                        ForEach(setting.badges, id: \.self) { badge in
                            Badge(text: badge)
                        }
                        if isModified {
                            Circle()
                                .fill(Color.orange)
                                .frame(width: 6, height: 6)
                                .help("This setting overrides the CLI default")
                        }
                    }
                    Text(setting.key)
                        .font(.caption2.monospaced())
                        .foregroundStyle(.tertiary)
                        .textSelection(.enabled)
                }

                Spacer(minLength: 8)

                HStack(spacing: 6) {
                    if isModified {
                        ClearSettingButton(key: setting.key, manager: manager)
                    }
                    trailingControl
                }
            }

            Text(setting.hint)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            expandedControl
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(isHovering ? Color.primary.opacity(0.035) : Color.clear)
        .overlay(alignment: .bottom) { Divider() }
        .onHover { isHovering = $0 }
    }

    @ViewBuilder
    private var trailingControl: some View {
        switch setting.type {
        case .bool:
            BoolSettingControl(setting: setting, manager: manager)
        case .optionalBool:
            OptionalBoolSettingControl(setting: setting, manager: manager)
        case .picker:
            PickerSettingControl(setting: setting, manager: manager)
        case .string:
            StringSettingControl(setting: setting, manager: manager)
        case .number:
            NumberSettingControl(setting: setting, manager: manager)
        case .stringArray, .modelDefaults, .spinnerVerbs, .json:
            EmptyView()
        }
    }

    @ViewBuilder
    private var expandedControl: some View {
        switch setting.type {
        case .stringArray:
            ArraySettingControl(key: setting.key, presets: setting.presets, manager: manager)
        case .modelDefaults:
            ModelDefaultsControl(key: setting.key, manager: manager)
        case .spinnerVerbs:
            SpinnerVerbsControl(manager: manager)
        case .json:
            RawJSONEditor(manager: manager, key: setting.key)
        case .bool, .optionalBool, .string, .number, .picker:
            EmptyView()
        }
    }
}

private struct Badge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption2)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .background(Capsule().fill(Color.secondary.opacity(0.14)))
    }
}

private struct ClearSettingButton: View {
    let key: String
    @Bindable var manager: SettingsManager

    var body: some View {
        Button {
            manager.deleteValue(for: key)
        } label: {
            Image(systemName: "arrow.uturn.backward.circle")
                .foregroundStyle(.secondary)
        }
        .buttonStyle(.borderless)
        .help("Reset to default (remove from cli.json)")
    }
}

// MARK: - Boolean controls

private struct BoolSettingControl: View {
    let setting: SettingDefinition
    @Bindable var manager: SettingsManager

    var body: some View {
        VStack(alignment: .trailing, spacing: 2) {
            Toggle("", isOn: Binding(
                get: { manager.getBool(for: setting.key) ?? setting.defaultBool ?? false },
                set: { manager.setBool($0, for: setting.key) }
            ))
            .toggleStyle(.switch)
            .labelsHidden()

            if manager.getValue(for: setting.key) == nil {
                Text("default")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
    }
}

private struct OptionalBoolSettingControl: View {
    let setting: SettingDefinition
    @Bindable var manager: SettingsManager

    private var selection: Binding<String> {
        Binding(
            get: {
                guard let value = manager.getBool(for: setting.key) else { return "" }
                return value ? "true" : "false"
            },
            set: { newValue in
                switch newValue {
                case "true": manager.setOptionalBool(true, for: setting.key)
                case "false": manager.setOptionalBool(false, for: setting.key)
                default: manager.setOptionalBool(nil, for: setting.key)
                }
            }
        )
    }

    var body: some View {
        Picker("", selection: selection) {
            Text("Default").tag("")
            Text("On").tag("true")
            Text("Off").tag("false")
        }
        .labelsHidden()
        .frame(width: 112)
    }
}

// MARK: - Text controls

private struct StringSettingControl: View {
    let setting: SettingDefinition
    @Bindable var manager: SettingsManager

    @State private var text: String = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 4) {
            TextField(setting.defaultString ?? "Default", text: $text)
                .textFieldStyle(.roundedBorder)
                .font(.callout)
                .frame(width: setting.presets.isEmpty ? 170 : 142)
                .focused($isFocused)
                .onAppear { text = manager.getString(for: setting.key) ?? "" }
                .onChange(of: manager.getString(for: setting.key) ?? "") { _, newValue in
                    if !isFocused { text = newValue }
                }
                .onChange(of: isFocused) { _, focused in
                    if !focused { commit() }
                }
                .onSubmit { commit() }

            if !setting.presets.isEmpty {
                Menu {
                    ForEach(setting.presets) { preset in
                        Button(preset.label) {
                            text = preset.value
                            commit()
                        }
                    }
                } label: {
                    Image(systemName: "chevron.down.circle")
                        .foregroundStyle(.secondary)
                }
                .menuStyle(.borderlessButton)
                .frame(width: 24)
                .help("Choose a common value")
            }
        }
    }

    private func commit() {
        let value = text.trimmingCharacters(in: .whitespaces)
        if value.isEmpty {
            if manager.getValue(for: setting.key) != nil {
                manager.deleteValue(for: setting.key)
            }
        } else if manager.getString(for: setting.key) != value {
            manager.setString(value, for: setting.key)
        }
    }
}

private struct NumberSettingControl: View {
    let setting: SettingDefinition
    @Bindable var manager: SettingsManager

    @State private var text: String = ""
    @FocusState private var isFocused: Bool

    private var placeholder: String {
        guard let defaultNumber = setting.defaultNumber else { return "Default" }
        return Self.format(defaultNumber)
    }

    private static func format(_ number: Double?) -> String {
        guard let number else { return "" }
        return number.truncatingRemainder(dividingBy: 1) == 0
            ? String(Int(number))
            : String(number)
    }

    var body: some View {
        TextField(placeholder, text: $text)
            .textFieldStyle(.roundedBorder)
            .font(.callout)
            .frame(width: 100)
            .multilineTextAlignment(.trailing)
            .focused($isFocused)
            .onAppear { text = Self.format(manager.getNumber(for: setting.key)) }
            .onChange(of: manager.getNumber(for: setting.key)) { _, newValue in
                if !isFocused {
                    text = newValue.map { Self.format($0) } ?? ""
                }
            }
            .onChange(of: isFocused) { _, focused in
                if !focused { commit() }
            }
            .onSubmit { commit() }
    }

    private func commit() {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty {
            if manager.getValue(for: setting.key) != nil {
                manager.deleteValue(for: setting.key)
            }
            return
        }

        if setting.allowsDecimals {
            if let value = Double(trimmed) {
                manager.setDouble(value, for: setting.key)
            } else {
                text = manager.getNumber(for: setting.key).map { Self.format($0) } ?? ""
            }
        } else if let value = Int(trimmed) {
            manager.setNumber(value, for: setting.key)
        } else if let value = Double(trimmed) {
            // Accept "70.0" for integer-only settings by truncating.
            manager.setNumber(Int(value), for: setting.key)
        } else {
            text = manager.getNumber(for: setting.key).map { Self.format($0) } ?? ""
        }
    }
}

private struct PickerSettingControl: View {
    let setting: SettingDefinition
    @Bindable var manager: SettingsManager

    private var defaultLabel: String {
        guard let defaultString = setting.defaultString else { return "Default" }
        let match = setting.options.first { $0.value == defaultString }?.label
        return "Default (\(match ?? defaultString))"
    }

    private var selection: Binding<String> {
        Binding(
            get: { manager.getPickerValue(for: setting.key) ?? "" },
            set: { manager.setPickerValue($0, for: setting.key) }
        )
    }

    var body: some View {
        Picker("", selection: selection) {
            Text(defaultLabel).tag("")
            ForEach(setting.options, id: \.value) { option in
                Text(option.label).tag(option.value)
            }
        }
        .labelsHidden()
        .frame(width: 176)
    }
}

// MARK: - Array control

private struct ArraySettingControl: View {
    let key: String
    let presets: [ArrayPreset]
    @Bindable var manager: SettingsManager

    @State private var newItem: String = ""

    private var items: [String] { manager.getStringArray(for: key) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !items.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                        HStack(spacing: 8) {
                            Text(item)
                                .font(.callout.monospaced())
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)
                            Spacer()
                            Button {
                                remove(item)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.borderless)
                            .help("Remove")
                        }
                        .padding(.vertical, 3)
                    }
                }
            }

            HStack(spacing: 8) {
                TextField("Add value…", text: $newItem)
                    .textFieldStyle(.roundedBorder)
                    .font(.callout)
                    .onSubmit { addCustom() }
                Button("Add") { addCustom() }
                    .disabled(newItem.trimmingCharacters(in: .whitespaces).isEmpty)
            }

            if !presets.isEmpty {
                let available = presets.filter { !items.contains($0.value) }
                if !available.isEmpty {
                    FlowLayout(spacing: 4) {
                        Text("Quick add:")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.trailing, 2)
                        ForEach(available) { preset in
                            Button(preset.label) { add(preset.value) }
                                .font(.caption)
                                .buttonStyle(.bordered)
                                .controlSize(.mini)
                        }
                    }
                }
            }
        }
    }

    private func addCustom() {
        let value = newItem.trimmingCharacters(in: .whitespaces)
        guard !value.isEmpty else { return }
        add(value)
        newItem = ""
    }

    private func add(_ value: String) {
        var current = items
        guard !current.contains(value) else { return }
        current.append(value)
        manager.setStringArray(current, for: key)
    }

    private func remove(_ value: String) {
        manager.setStringArray(items.filter { $0 != value }, for: key)
    }
}

// MARK: - Model defaults

private struct ModelDefaultsControl: View {
    let key: String
    @Bindable var manager: SettingsManager

    @State private var newModelName: String = ""
    @State private var showJSON = false

    private static let effortLevels = ["low", "medium", "high", "xhigh", "max"]

    private var overrides: [SettingsManager.ModelOverride] {
        manager.modelOverrides()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !overrides.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(overrides, id: \.model) { override in
                        HStack(spacing: 8) {
                            Text(override.model)
                                .font(.callout.monospaced())
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)

                            Spacer(minLength: 8)

                            Picker("", selection: effortBinding(for: override.model)) {
                                Text("Default").tag("")
                                ForEach(Self.effortLevels, id: \.self) { level in
                                    Text(level.capitalized).tag(level)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 112)

                            Button {
                                manager.removeModelOverride(model: override.model)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.borderless)
                            .help("Remove model override")
                        }
                        .padding(.vertical, 2)
                    }
                }
            }

            HStack(spacing: 8) {
                TextField("Model ID (for example claude-sonnet-4.6)", text: $newModelName)
                    .textFieldStyle(.roundedBorder)
                    .font(.callout)
                    .onSubmit { addModel() }
                Button("Add") { addModel() }
                    .disabled(newModelName.trimmingCharacters(in: .whitespaces).isEmpty)
            }

            DisclosureGroup(isExpanded: $showJSON) {
                RawJSONEditor(manager: manager, key: key)
                    .padding(.top, 4)
            } label: {
                Text("Edit full modelDefaults JSON")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func effortBinding(for model: String) -> Binding<String> {
        Binding(
            get: {
                manager.modelOverrides().first { $0.model == model }?.effort ?? ""
            },
            set: { newEffort in
                manager.setModelEffort(model: model, effort: newEffort.isEmpty ? nil : newEffort)
            }
        )
    }

    private func addModel() {
        let name = newModelName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        manager.addModelOverride(model: name)
        newModelName = ""
    }
}

// MARK: - Spinner verbs

private struct SpinnerVerbsControl: View {
    @Bindable var manager: SettingsManager

    @State private var newVerb: String = ""

    private var mode: String { manager.getSpinnerVerbs().mode }
    private var verbs: [String] { manager.getSpinnerVerbs().verbs }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Mode", selection: Binding(
                get: { mode },
                set: { manager.setSpinnerVerbs(mode: $0, verbs: verbs) }
            )) {
                Text("Append to built-in verbs").tag("append")
                Text("Replace built-in verbs").tag("replace")
            }
            .pickerStyle(.menu)
            .font(.callout)

            if !verbs.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(Array(verbs.enumerated()), id: \.offset) { _, verb in
                        HStack(spacing: 8) {
                            Text(verb)
                                .font(.callout.monospaced())
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button {
                                manager.setSpinnerVerbs(mode: mode, verbs: verbs.filter { $0 != verb })
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.borderless)
                        }
                        .padding(.vertical, 2)
                    }
                }
            }

            HStack(spacing: 8) {
                TextField("Verb (for example Reading documentation…)", text: $newVerb)
                    .textFieldStyle(.roundedBorder)
                    .font(.callout)
                    .onSubmit { addVerb() }
                Button("Add") { addVerb() }
                    .disabled(newVerb.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    private func addVerb() {
        // Keep trailing spaces: a verb may end with a space followed by a URL
        // in angle brackets, which Kiro turns into a terminal hyperlink.
        let value = newVerb.trimmingCharacters(in: .newlines)
        guard !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        var current = verbs
        guard !current.contains(value) else { return }
        current.append(value)
        manager.setSpinnerVerbs(mode: mode, verbs: current)
        newVerb = ""
    }
}

// MARK: - Raw JSON editor

private struct RawJSONEditor: View {
    @Bindable var manager: SettingsManager
    let key: String

    @State private var text: String = ""
    @State private var errorMessage: String?
    @State private var justSaved = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            TextEditor(text: $text)
                .font(.system(.caption, design: .monospaced))
                .frame(minHeight: 92, maxHeight: 170)
                .padding(4)
                .background(Color(nsColor: .textBackgroundColor))
                .overlay(
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(errorMessage == nil ? Color.secondary.opacity(0.3) : Color.red.opacity(0.7))
                )

            HStack(spacing: 8) {
                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption2)
                        .foregroundStyle(.red)
                        .lineLimit(2)
                } else if justSaved {
                    Text("Saved")
                        .font(.caption2)
                        .foregroundStyle(.green)
                }
                Spacer()
                Button("Apply") { apply() }
                    .controlSize(.small)
            }
        }
        .onAppear { text = manager.getJSONString(for: key) }
        .onChange(of: manager.getJSONString(for: key)) { _, newValue in
            text = newValue
            justSaved = false
        }
    }

    private func apply() {
        if let error = manager.setJSONString(text, for: key) {
            errorMessage = error
            justSaved = false
        } else {
            errorMessage = nil
            justSaved = true
            text = manager.getJSONString(for: key)
        }
    }
}

// MARK: - Flow layout (quick-add chips)

private struct FlowLayout: Layout {
    var spacing: CGFloat = 4

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        var height: CGFloat = 0
        for (i, row) in rows.enumerated() {
            let rowHeight = row.map { subviews[$0].sizeThatFits(.unspecified).height }.max() ?? 0
            height += rowHeight + (i > 0 ? spacing : 0)
        }
        return CGSize(width: proposal.width ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        var y = bounds.minY
        for (i, row) in rows.enumerated() {
            let rowHeight = row.map { subviews[$0].sizeThatFits(.unspecified).height }.max() ?? 0
            if i > 0 { y += spacing }
            var x = bounds.minX
            for idx in row {
                let size = subviews[idx].sizeThatFits(.unspecified)
                subviews[idx].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += rowHeight
        }
    }

    private func computeRows(proposal: ProposedViewSize, subviews: Subviews) -> [[Int]] {
        let maxWidth = proposal.width ?? .infinity
        var rows: [[Int]] = [[]]
        var x: CGFloat = 0
        for (i, subview) in subviews.enumerated() {
            let size = subview.sizeThatFits(.unspecified)
            if !rows[rows.count - 1].isEmpty && x + size.width > maxWidth {
                rows.append([])
                x = 0
            }
            rows[rows.count - 1].append(i)
            x += size.width + spacing
        }
        return rows
    }
}