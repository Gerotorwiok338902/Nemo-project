import SwiftUI

struct Message: Identifiable, Equatable {
    let id = UUID()
    let role: Role
    let text: String
    let toolsCalled: [String]

    enum Role { case user, jarvis, system }
}

@MainActor
final class ChatViewModel: ObservableObject {
    @Published var messages: [Message] = []
    @Published var inputText: String = ""
    @Published var isWaiting: Bool = false
    @Published var isRefreshing: Bool = false
    @Published var statusText: String = Localizer.shared.tr("status.connecting")
    @Published var isOnline: Bool = false
    @Published var tier: String = "standard"
    @Published var isTierChanging: Bool = false

    init() {
        Task { await refreshHealth() }
    }

    private func formatStatus(tools: Int, model: String) -> String {
        let fmt = Localizer.shared.tr("status.toolsFmt")
        return String(format: fmt, tools, model)
    }

    func refreshHealth() async {
        isRefreshing = true
        defer { isRefreshing = false }
        if let h = await JarvisAPI.shared.health() {
            isOnline = true
            statusText = formatStatus(tools: h.tools, model: h.model)
            if let t = h.tier { tier = t }
        } else {
            isOnline = false
            statusText = Localizer.shared.tr("status.offline")
        }
    }

    func setTier(_ newTier: String) async {
        guard !isTierChanging, newTier != tier else { return }
        isTierChanging = true
        defer { isTierChanging = false }
        do {
            let r = try await JarvisAPI.shared.setTier(newTier)
            tier = r.tier
            statusText = formatStatus(tools: r.tools ?? 0, model: r.model)
        } catch {
            statusText = "tier: \(error.localizedDescription)"
        }
    }

    func send() async {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isWaiting else { return }
        messages.append(Message(role: .user, text: text, toolsCalled: []))
        inputText = ""
        isWaiting = true
        defer { isWaiting = false }
        do {
            let r = try await JarvisAPI.shared.chat(text)
            messages.append(Message(role: .jarvis, text: r.text, toolsCalled: r.tools_called))
            if !isOnline { await refreshHealth() }
        } catch {
            messages.append(Message(role: .system, text: error.localizedDescription, toolsCalled: []))
            isOnline = false
            statusText = "błąd: \(error.localizedDescription)"
        }
    }

    func reset() async {
        await JarvisAPI.shared.reset()
        messages.removeAll()
    }
}

// MARK: - Liquid Glass input pill (Apple Intelligence-style)

private struct LiquidGlassPill: View {
    let isWaiting: Bool
    @Binding var text: String
    var focused: FocusState<Bool>.Binding
    let onSubmit: () -> Void

    var canSend: Bool {
        !text.trimmingCharacters(in: .whitespaces).isEmpty && !isWaiting
    }

    var body: some View {
        HStack(spacing: 4) {
            TextField(Localizer.shared.tr("chat.placeholder"), text: $text, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .lineLimit(1...3)
                .focused(focused)
                .onSubmit(onSubmit)
                .padding(.leading, 14)
                .padding(.vertical, 6)

            AnimatedSendButton(
                isWaiting: isWaiting,
                canSend: canSend,
                action: onSubmit
            )
            .padding(.trailing, 5)
        }
        .frame(height: 36)
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
        )
        .overlay(
            // Cienki neutralny border
            Capsule()
                .strokeBorder(Color.white.opacity(isWaiting ? 0.25 : 0.12), lineWidth: 0.8)
                .animation(.easeInOut(duration: 0.3), value: isWaiting)
        )
        .overlay(
            // Top highlight — efekt szkła
            Capsule()
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.4), .clear],
                        startPoint: .top, endPoint: .bottom
                    ),
                    lineWidth: 0.8
                )
                .blendMode(.plusLighter)
        )
        .shadow(color: .black.opacity(0.25), radius: 8, y: 2)
    }
}

// MARK: - Animated icon helpers

private struct PulsingDot: View {
    let color: Color
    @State private var pulse = false

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.45))
                .frame(width: 16, height: 16)
                .scaleEffect(pulse ? 1.6 : 0.8)
                .opacity(pulse ? 0 : 0.7)
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
                .shadow(color: color.opacity(0.6), radius: pulse ? 4 : 1)
        }
        .frame(width: 16, height: 16)
        .onAppear {
            withAnimation(.easeOut(duration: 1.4).repeatForever(autoreverses: false)) {
                pulse = true
            }
        }
    }
}

