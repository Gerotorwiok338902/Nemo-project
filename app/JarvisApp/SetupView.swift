import SwiftUI

@MainActor
final class SetupViewModel: ObservableObject {
    @Published var step: Int = 0
    @Published var apiKey: String = ""
    @Published var language: String = Localizer.shared.current.rawValue
    @Published var tier: String = "standard"
    @Published var enabled: Set<String> = Set(ToolCatalog.defaultEnabledIDs)
    @Published var saving = false
    @Published var error: String?

    var canContinue: Bool {
        switch step {
        case 2: return apiKey.trimmingCharacters(in: .whitespacesAndNewlines).count >= 20
        default: return true
        }
    }

    func loadExisting() {
        if let c = NemoConfigStore.shared.load() {
            apiKey = c.apiKey
            language = c.language
            tier = c.tier
            enabled = Set(c.enabledCategories)
            if let l = Lang(rawValue: c.language) { Localizer.shared.set(l) }
        }
    }

    func setLanguage(_ code: String) {
        language = code
        if let l = Lang(rawValue: code) { Localizer.shared.set(l) }
    }

    func toggle(_ id: String) {
        if enabled.contains(id) { enabled.remove(id) } else { enabled.insert(id) }
    }

    func save() -> Bool {
        let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let cfg = NemoConfig(
            apiKey: trimmed,
            language: language,
            tier: tier,
            enabledCategories: Array(enabled).sorted()
        )
        do {
            try NemoConfigStore.shared.save(cfg)
            return true
        } catch {
            let fmt = Localizer.shared.tr("err.saveConfig")
            self.error = String(format: fmt, "\(error.localizedDescription)")
            return false
        }
    }
}

struct SetupView: View {
    @StateObject private var vm = SetupViewModel()
    @ObservedObject private var loc = Localizer.shared
    var onFinished: () -> Void

    private let totalSteps = 5

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().opacity(0.3)
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider().opacity(0.3)
            footer
        }
        .frame(width: 720, height: 560)
        .background(Color(NSColor.windowBackgroundColor))
        .onAppear { vm.loadExisting() }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(systemName: "brain.filled.head.profile")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(LinearGradient(colors: [.cyan, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
            VStack(alignment: .leading, spacing: 2) {
                Text("Nemo").font(.title2).bold()
                Text(stepTitle).font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            StepIndicator(current: vm.step, total: totalSteps)
        }
        .padding(.horizontal, 24).padding(.vertical, 18)
    }

    private var stepTitle: String {
        switch vm.step {
        case 0: return loc.tr("wizard.title.lang")
        case 1: return loc.tr("wizard.title.welcome")
        case 2: return loc.tr("wizard.title.apikey")
        case 3: return loc.tr("wizard.title.tier")
        default: return loc.tr("wizard.title.tools")
        }
    }

    @ViewBuilder private var content: some View {
        switch vm.step {
        case 0: LangStep(vm: vm)
        case 1: WelcomeStep()
        case 2: ApiKeyStep(vm: vm)
        case 3: TierStep(vm: vm)
        default: ToolsStep(vm: vm)
        }
    }

    private var footer: some View {
        HStack {
            if vm.step > 0 {
                Button(loc.tr("btn.back")) { vm.step -= 1 }
                    .keyboardShortcut(.leftArrow, modifiers: [.command])
            }
            Spacer()
            if let err = vm.error {
                Text(err).font(.caption).foregroundStyle(.red).lineLimit(2)
            }
            Button(vm.step == totalSteps - 1 ? loc.tr("btn.finish") : loc.tr("btn.next")) {
                if vm.step == totalSteps - 1 {
                    if vm.save() { onFinished() }
                } else {
                    vm.step += 1
                }
            }
            .keyboardShortcut(.return, modifiers: [])
            .buttonStyle(.borderedProminent)
            .disabled(!vm.canContinue)
        }
        .padding(.horizontal, 24).padding(.vertical, 16)
    }
}

// MARK: - Step indicator

private struct StepIndicator: View {
    let current: Int
    let total: Int
    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<total, id: \.self) { i in
                Capsule()
                    .fill(i <= current ? Color.accentColor : Color.secondary.opacity(0.25))
                    .frame(width: i == current ? 22 : 8, height: 6)
                    .animation(.easeInOut(duration: 0.18), value: current)
            }
        }
    }
}

// MARK: - Step 0: Language

private struct LangStep: View {
    @ObservedObject var vm: SetupViewModel
    @ObservedObject private var loc = Localizer.shared

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 10)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(loc.tr("lang.headline")).font(.headline)
                Text(loc.tr("lang.subtitle"))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(Lang.allCases) { lang in
                        LangCard(lang: lang, selected: vm.language == lang.rawValue) {
                            vm.setLanguage(lang.rawValue)
                        }
                    }
                }
            }
            .padding(.horizontal, 40).padding(.vertical, 24)
        }
    }
}