private struct AnimatedIconButton: View {
    let systemName: String
    let action: () -> Void
    var isSpinning: Bool = false
    var help: String = ""

    @State private var hover = false
    @State private var pressed = false
    @State private var rotation: Double = 0
    @State private var shake = false

    var body: some View {
        Button(action: {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.5)) {
                shake.toggle()
            }
            action()
        }) {
            Image(systemName: systemName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(hover ? .primary : .secondary)
                .rotationEffect(.degrees(rotation))
                .scaleEffect(pressed ? 0.85 : (hover ? 1.15 : 1.0))
                .rotationEffect(.degrees(shake ? -8 : 0))
                .frame(width: 22, height: 22)
        }
        .buttonStyle(.plain)
        .help(help)
        .onHover { h in
            withAnimation(.easeInOut(duration: 0.15)) { hover = h }
        }
        .onChange(of: isSpinning) { _, spinning in
            if spinning {
                withAnimation(.linear(duration: 0.9).repeatForever(autoreverses: false)) {
                    rotation += 360
                }
            } else {
                withAnimation(.easeOut(duration: 0.3)) {
                    rotation = 0
                }
            }
        }
    }
}

private struct AnimatedSendButton: View {
    let isWaiting: Bool
    let canSend: Bool
    let action: () -> Void

    @State private var hover = false
    @State private var pressed = false
    @State private var bounce = false

    var body: some View {
        Button(action: {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.5)) {
                bounce.toggle()
            }
            action()
        }) {
            ZStack {
                if isWaiting {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.cyan, .purple, .pink],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 30, height: 30)
                        .blur(radius: 8)
                        .opacity(0.7)
                }
                Image(systemName: isWaiting ? "stop.circle.fill" : "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundStyle(
                        canSend
                        ? AnyShapeStyle(LinearGradient(colors: [.cyan, .purple],
                                                      startPoint: .topLeading,
                                                      endPoint: .bottomTrailing))
                        : AnyShapeStyle(Color.gray.opacity(0.45))
                    )
                    .scaleEffect(bounce ? 1.25 : (hover && canSend ? 1.12 : 1.0))
                    .scaleEffect(pressed ? 0.85 : 1.0)
            }
        }
        .buttonStyle(.plain)
        .disabled(!canSend && !isWaiting)
        .onHover { h in
            withAnimation(.easeInOut(duration: 0.15)) { hover = h }
        }
    }
}

// MARK: - Tier picker (Eco / Standard / Pro)

private struct TierPicker: View {
    let current: String
    let isChanging: Bool
    let onSelect: (String) -> Void

    private let tiers: [(key: String, label: String, tipKey: String)] = [
        ("eco", "Eco", "chat.tier.eco"),
        ("standard", "Std", "chat.tier.std"),
        ("pro", "Pro", "chat.tier.pro"),
    ]
    @ObservedObject private var loc = Localizer.shared

    var body: some View {
        HStack(spacing: 1) {
            ForEach(tiers, id: \.key) { item in
                Button(action: { onSelect(item.key) }) {
                    Text(item.label)
                        .font(.system(size: 10, weight: current == item.key ? .semibold : .medium))
                        .foregroundColor(current == item.key ? .white : .secondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(current == item.key ? Color.accentColor : Color.clear)
                        )
                }
                .buttonStyle(.plain)
                .help(loc.tr(item.tipKey))
                .disabled(isChanging)
            }
        }
        .padding(2)
        .background(Capsule().fill(.ultraThinMaterial))
        .opacity(isChanging ? 0.5 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: current)
    }
}

// MARK: - Main view

struct ChatView: View {
    @StateObject private var vm = ChatViewModel()
    @FocusState private var inputFocused: Bool

    var body: some View {
        VStack(spacing: 4) {
            // Główny "kwadrat" — header + lista wiadomości, osobne tło
            VStack(spacing: 0) {
                header
                Divider()
                messageList
            }
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(NSColor.windowBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
            )
            .shadow(color: .black.opacity(0.35), radius: 18, y: 6)

            // Pastylka kompaktowa, wizualnie oddzielna pod popoverem
            inputBar
        }
        .padding(.horizontal, 10)
        .padding(.top, 10)
        .padding(.bottom, 14)
        .frame(width: 480, height: 720)
        .onAppear { inputFocused = true }
    }