private struct LangCard: View {
    let lang: Lang
    let selected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 10) {
                Text(lang.flag).font(.system(size: 28))
                Text(lang.native)
                    .font(.callout)
                    .fontWeight(selected ? .semibold : .regular)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer()
                if selected {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(selected ? Color.accentColor.opacity(0.10) : Color.gray.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(selected ? Color.accentColor : Color.gray.opacity(0.2),
                            lineWidth: selected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Step 1: Welcome

private struct WelcomeStep: View {
    @ObservedObject private var loc = Localizer.shared

    var body: some View {
        VStack(spacing: 18) {
            Spacer().frame(height: 10)
            Image(systemName: "brain.filled.head.profile")
                .font(.system(size: 84))
                .foregroundStyle(LinearGradient(colors: [.cyan, .purple], startPoint: .topLeading, endPoint: .bottom))
            Text(loc.tr("welcome.title"))
                .font(.system(size: 28, weight: .semibold))
            Text(loc.tr("welcome.subtitle"))
                .multilineTextAlignment(.center)
                .frame(maxWidth: 540)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 10) {
                Bullet(icon: "1.circle.fill", text: loc.tr("welcome.bullet1"))
                Bullet(icon: "2.circle.fill", text: loc.tr("welcome.bullet2"))
                Bullet(icon: "3.circle.fill", text: loc.tr("welcome.bullet3"))
            }
            .padding(.top, 6)
            Spacer()
        }
        .padding(.horizontal, 40)
    }
}

private struct Bullet: View {
    let icon: String
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).foregroundStyle(.tint)
            Text(text)
        }
    }
}

// MARK: - Step 2: API key

private struct ApiKeyStep: View {
    @ObservedObject var vm: SetupViewModel
    @ObservedObject private var loc = Localizer.shared
    @State private var visible = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(loc.tr("api.howto")).font(.headline)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Text("1.")
                        Text(loc.tr("api.step1"))
                        Link("aistudio.google.com/apikey", destination: URL(string: "https://aistudio.google.com/apikey")!)
                    }
                    Text("2. \(loc.tr("api.step2"))").padding(.leading, 18)
                    Text("3. \(loc.tr("api.step3"))").padding(.leading, 18)
                    Text("4. \(loc.tr("api.step4"))").padding(.leading, 18)
                }
                .foregroundStyle(.secondary)

                Text(loc.tr("api.label")).font(.headline)
                HStack(spacing: 8) {
                    Group {
                        if visible {
                            TextField("AIzaSy...", text: $vm.apiKey)
                        } else {
                            SecureField("AIzaSy...", text: $vm.apiKey)
                        }
                    }
                    .textFieldStyle(.roundedBorder)
                    .font(.system(.body, design: .monospaced))

                    Button {
                        visible.toggle()
                    } label: {
                        Image(systemName: visible ? "eye.slash" : "eye")
                    }
                    .buttonStyle(.bordered)

                    Button {
                        if let s = NSPasteboard.general.string(forType: .string) {
                            vm.apiKey = s.trimmingCharacters(in: .whitespacesAndNewlines)
                        }
                    } label: {
                        Text(loc.tr("btn.paste"))
                    }
                    .buttonStyle(.bordered)
                }

                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "lock.shield.fill").foregroundStyle(.green)
                    Text(loc.tr("api.security"))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.green.opacity(0.08)))

                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(loc.tr("api.warn")).font(.callout)
                        Text(loc.tr("api.warn.spend"))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.orange.opacity(0.08)))
            }
            .padding(.horizontal, 40)
            .padding(.vertical, 24)
        }
    }
}

// MARK: - Step 3: Tier (Eco / Standard / Pro)

private struct TierOption: Identifiable, Hashable {
    let id: String
    let titleKey: String
    let model: String
    let tagKey: String
    let tagColor: TagColor
    let blurbKey: String
    let perkKeys: [String]
    let priceKey: String

    enum TagColor { case gray, green, purple }
}

private let tierOptions: [TierOption] = [
    TierOption(
        id: "eco",
        titleKey: "tier.eco.title",
        model: "Gemini 2.5 Flash Lite",
        tagKey: "tier.eco.tag",
        tagColor: .gray,
        blurbKey: "tier.eco.blurb",
        perkKeys: ["tier.eco.perk1", "tier.eco.perk2", "tier.eco.perk3"],
        priceKey: "tier.eco.price"
    ),
    TierOption(
        id: "standard",
        titleKey: "tier.std.title",
        model: "Gemini 3.1 Flash Lite",
        tagKey: "tier.std.tag",
        tagColor: .green,
        blurbKey: "tier.std.blurb",
        perkKeys: ["tier.std.perk1", "tier.std.perk2", "tier.std.perk3"],
        priceKey: "tier.std.price"
    ),
    TierOption(
        id: "pro",
        titleKey: "tier.pro.title",
        model: "Gemini 3.1 Pro",
        tagKey: "tier.pro.tag",
        tagColor: .purple,
        blurbKey: "tier.pro.blurb",
        perkKeys: ["tier.pro.perk1", "tier.pro.perk2", "tier.pro.perk3"],
        priceKey: "tier.pro.price"
    ),
]

private struct TierStep: View {
    @ObservedObject var vm: SetupViewModel
    @ObservedObject private var loc = Localizer.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Text(loc.tr("tier.q"))
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(loc.tr("tier.info"))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ForEach(tierOptions) { t in
                    TierCard(tier: t, selected: vm.tier == t.id) {
                        vm.tier = t.id
                    }
                }

                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "lightbulb.fill").foregroundStyle(.yellow)
                    Text(loc.tr("tier.tip"))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.yellow.opacity(0.10)))
            }
            .padding(.horizontal, 40).padding(.vertical, 24)
        }
    }
}

private struct TierCard: View {
    let tier: TierOption
    let selected: Bool
    let onTap: () -> Void
    @ObservedObject private var loc = Localizer.shared

    private var tagBg: Color {
        switch tier.tagColor {
        case .gray: return Color.gray.opacity(0.20)
        case .green: return Color.green.opacity(0.20)
        case .purple: return Color.purple.opacity(0.20)
        }
    }

    private var tagFg: Color {
        switch tier.tagColor {
        case .gray: return .secondary
        case .green: return .green
        case .purple: return .purple
        }
    }

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .font(.title2)
                    .foregroundStyle(selected ? Color.accentColor : .secondary)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text(loc.tr(tier.titleKey)).font(.title3).bold()
                        Text(loc.tr(tier.tagKey))
                            .font(.caption2).bold()
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Capsule().fill(tagBg))
                            .foregroundStyle(tagFg)
                        Spacer()
                        Text(tier.model)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .monospaced()
                    }
                    Text(loc.tr(tier.blurbKey)).foregroundStyle(.secondary)
                    VStack(alignment: .leading, spacing: 3) {
                        ForEach(tier.perkKeys, id: \.self) { key in
                            HStack(alignment: .top, spacing: 6) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green.opacity(0.8))
                                    .font(.caption)
                                    .padding(.top, 2)
                                Text(loc.tr(key)).font(.callout)
                            }
                        }
                    }
                    .padding(.top, 2)
                    Text(loc.tr(tier.priceKey))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 2)
                }
                Spacer()
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(selected ? Color.accentColor.opacity(0.08) : Color.gray.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(selected ? Color.accentColor : Color.gray.opacity(0.2), lineWidth: selected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Step 4: Tools

private struct ToolsStep: View {
    @ObservedObject var vm: SetupViewModel
    @ObservedObject private var loc = Localizer.shared

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(loc.tr("tools.q")).font(.headline)
                    Text(loc.tr("tools.info"))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button(loc.tr("tools.btn.all")) { vm.enabled = Set(ToolCatalog.categories.map(\.id)) }
                    .buttonStyle(.bordered)
                Button(loc.tr("tools.btn.safe")) { vm.enabled = Set(ToolCatalog.defaultEnabledIDs) }
                    .buttonStyle(.bordered)
            }
            .padding(.horizontal, 24).padding(.top, 16)

            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(ToolCatalog.categories) { cat in
                        CategoryRow(
                            category: cat,
                            on: vm.enabled.contains(cat.id),
                            toggle: { vm.toggle(cat.id) }
                        )
                    }
                }
                .padding(.horizontal, 24).padding(.bottom, 16)
            }
        }
    }
}

private struct CategoryRow: View {
    let category: ToolCategory
    let on: Bool
    let toggle: () -> Void
    @ObservedObject private var loc = Localizer.shared

    var body: some View {
        Button(action: toggle) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: category.icon)
                    .font(.title3)
                    .frame(width: 28, height: 28)
                    .foregroundStyle(on ? .white : .secondary)
                    .background(Circle().fill(on ? Color.accentColor : Color.gray.opacity(0.18)))

                VStack(alignment: .leading, spacing: 3) {
                    Text(loc.tr("cat.\(category.id).title")).font(.headline)
                    Text(loc.tr("cat.\(category.id).summary")).font(.callout).foregroundStyle(.secondary)
                    Text("\(loc.tr("tools.access")): \(loc.tr("cat.\(category.id).access"))")
                        .font(.caption).foregroundStyle(.tertiary)
                }
                Spacer()
                Toggle("", isOn: Binding(get: { on }, set: { _ in toggle() }))
                    .toggleStyle(.switch)
                    .labelsHidden()
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 9)
                    .fill(on ? Color.accentColor.opacity(0.06) : Color.gray.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9)
                    .stroke(Color.gray.opacity(0.18), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