    private var header: some View {
        HStack(spacing: 10) {
            PulsingDot(color: vm.isOnline ? .green : .red)
                .id(vm.isOnline)

            Text(vm.statusText)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .transition(.opacity)

            Spacer()

            TierPicker(current: vm.tier, isChanging: vm.isTierChanging) { newTier in
                Task { await vm.setTier(newTier) }
            }

            AnimatedIconButton(
                systemName: "arrow.triangle.2.circlepath",
                action: { Task { await vm.refreshHealth() } },
                isSpinning: vm.isRefreshing,
                help: Localizer.shared.tr("chat.tip.refresh")
            )

            AnimatedIconButton(
                systemName: "trash",
                action: { Task { await vm.reset() } },
                help: Localizer.shared.tr("chat.tip.clear")
            )
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    if vm.messages.isEmpty {
                        VStack(spacing: 12) {
                            LottieAnimationView(name: vm.isOnline ? "Newspaper" : "No internet")
                                .frame(width: 140, height: 140)
                            Text(vm.isOnline
                                 ? Localizer.shared.tr("chat.empty.online")
                                 : Localizer.shared.tr("chat.empty.offline"))
                                .font(.callout)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 24)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                    }
                    ForEach(vm.messages) { msg in
                        MessageBubble(message: msg)
                            .id(msg.id)
                            .transition(.asymmetric(
                                insertion: .scale(scale: 0.85, anchor: msg.role == .user ? .trailing : .leading)
                                    .combined(with: .opacity)
                                    .combined(with: .move(edge: msg.role == .user ? .trailing : .leading)),
                                removal: .opacity
                            ))
                    }
                    if vm.isWaiting {
                        ThinkingIndicator()
                            .padding(.horizontal, 12)
                            .id("__waiting__")
                            .transition(.opacity.combined(with: .scale(scale: 0.9)))
                    }
                }
                .padding(.vertical, 8)
                .animation(.spring(response: 0.35, dampingFraction: 0.75), value: vm.messages.map(\.id))
                .animation(.easeOut(duration: 0.2), value: vm.isWaiting)
            }
            .onChange(of: vm.messages.count) { _, _ in
                if let last = vm.messages.last {
                    withAnimation(.easeOut(duration: 0.25)) {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
            .onChange(of: vm.isWaiting) { _, waiting in
                if waiting {
                    withAnimation { proxy.scrollTo("__waiting__", anchor: .bottom) }
                }
            }
        }
    }

    private var inputBar: some View {
        LiquidGlassPill(
            isWaiting: vm.isWaiting,
            text: $vm.inputText,
            focused: $inputFocused,
            onSubmit: { Task { await vm.send() } }
        )
    }
}

// MARK: - Thinking indicator (animowane kropki)

private struct ThinkingIndicator: View {
    var body: some View {
        HStack(spacing: 6) {
            LottieAnimationView(name: "Loading", speed: 1.2)
                .frame(width: 32, height: 32)
            Text(Localizer.shared.tr("chat.thinking"))
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - Message bubble

struct MessageBubble: View {
    let message: Message
    @State private var appear = false

    var body: some View {
        HStack {
            if message.role == .user { Spacer(minLength: 40) }
            VStack(alignment: alignment, spacing: 2) {
                if !message.toolsCalled.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "wrench.and.screwdriver.fill")
                            .font(.system(size: 8))
                            .foregroundColor(.cyan.opacity(0.7))
                        Text(message.toolsCalled.joined(separator: " · "))
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                    }
                    .padding(.horizontal, 4)
                }
                Text(message.text)
                    .font(.callout)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(bubbleColor)
                    .foregroundColor(textColor)
                    .cornerRadius(10)
                    .textSelection(.enabled)
            }
            if message.role != .user { Spacer(minLength: 40) }
        }
        .padding(.horizontal, 10)
        .opacity(appear ? 1 : 0)
        .scaleEffect(appear ? 1 : 0.9, anchor: message.role == .user ? .trailing : .leading)
        .onAppear {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                appear = true
            }
        }
    }

    private var alignment: HorizontalAlignment {
        message.role == .user ? .trailing : .leading
    }

    private var bubbleColor: Color {
        switch message.role {
        case .user: return Color.accentColor
        case .jarvis: return Color.secondary.opacity(0.15)
        case .system: return Color.red.opacity(0.15)
        }
    }

    private var textColor: Color {
        message.role == .user ? .white : .primary
    }
}
