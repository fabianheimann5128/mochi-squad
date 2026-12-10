import MochiLink
import SwiftUI
#if os(iOS)
import AVFoundation
import UIKit
#endif

struct RootView: View {
    @EnvironmentObject private var store: PhoneStore

    private var switchMessage: String {
        let waiting = store.unconfirmedCount
        let base = t("This iPhone is connected to “\(store.macName)”. Switching removes that conversation from this iPhone.",
                     "Dieses iPhone ist mit „\(store.macName)“ verbunden. Ein Wechsel entfernt diesen Verlauf von diesem iPhone.")
        guard waiting > 0 else { return base }
        return base + " " + t("\(waiting) of your messages has not reached it yet and would be lost.",
                              "\(waiting) deiner Nachrichten ist dort noch nicht angekommen und ginge verloren.")
    }

    var body: some View {
        Group {
            if store.paired || store.demo { MainView() } else { WelcomeView() }
        }
        #if DEBUG
        // UI tests read the fixture's state here (debug builds with -MochiFixture only).
        .overlay(alignment: .topLeading) {
            // The demo's start, for the UI tests: they wait for it and report it if the app did not start as asked.
            if ProcessInfo.processInfo.arguments.contains("-MochiDemo") {
                Color.clear.frame(width: 1, height: 1).accessibilityElement()
                    .accessibilityIdentifier("launch-state")
                    .accessibilityLabel("demo=\(store.demo) paired=\(store.paired) lines=\(store.lines.count) approvals=\(store.approvals.count) widget=\(store.widgetState)")
            }
            if store.bench.on {
                Color.clear.frame(width: 1, height: 1).accessibilityElement()
                    .accessibilityIdentifier("bench-state").accessibilityLabel(store.benchState)
            }
            if store.fixture {
                VStack(spacing: 0) {
                    Color.clear.frame(width: 1, height: 1).accessibilityElement()
                        .accessibilityIdentifier("fixture-state").accessibilityLabel(store.fixtureState)
                    Button { store.fixtureNext() } label: { Color.clear.frame(width: 44, height: 44).contentShape(Rectangle()) }
                        .accessibilityIdentifier("fixture-next")
                }
            }
        }
        #endif
        .background(Desk.canvas.ignoresSafeArea())
        .animation(.easeInOut(duration: 0.3), value: store.paired)
        // A code of another Mac while this iPhone is paired: nothing changes before the user says yes.
        .alert(t("Switch to “\(store.candidate?.name ?? "")”?", "Zu „\(store.candidate?.name ?? "")“ wechseln?"),
               isPresented: Binding(get: { store.candidate != nil }, set: { if !$0 { store.cancelCandidate() } })) {
            Button(t("Switch", "Wechseln"), role: .destructive) { store.confirmCandidate() }
            Button(t("Keep “\(store.macName)”", "„\(store.macName)“ behalten"), role: .cancel) { store.cancelCandidate() }
        } message: { Text(switchMessage) }
        .sheet(isPresented: $store.askConsent) { ConsentSheet() }
        // A good code this iPhone could not keep: said as such, with the same code to try again (finding B62).
        .alert(t("The connection could not be saved", "Die Verbindung ließ sich nicht speichern"),
               isPresented: Binding(get: { store.unsavedPairing != nil }, set: { if !$0 { store.unsavedPairing = nil } })) {
            Button(t("Try again", "Nochmal versuchen")) {
                // Once the alert has closed (closing it clears the code), so a second refusal can show it again.
                guard let code = store.unsavedPairing else { return }
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(600))
                    store.connect(code)
                }
            }
            Button(t("Cancel", "Abbrechen"), role: .cancel) { store.unsavedPairing = nil }
        } message: {
            Text(t("The code is fine, but this iPhone's keychain did not take the connection. Nothing was changed. Unlock the iPhone and try again; if it keeps failing, restart it.",
                   "Der Code ist in Ordnung, aber der Schlüsselbund dieses iPhones hat die Verbindung nicht angenommen. Nichts wurde geändert. Entsperre das iPhone und versuch es nochmal; klappt es weiter nicht, starte es neu."))
        }
        #if DEBUG
        .onAppear { store.benchRoot() }
        #endif
    }
}

// MARK: Welcome and pairing

/// The first screen: what the app is, and the one step to connect it.
struct WelcomeView: View {
    @EnvironmentObject private var store: PhoneStore
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var scanning = false
    @State private var pasting = false
    @State private var pasted = ""
    @State private var wrongCode = false

    var body: some View {
        NavigationStack {
        ScrollView {
            VStack(spacing: 26) {
                SquadHero().padding(.top, 28)
                VStack(spacing: 10) {
                    Text("Mochi Squad").font(.system(size: 38, weight: .bold))
                    Text(t("Your Mochi on your Mac.\nWithin reach, wherever you are.", "Dein Mochi auf dem Mac.\nVon überall erreichbar."))
                        .font(.title3).foregroundStyle(Desk.dim).multilineTextAlignment(.center)
                }
                if store.unpairedByMac {
                    Label(t("Your Mac removed this iPhone. Scan a new code to connect again.", "Dein Mac hat dieses iPhone entfernt. Scanne einen neuen Code, um dich wieder zu verbinden."),
                          systemImage: "info.circle").font(.subheadline).foregroundStyle(Desk.warning).padding(.horizontal, 8)
                }
                VStack(alignment: .leading, spacing: 18) {
                    step(1, t("Open Mochi Squad on your Mac", "Mochi Squad am Mac öffnen"), nil)
                    step(2, t("Show the code", "Code anzeigen"),
                         t("Settings › Phone & messengers › Mochi app for iPhone › Set up",
                           "Einstellungen › Handy & Messenger › Mochi-App fürs iPhone › Einrichten"))
                    step(3, t("Scan it here", "Hier scannen"), t("No account, no sign-in.", "Kein Konto, keine Anmeldung."))
                }
                .padding(.horizontal, 6).frame(maxWidth: .infinity, alignment: .leading)
                VStack(spacing: 6) {
                    Link(t("No Mochi Squad on your Mac yet? Get it free", "Noch kein Mochi Squad auf dem Mac? Kostenlos holen"),
                         destination: URL(string: "https://mochi-squad.com/")!)
                        .font(.subheadline.weight(.medium)).multilineTextAlignment(.center)
                    Button(t("Paste a code instead", "Stattdessen Code einfügen")) { pasting = true }
                        .font(.subheadline).foregroundStyle(Desk.dim)
                }
                VStack(spacing: 6) {
                    Label(t("Encrypted, no Mochi server. Your Mac hands messages to your AI program.",
                            "Verschlüsselt, ohne Mochi-Server. Dein Mac gibt Nachrichten an dein KI-Programm."),
                          systemImage: "lock.shield").font(.footnote).foregroundStyle(Desk.faint).multilineTextAlignment(.center)
                    NavigationLink(t("Privacy", "Datenschutz")) { PrivacyView() }.font(.footnote.weight(.medium))
                        .accessibilityIdentifier("privacy-link")
                }.padding(.bottom, 16)
                if typeSize.isAccessibilitySize { ways.padding(.bottom, 16) }
            }
            .padding(.horizontal, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        // The two ways in stay at the thumb; with very large text they close the page instead of covering half of it.
        .safeAreaInset(edge: .bottom) {
            if !typeSize.isAccessibilitySize {
                ways
                    .padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 8)
                    // Opaque, with a short fade above: text scrolling below never shows through the buttons.
                    .background(Desk.canvas.ignoresSafeArea())
                    .background(alignment: .top) {
                        LinearGradient(colors: [Desk.canvas.opacity(0), Desk.canvas], startPoint: .top, endPoint: .bottom)
                            .frame(height: 24).offset(y: -24).allowsHitTesting(false)
                    }
            }
        }
        .background(Desk.canvas)
        .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(isPresented: $scanning) {
            ScannerSheet { code in
                scanning = false
                if store.pair(text: code) == .invalid { wrongCode = true }
            }
        }
        .alert(t("Paste the code", "Code einfügen"), isPresented: $pasting) {
            TextField("mochisquad://pair?…", text: $pasted)
            Button(t("Connect", "Verbinden")) { if store.pair(text: pasted) == .invalid { wrongCode = true }; pasted = "" }
            Button(t("Cancel", "Abbrechen"), role: .cancel) { pasted = "" }
        } message: {
            Text(t("On the Mac you can copy the code's link instead of scanning it.", "Auf dem Mac kannst du den Link des Codes kopieren, statt ihn zu scannen."))
        }
        .alert(t("That is not a Mochi Squad code", "Das ist kein Mochi-Squad-Code"), isPresented: $wrongCode) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(t("Show the code in Mochi Squad on your Mac: Settings › Phone & messengers › Mochi app for iPhone › Set up.",
                   "Zeig den Code in Mochi Squad auf deinem Mac: Einstellungen › Handy & Messenger › Mochi-App fürs iPhone › Einrichten."))
        }
    }

    /// Connect, or look around in the demo first (for everyone without a Mac at hand, and for App Review).
    private var ways: some View {
        VStack(spacing: 10) {
            Button { scanning = true } label: {
                Label(t("Connect to Mac", "Mit Mac verbinden"), systemImage: "qrcode.viewfinder").frame(maxWidth: .infinity)
            }.buttonStyle(PrimaryButton())
            Button { store.startDemo() } label: {
                Text(t("Look around first", "Erst mal umschauen")).frame(maxWidth: .infinity)
            }.buttonStyle(SecondaryButton())
        }
    }

    private func step(_ number: Int, _ title: String, _ detail: String?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            Text("\(number)").font(.system(size: 15, weight: .bold).monospacedDigit()).foregroundStyle(Desk.onPrimary)
                .frame(width: 28, height: 28).background(Desk.primary, in: Circle())
                .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 6 }
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.body.weight(.semibold))
                if let detail { Text(detail).font(.subheadline).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true) }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Three of the squad side by side, the coordinator in front, floating gently.
private struct SquadHero: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var up = false
    private let mira = MochiLook(build: .classic, top: .bunny, eyes: .happy, extra: .glasses, hex: "FFC43D")
    private let otto = MochiLook(build: .chubby, top: .propeller, eyes: .wink, extra: .none, hex: "9B7BFF")

    var body: some View {
        HStack(spacing: -22) {
            MochiCanvas(look: mira, showsPlate: false).frame(width: 84, height: 84).offset(y: up ? -3 : 3)
            MochiCanvas(look: .coordinator, showsPlate: false).frame(width: 118, height: 118).zIndex(1)
                .shadow(color: .black.opacity(0.45), radius: 18, y: 10).offset(y: up ? 3 : -3)
            MochiCanvas(look: otto, showsPlate: false).frame(width: 84, height: 84).offset(y: up ? -2 : 4)
        }
        .accessibilityHidden(true)
        .onAppear { if !still { withAnimation(.easeInOut(duration: 2.4).repeatForever()) { up = true } } }
    }
}

struct ScannerSheet: View {
    let found: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    #if os(iOS)
    /// The camera was refused (now, or once before): the way to allow it, instead of a black picture.
    @State private var cameraDenied = [.denied, .restricted].contains(AVCaptureDevice.authorizationStatus(for: .video))
    #else
    @State private var cameraDenied = false
    #endif

    var body: some View {
        NavigationStack {
            ZStack {
                #if targetEnvironment(simulator)
                GeometryReader { area in
                    ScrollView {
                        ContentUnavailableView(t("Camera unavailable", "Keine Kamera verfügbar"), systemImage: "qrcode",
                                               description: Text(t("Close the scanner to paste the code.",
                                                                   "Schließe den Scanner, um den Code einzufügen.")))
                            .frame(maxWidth: .infinity, minHeight: area.size.height)
                    }
                }
                #else
                if cameraDenied {
                    VStack(spacing: 16) {
                        ContentUnavailableView(t("Camera not allowed", "Kamera nicht erlaubt"), systemImage: "camera",
                                               description: Text(t("Mochi needs the camera to read the code. Allow it in Settings, or close this and paste the code instead.",
                                                                   "Mochi braucht die Kamera, um den Code zu lesen. Erlaube sie in den Einstellungen, oder schließe das hier und füge den Code ein.")))
                        Button(t("Open Settings", "Einstellungen öffnen")) {
                            if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                        }
                        .buttonStyle(PrimaryButton()).padding(.horizontal, 40).accessibilityIdentifier("camera-settings")
                    }
                } else {
                    scanner
                }
                #endif
            }
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(t("Cancel", "Abbrechen")) { dismiss() } } }
        }
    }

    #if !targetEnvironment(simulator)
    @ViewBuilder private var scanner: some View {
        QRScanner(found: found, denied: { cameraDenied = true }).ignoresSafeArea()
        RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(.white.opacity(0.9), lineWidth: 3)
            .frame(width: 250, height: 250)
        VStack {
            Spacer()
            Text(t("Point the camera at the code on your Mac.", "Richte die Kamera auf den Code auf deinem Mac."))
                .font(.callout.weight(.medium)).padding(.horizontal, 18).padding(.vertical, 12)
                .background(.ultraThinMaterial, in: Capsule()).padding(.bottom, 40)
        }
    }
    #endif
}

/// The quieter second choice next to a primary button: same shape, outlined.
struct SecondaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.body.weight(.semibold)).foregroundStyle(Desk.text)
            .padding(.vertical, 15)
            .background(Desk.card.opacity(configuration.isPressed ? 0.7 : 1), in: Capsule())
            .overlay(Capsule().strokeBorder(Desk.edge, lineWidth: 1))
            .pressFeel(configuration.isPressed)
    }
}

struct PrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.body.weight(.semibold)).foregroundStyle(Desk.onPrimary)
            .padding(.vertical, 16).background(Desk.primary.opacity(configuration.isPressed ? 0.8 : 1), in: Capsule())
            .pressFeel(configuration.isPressed)
    }
}

/// A plain button that answers the press: it gives a little, springs back and taps lightly.
struct PressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.9 : 1).pressFeel(configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressButtonStyle {
    static var press: PressButtonStyle { PressButtonStyle() }
}

private struct PressFeel: ViewModifier {
    let pressed: Bool
    @Environment(\.accessibilityReduceMotion) private var still

    func body(content: Content) -> some View {
        content
            .scaleEffect(pressed && !still ? 0.96 : 1)
            .animation(still ? nil : .spring(response: 0.22, dampingFraction: 0.6), value: pressed)
            .onChange(of: pressed) { _, down in
                if down { UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.7) }
            }
    }
}

extension View {
    func pressFeel(_ pressed: Bool) -> some View { modifier(PressFeel(pressed: pressed)) }
}

// MARK: Main

struct MainView: View {
    var body: some View { ChatScreen() }
}

/// Where the connection stands, in a few words under the title.
struct ConnectionLine: View {
    @EnvironmentObject private var store: PhoneStore
    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(text).font(.caption).foregroundStyle(Desk.dim)
        }
    }
    private var color: Color {
        if store.demo { return Desk.warning }
        if store.direct { return Desk.success }
        if store.macCloud == false || store.cloudProblem != nil || store.localNetworkDenied { return Desk.warning }
        return (store.heard.map { Date().timeIntervalSince($0) < 600 } ?? false) ? Desk.accent : Desk.faint
    }
    private var text: String { ConnectionLine.text(store) }

    /// Where the connection stands, in a few words (also read by the settings).
    static func text(_ store: PhoneStore) -> String {
        if store.demo { return t("Demo", "Demo") }
        if store.direct { return t("\(store.macName) · same Wi-Fi", "\(store.macName) · gleiches WLAN") }
        if store.localNetworkDenied, store.macCloud == false || !store.cloudAvailable {
            return t("\(store.macName) · Local Network is off", "\(store.macName) · Lokales Netzwerk ist aus")
        }
        // Away from home only with a Mac app that reads iCloud, and only while iCloud works on this iPhone.
        if store.macCloud == false { return t("\(store.macName) · only in the same Wi-Fi", "\(store.macName) · nur im selben WLAN") }
        if store.cloudProblem == .noAccount { return t("\(store.macName) · iCloud is off", "\(store.macName) · iCloud ist aus") }
        if store.cloudProblem == .full { return t("\(store.macName) · iCloud is full", "\(store.macName) · iCloud ist voll") }
        guard store.cloudAvailable else { return t("\(store.macName) · offline", "\(store.macName) · offline") }
        return t("\(store.macName) · via iCloud", "\(store.macName) · über iCloud")
    }

    /// What to do about it, when there is something to do (shown in the settings).
    static func advice(_ store: PhoneStore) -> String? {
        if store.demo || store.direct { return nil }
        if store.localNetworkDenied { return LocalNetworkHint.text }
        if store.macCloud == false {
            return t("This Mac can only be reached in the same Wi-Fi: its Mochi Squad does not use iCloud. Away from home nothing is sent and your messages show “Not sent”. Back in the same Wi-Fi, recent ones go out by themselves; older ones with “Try again”.",
                     "Dieser Mac ist nur im selben WLAN erreichbar: Sein Mochi Squad nutzt iCloud nicht. Unterwegs wird nichts gesendet, und deine Nachrichten zeigen „Nicht gesendet“. Zurück im selben WLAN gehen neue von selbst raus, ältere mit „Nochmal versuchen“.")
        }
        if store.cloudProblem == .noAccount {
            return t("Away from home, Mochi needs iCloud: sign in under Settings › your name, and turn on iCloud Drive.",
                     "Unterwegs braucht Mochi iCloud: Melde dich unter Einstellungen › dein Name an und schalte iCloud Drive ein.")
        }
        if store.cloudProblem == .full {
            return t("Your iCloud storage is full, so messages cannot go through it. Free some space under Settings › your name › iCloud.",
                     "Dein iCloud-Speicher ist voll, darum können keine Nachrichten darüber gehen. Mach unter Einstellungen › dein Name › iCloud etwas Platz frei.")
        }
        return nil
    }
}

// MARK: Chat

struct ChatScreen: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @EnvironmentObject private var store: PhoneStore
    @ObservedObject private var voice = Voice.shared
    @ObservedObject private var files = PhoneStore.shared.files
    @State private var draft = ""
    /// The form "Save as routine" opened with: the task and the squad as they were at that moment (finding I03).
    @State private var routineDraft: RoutineDraft?
    /// Changes when a message's state turns by itself ("Sending …" to "Not sent"), so the bubbles are drawn anew.
    @State private var clock = Date()
    /// How many of the latest lines are drawn: a long conversation opens at once, older lines come on request.
    @State private var shown = ChatScreen.firstShown
    static let firstShown = 60
    /// The end of the chat is on screen: a new message is followed there. Reading further up, it is not; a button
    /// says that something new came instead of pulling the reader away.
    @State private var atEnd = true
    @State private var newBelow = false
    @Environment(\.accessibilityReduceMotion) private var still
    @FocusState private var typing: Bool
    /// Hold to talk, like a voice message: the finger is down, the recording is locked (slid up), the finger has
    /// slid left far enough to throw it away.
    @State private var holding = false
    @State private var locked = false
    @State private var drag = CGSize.zero
    @State private var pressedAt = Date.distantPast
    @State private var holdHint = false
    private static let lockDistance: CGFloat = 70
    private static let cancelDistance: CGFloat = 100

    /// Read out on the squad button: who waits for an answer, otherwise how many are at work.
    private var squadSummary: String {
        let waiting = Array(Set(store.approvals.map(\.agent))).sorted()
        if !waiting.isEmpty {
            return waiting.count == 1 ? t("\(waiting[0]) waits for you", "\(waiting[0]) wartet auf dich")
                                      : t("\(waiting.count) wait for you", "\(waiting.count) warten auf dich")
        }
        let busy = store.team?.members.filter(\.working).count ?? 0
        return busy == 0 ? "" : busy == 1 ? t("1 working", "1 arbeitet") : t("\(busy) working", "\(busy) arbeiten")
    }

    /// An empty chat shows one example in the field; after that, whom the message goes to.
    private var fieldPrompt: String {
        if typeSize.isAccessibilitySize { return t("Message", "Nachricht") }
        if store.lines.isEmpty { return t("e.g. What is on today?", "z. B. Was steht heute an?") }
        return t("Message \(store.coordinator)", "Nachricht an \(store.coordinator)")
    }

    /// An agent's name handed over from the squad: into the field (once), with the keyboard up.
    private func takePrefill() {
        guard let text = store.prefill else { return }
        store.prefill = nil
        if !draft.hasPrefix(text) { draft = text + draft }
        DispatchQueue.main.async { typing = true }
    }

    /// The chat's rows, from "show earlier" to the end marker.
    @ViewBuilder private var chatRows: some View {
                    if store.lines.isEmpty { empty }
                    if store.lines.count > shown {
                        Button(t("Show earlier messages", "Frühere Nachrichten zeigen")) { shown += 100 }
                            .font(.footnote.weight(.medium)).foregroundStyle(Desk.accent).padding(.vertical, 6)
                            .accessibilityIdentifier("show-earlier")
                    }
                    ForEach(store.lines.suffix(shown)) { line in
                        Bubble(line: line, avatar: store.coordinatorAvatar, receipt: line.kind == .user ? store.receipt(for: line) : nil,
                               retry: { store.retry(line) }, discard: { store.discard(line) }, sentFiles: store.sentFiles[line.id])
                            .id(line.id)
                            .contextMenu { menu(for: line) }
                            // The same actions without a long press (VoiceOver, Switch Control; finding B09).
                            .accessibilityActions { menu(for: line) }
                    }
                    // Where the latest task stands: arrived → working → done, or "needs you".
                    if let step = store.progress { TaskProgress(step: step).id("progress") }
                    if store.thinking {
                        Thinking(avatar: store.coordinatorAvatar, name: store.coordinator, steps: store.coordinatorSteps).id("thinking")
                    }
                    // The helpers Mochi started, while they work: who does what. A tap shows them all.
                    HelpersAtWork().id("helpers")
                    ForEach(store.approvals) { approval in ApprovalCard(approval: approval).id(approval.id) }
                    // Said in the chat, where the waiting message is: the Mac gives no sign of life.
                    TimelineView(.periodic(from: .now, by: 5)) { context in
                        if store.macSilent(now: context.date) { MacSilentLine().id("silent") }
                    }
                    Color.clear.frame(height: 1).id("end")
                        .onAppear { atEnd = true; newBelow = false }
                        .onDisappear { atEnd = false }
    }

    var body: some View {
        let _ = clock
        NavigationStack(path: $store.path) {
            VStack(spacing: 0) {
                ScrollViewReader { scroller in
                    ScrollView {
                        // A plain stack while few lines are drawn: a lazy one, scrolled to its end before its first layout,
                        // hides its rows from VoiceOver at the largest text sizes. Long histories stay lazy.
                        Group {
                            if min(store.lines.count, shown) <= 30 {
                                VStack(spacing: 10) { chatRows }
                            } else {
                                LazyVStack(spacing: 10) { chatRows }
                            }
                        }
                        .padding(.horizontal, 14).padding(.vertical, 12)
                    }
                    .overlay(alignment: .bottom) {
                        if newBelow {
                            Button {
                                newBelow = false
                                move { scroller.scrollTo("end", anchor: .bottom) }
                            } label: {
                                Label(t("New messages", "Neue Nachrichten"), systemImage: "arrow.down").font(.footnote.weight(.semibold))
                                    .foregroundStyle(Desk.onAccent).padding(.horizontal, 14).padding(.vertical, 10)
                                    .background(Desk.accent, in: Capsule())
                            }
                            .padding(.bottom, 8).accessibilityIdentifier("new-messages")
                        }
                    }
                    .scrollDismissesKeyboard(.interactively)
                    // Short chats do not scroll: a tap or a downward swipe on the chat closes the keyboard all the same.
                    .simultaneousGesture(TapGesture().onEnded { typing = false })
                    .simultaneousGesture(DragGesture(minimumDistance: 20).onEnded { value in
                        if value.translation.height > 30 { typing = false }
                    })
                    .refreshable { await store.refresh() }
                    // Followed only from the end of the chat, or after the user's own message; reading older lines, a
                    // button says that something came. Without animation when the user asked for less motion.
                    .onChange(of: store.lines.last?.id) { _, id in
                        if atEnd || store.lines.last?.kind == .user { move { scroller.scrollTo(id, anchor: .bottom) } } else { newBelow = true }
                    }
                    .onChange(of: store.thinking) { _, on in if on, atEnd { move { scroller.scrollTo("thinking", anchor: .bottom) } } }
                    // A new question is always brought into view: it waits for the user.
                    .onChange(of: store.approvals.last?.id) { _, id in if let id { move { scroller.scrollTo(id, anchor: .bottom) } } }
                    // A tap on "waits for you" in the squad: that question, in view.
                    .onChange(of: store.focusApproval) { _, id in
                        guard let id else { return }
                        store.focusApproval = nil
                        move { scroller.scrollTo(id, anchor: .center) }
                    }
                    // A tap on an agent in the squad: the name in the field, the keyboard up.
                    .onChange(of: store.prefill) { _, _ in takePrefill() }
                    .onAppear {
                        // The chat drawn for the first time by a tap in the squad: the name and the question count too.
                        takePrefill()
                        if let focus = store.focusApproval { store.focusApproval = nil; scroller.scrollTo(focus, anchor: .center); return }
                        // Opened at the very end: a question that waits (below the last line) is in view at once.
                        if let waiting = store.approvals.last?.id { scroller.scrollTo(waiting, anchor: .bottom) }
                        else { scroller.scrollTo(store.lines.last?.id, anchor: .bottom) }
                        #if DEBUG
                        store.benchRendered(drawn: min(shown, store.lines.count))
                        #endif
                    }
                }
                composer
            }
            .background(Desk.canvas)
            .inlineTitle()
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 1) {
                        Text(store.coordinator).font(.callout.weight(.semibold))
                        ConnectionLine()
                    }
                }
            }
            .toolbar {
                // While typing, the button that hides the keyboard sits in the title bar. A bar on top of the keyboard
                // (placement .keyboard) is laid out once with a negative size when the keyboard comes up: "Invalid
                // frame dimension" in the console (report point 55), with or without a Spacer in it.
                ToolbarItem(placement: .primaryAction) {
                    if typing {
                        Button { typing = false } label: { Image(systemName: "keyboard.chevron.compact.down") }
                            .accessibilityLabel(t("Hide keyboard", "Tastatur ausblenden"))
                    } else {
                        // The Mac, notifications, privacy: everything that is set once.
                        Button { store.path = [.settings] } label: { Image(systemName: "gearshape") }
                            .accessibilityLabel(t("Settings", "Einstellungen")).accessibilityIdentifier("open-settings")
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    // The squad at a glance: its faces, with a dot when someone waits for you.
                    Button { store.path = [.squad] } label: { SquadFaces() }
                        .accessibilityLabel(t("Helpers and routines", "Helfer und Routinen")).accessibilityValue(squadSummary)
                        .accessibilityIdentifier("open-squad")
                }
            }
            .navigationDestination(for: PhoneStore.Page.self) { page in
                switch page {
                case .squad: TeamScreen()
                case .settings: SettingsScreen()
                }
            }
            // The squad is taken when the menu is used and handed to the form as it was then: a report of the Mac that
            // comes in while the form is open does not move it (finding I03).
            .sheet(item: $routineDraft) { draft in RoutineSheet(draft: draft) }
            // "Sending …" turns to "Not sent" after half an hour without word: redrawn then, without any other event.
            .task(id: store.outbox.nextChange(store.lines, now: clock)) {
                guard let next = store.outbox.nextChange(store.lines, now: clock) else { return }
                try? await Task.sleep(for: .seconds(max(1, next.timeIntervalSinceNow)))
                if !Task.isCancelled { clock = Date() }
            }
            // A Mac that does not answer a new pairing: the hint appears without any other event.
            .task(id: store.openedAt) {
                guard let opened = store.openedAt, store.heard == nil else { return }
                try? await Task.sleep(for: .seconds(max(0.5, ChatScreen.silentAfter - Date().timeIntervalSince(opened) + 0.2)))
                if !Task.isCancelled { clock = Date() }
            }
            // Leaving the chat (another tab) stops a recording, also a locked one; its text stays as a draft.
            .onDisappear { voice.suspend(); resetHold() }
            // A call broke the recording off: the button is back at rest (its text, if any, waits in the field).
            .onChange(of: voice.interruptions) { resetHold() }
            .alert(t("Microphone", "Mikrofon"), isPresented: Binding(get: { voice.problem != nil }, set: { if !$0 { voice.cancel() } })) {
                // One button: the one that fixes it.
                if voice.problemInSettings {
                    Button(t("Open Settings", "Einstellungen öffnen")) {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }
                } else {
                    Button("OK", role: .cancel) {}
                }
            } message: { Text(voice.problem ?? "") }
        }
    }

    private func move(_ action: () -> Void) {
        if still { action() } else { withAnimation { action() } }
    }

    @ViewBuilder private func menu(for line: ChatLine) -> some View {
        Button { UIPasteboardCopy(line.text) } label: { Label(t("Copy", "Kopieren"), systemImage: "doc.on.doc") }
            .accessibilityIdentifier("menu-copy")
        if line.kind == .user, let team = store.team {
            Button {
                routineDraft = RoutineDraft(task: line.text, squadName: team.project, squadID: team.squad, coordinator: team.coordinator)
            } label: { Label(t("Save as routine", "Als Routine speichern"), systemImage: "clock.arrow.circlepath") }
                .accessibilityIdentifier("menu-save-routine")
        }
    }

    /// A first chat stays calm: who answers, one sentence, and an example waiting grey in the field below.
    private var empty: some View {
        VStack(spacing: 10) {
            MochiAvatar(key: store.coordinatorAvatar, size: 64).accessibilityHidden(true)
            Text(t("Tell \(store.coordinator) what to get done.", "Schreib \(store.coordinator), was erledigt werden soll."))
                .font(.headline.weight(.semibold)).multilineTextAlignment(.center)
            Text(t("It does it on your Mac and gets helpers when needed.", "Er erledigt es auf deinem Mac und holt sich bei Bedarf Helfer."))
                .font(.subheadline).foregroundStyle(Desk.dim).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding(.top, 120).padding(.horizontal, 28)
        .accessibilityElement(children: .combine).accessibilityIdentifier("empty-chat")
    }

    /// Paired a while ago and not a single word from the Mac since.
    private var silentMac: Bool {
        guard store.heard == nil, let opened = store.openedAt else { return false }
        return clock.timeIntervalSince(opened) >= ChatScreen.silentAfter
    }
    static let silentAfter: TimeInterval = 20

    /// The local network is refused and nothing else reaches the Mac: before its first word (it may not use iCloud),
    /// or a Mac that does not read iCloud. A new code would not help; the settings do.
    private var localNetworkBlocks: Bool {
        store.localNetworkDenied && !store.demo && !store.direct && (store.awaitingSquad || store.macCloud == false)
    }

    private var composer: some View {
        // A photo or scan alone can be sent too.
        let empty = draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && files.draft.isEmpty
        let length = draft.trimmingCharacters(in: .whitespacesAndNewlines).count
        return VStack(spacing: 4) {
            if store.storageFailing {
                Label(t("This iPhone cannot save the chat right now (storage full?). Mochi keeps trying.",
                        "Dieses iPhone kann den Chat gerade nicht speichern (Speicher voll?). Mochi versucht es weiter."),
                      systemImage: "exclamationmark.triangle").font(.footnote).foregroundStyle(Desk.warning)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).accessibilityIdentifier("storage-failing")
            }
            if length > ChatLine.maxText - 1000 {
                // Said before sending, and the draft stays: nothing is cut off on the way.
                Text(length > ChatLine.maxText
                     ? t("\(length) of at most \(ChatLine.maxText) characters. Shorten the message to send it.",
                         "\(length) von höchstens \(ChatLine.maxText) Zeichen. Kürze die Nachricht, um sie zu senden.")
                     : t("\(length) of at most \(ChatLine.maxText) characters.", "\(length) von höchstens \(ChatLine.maxText) Zeichen."))
                    .font(.footnote).foregroundStyle(length > ChatLine.maxText ? Desk.warning : Desk.dim)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).accessibilityIdentifier("length-limit")
            }
            if localNetworkBlocks, !store.awaitingSquad {
                // A Mac reached only in the same Wi-Fi, and the Wi-Fi is refused: nothing goes out until it is allowed.
                LocalNetworkHint().frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16)
            }
            if store.awaitingSquad {
                // Right after pairing: nothing goes out before the Mac has said which squad it is in (finding I11).
                Text(t("Waiting for your Mac to say which squad it is in …", "Warte, bis dein Mac sagt, in welchem Squad er ist …"))
                    .font(.footnote).foregroundStyle(Desk.dim).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16)
                    .accessibilityIdentifier("awaiting-squad")
                if localNetworkBlocks {
                    LocalNetworkHint().frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16)
                } else if silentMac {
                    // The Mac never answered this pairing: it may be off, or show a newer code than the one scanned.
                    VStack(alignment: .leading, spacing: 6) {
                        Text(t("No answer from your Mac yet. Is Mochi Squad open there? If it shows a new code by now, connect again with that one.",
                               "Noch keine Antwort von deinem Mac. Ist Mochi Squad dort offen? Zeigt er inzwischen einen neuen Code, verbinde dich mit diesem neu."))
                            .font(.footnote).foregroundStyle(Desk.warning)
                        Button(t("Scan a new code", "Neuen Code scannen")) { store.unpair() }
                            .font(.footnote.weight(.semibold)).accessibilityIdentifier("rescan")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16)
                }
            }
            DraftStrip(files: files)
            composerRow(empty: empty)
        }
        .animation(still ? nil : .spring(response: 0.35, dampingFraction: 0.85), value: files.draft)
    }

    private func composerRow(empty: Bool) -> some View {
        HStack(alignment: .bottom, spacing: 10) {
            if !(voice.listening || holding) { AttachMenu(files: files) }
            Group {
                if voice.listening || holding {
                    RecordingBar(voice: voice, locked: locked, discarding: drag.width < -Self.cancelDistance / 2)
                } else if holdHint {
                    Text(t("Hold the microphone to talk", "Mikrofon zum Sprechen gedrückt halten")).foregroundStyle(Desk.dim)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    TextField(fieldPrompt, text: $draft, axis: .vertical)
                        .lineLimit(1...6).focused($typing)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 11)
            .background(Desk.field, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(voice.listening ? Desk.accent.opacity(0.6) : Desk.edge) }
            if locked && voice.listening {
                // Locked: talk hands-free, then throw it away or send it.
                Button { voice.cancel(); resetHold() } label: {
                    Image(systemName: "trash").font(.body.weight(.semibold)).foregroundStyle(Desk.warning)
                        .frame(width: 44, height: 44).background(Desk.field, in: Circle())
                }
                .accessibilityLabel(t("Discard", "Verwerfen"))
                Button { voice.release(); resetHold() } label: {
                    Image(systemName: "arrow.up").font(.body.weight(.bold)).foregroundStyle(Desk.onAccent)
                        .frame(width: 44, height: 44).background(Desk.accent, in: Circle())
                }
                .buttonStyle(.press)
                .accessibilityLabel(t("Send", "Senden"))
            } else if empty || voice.listening || holding {
                micButton
            } else {
                Button {
                    if store.send(draft) { draft = "" }
                    typing = false
                } label: {
                    Image(systemName: "arrow.up").font(.body.weight(.bold)).foregroundStyle(Desk.onPrimary)
                        .frame(width: 44, height: 44).background(Desk.primary, in: Circle())
                }
                .buttonStyle(.press)
                .disabled(store.awaitingSquad || draft.trimmingCharacters(in: .whitespacesAndNewlines).count > ChatLine.maxText)
                .accessibilityLabel(t("Send", "Senden"))
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(Desk.canvas)
    }

    /// Nothing typed: hold to talk, let go to send. Slide left to cancel, slide up to keep talking without holding.
    private var micButton: some View {
        let active = holding || voice.listening
        return ZStack(alignment: .top) {
            if holding && !locked {
                // Where to slide to lock: fills as the finger moves up.
                VStack(spacing: 4) {
                    Image(systemName: drag.height < -Self.lockDistance / 2 ? "lock.fill" : "lock.open")
                    Image(systemName: "chevron.up").font(.caption2)
                }
                .font(.footnote.weight(.semibold)).foregroundStyle(Desk.dim)
                .frame(width: 40, height: 64).background(Desk.card, in: Capsule())
                .offset(y: -78)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            // The symbol keeps a size that fits the circle at every text size (at the largest sizes it grew past it and
            // its dark parts vanished on the dark ground); the circle is a full 44 pt target.
            Image(systemName: "mic.fill").font(.system(size: 18, weight: .bold))
                .foregroundStyle(active ? Desk.onAccent : Desk.onPrimary)
                .frame(width: 44, height: 44).background(active ? Desk.accent : Desk.primary, in: Circle())
                // With "Reduce Motion" the held button does not grow; the colour already says it records.
                .scaleEffect(holding && !still ? 1.35 : 1)
                .offset(x: holding ? min(0, drag.width) : 0, y: holding ? min(0, drag.height) : 0)
        }
        .frame(width: 44, height: 44)
        .contentShape(Circle())
        .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { value in
                if !holding {
                    holding = true; locked = false; holdHint = false; pressedAt = Date()
                    typing = false
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    voice.start({ if !store.send($0) { draft = $0 } }, interrupted: { draft = $0 }, held: true, team: store.team)
                }
                guard !locked else { return }
                drag = value.translation
                if value.translation.height < -Self.lockDistance, abs(value.translation.width) < Self.cancelDistance / 2 {
                    locked = true
                    drag = .zero
                    UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
                }
            }
            .onEnded { value in
                guard holding else { return }
                holding = false
                if locked { drag = .zero; return }
                if value.translation.width < -Self.cancelDistance {
                    voice.cancel()
                    UINotificationFeedbackGenerator().notificationOccurred(.warning)
                } else if Date().timeIntervalSince(pressedAt) < 0.35 {
                    // Only a tap: show how it works instead of sending half a word.
                    voice.cancel()
                    holdHint = true
                    Task { try? await Task.sleep(for: .seconds(2.5)); holdHint = false }
                } else {
                    voice.release()
                }
                resetHold()
            })
        .animation(still ? nil : .spring(response: 0.25, dampingFraction: 0.8), value: holding)
        .animation(still ? nil : .interactiveSpring, value: drag)
        // VoiceOver cannot hold and slide: a double tap starts, another one sends. Until then it records like a locked
        // recording: neither a pause nor the recogniser's last word sends anything (it would land in the input field).
        .accessibilityElement()
        .accessibilityLabel(voice.listening ? t("Stop and send", "Stoppen und senden") : t("Talk", "Sprechen"))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            if voice.listening { voice.release() } else { voice.start({ if !store.send($0) { draft = $0 } }, interrupted: { draft = $0 }, held: true, team: store.team) }
        }
        .accessibilityAction(named: t("Discard recording", "Aufnahme verwerfen")) { if voice.listening { voice.cancel() } }
    }

    private func resetHold() {
        holding = false
        locked = false
        drag = .zero
    }
}

/// The input line while recording, like a voice message: one fixed line with a pulsing dot and the time, then
/// the hint to slide (while held) or the live waveform (once locked). The words show up as the sent message.
struct RecordingBar: View {
    @ObservedObject var voice: Voice
    let locked: Bool
    let discarding: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { context in
            HStack(spacing: 10) {
                Circle().fill(Color.red).frame(width: 9, height: 9)
                    .opacity(reduceMotion || Int(context.date.timeIntervalSinceReferenceDate * 2) % 2 == 0 ? 1 : 0.25)
                Text(elapsed(at: context.date)).font(.body.monospacedDigit()).foregroundStyle(Desk.text)
                if locked {
                    waveform
                } else {
                    Spacer(minLength: 0)
                    Label(discarding ? t("Let go to discard", "Loslassen zum Verwerfen") : t("Slide to cancel", "Wischen zum Abbrechen"),
                          systemImage: discarding ? "trash" : "chevron.left")
                        .font(.subheadline).foregroundStyle(discarding ? Desk.warning : Desk.dim).lineLimit(1)
                    Spacer(minLength: 0)
                }
            }
        }
        .frame(height: 22)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(t("Recording", "Aufnahme läuft"))
    }

    /// Drawn into whatever room is left, newest on the right: as many bars as fit, so the input line never gets
    /// wider than the screen (a row of fixed bars did, and pushed the whole chat a little wider while recording).
    private var waveform: some View {
        Canvas { context, size in
            let step: CGFloat = 5, width: CGFloat = 3
            let count = min(voice.levels.count, Int((size.width + step - width) / step))
            for (index, level) in voice.levels.suffix(count).reversed().enumerated() {
                let height = max(3, size.height * level)
                let x = size.width - width - CGFloat(index) * step
                let bar = CGRect(x: x, y: (size.height - height) / 2, width: width, height: height)
                context.fill(Capsule().path(in: bar), with: .color(Desk.accent.opacity(0.85)))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: 20)
    }

    private func elapsed(at now: Date) -> String {
        let seconds = Int(now.timeIntervalSince(voice.startedAt ?? now))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}

struct Bubble: View {
    let line: ChatLine
    let avatar: String
    /// For the user's own messages: where the message is.
    let receipt: Outbox.State?
    let retry: () -> Void
    var discard: () -> Void = {}
    /// The names of the files this own message took along (the Mac's copy of the line has none).
    var sentFiles: [String]? = nil

    /// The text of an own message and the files it took along. The Mac's copy of the line lists the files under a
    /// marker of its own; they show as files, not as text (finding B30).
    static func userParts(_ line: ChatLine, sent: [String]?) -> (text: String, files: [String]) {
        var text = line.text
        var listed = [String]()
        for marker in ["\n\n[Attachments in the project folder]\n", "\n\n[Anhänge im Projektordner]\n"] {
            guard let range = text.range(of: marker) else { continue }
            listed = text[range.upperBound...].split(separator: "\n").map { line in
                let path = line.hasPrefix("- ") ? String(line.dropFirst(2)) : String(line)
                return URL(fileURLWithPath: path).lastPathComponent
            }.filter { !$0.isEmpty }
            text = String(text[..<range.lowerBound])
            break
        }
        let names = (line.files ?? []).isEmpty ? (sent ?? []).isEmpty ? listed : sent! : line.files!
        return (text, names)
    }

    var body: some View {
        switch line.kind {
        case .notice:
            // The app's own notices in the phone's language, where the Mac sent what they say (finding I18).
            Text(line.shown(t)).font(.footnote).foregroundStyle(Desk.dim).multilineTextAlignment(.center)
                .padding(.horizontal, 14).padding(.vertical, 8).background(Desk.card.opacity(0.6), in: Capsule())
                .frame(maxWidth: .infinity)
        case .user:
            let parts = Self.userParts(line, sent: sentFiles)
            VStack(alignment: .trailing, spacing: 4) {
                // No text selection on own messages: a long press opens their menu ("Save as routine"), also at the
                // largest text sizes (finding B09); "Copy" is in that menu.
                VStack(alignment: .trailing, spacing: 6) {
                    if !parts.text.isEmpty { Text(parts.text).font(.callout).foregroundStyle(.white).accessibilityIdentifier("user-message") }
                    ForEach(Array(parts.files.prefix(ChatLine.maxFiles).enumerated()), id: \.offset) { _, name in
                        Label(name, systemImage: "paperclip").font(.footnote.weight(.medium)).foregroundStyle(.white)
                            .lineLimit(1).truncationMode(.middle)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(.white.opacity(0.16), in: Capsule())
                            .accessibilityLabel(t("Attachment: \(name)", "Anhang: \(name)"))
                            .accessibilityIdentifier("sent-file")
                    }
                }
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Desk.bubble, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                if receipt == .failed || receipt == .refused || receipt == .lost {
                    // No word from the Mac (or it did not or could not pass the message on): the user decides, nothing
                    // goes again by itself.
                    HStack(spacing: 14) {
                        Button(action: retry) {
                            Label(receipt == .failed ? t("Not sent · try again", "Nicht gesendet · nochmal")
                                                     : t("Not passed on · send again", "Nicht weitergegeben · nochmal"), systemImage: "exclamationmark.circle")
                        }
                        .accessibilityIdentifier("receipt-retry")
                        Button(t("Discard", "Verwerfen"), role: .destructive, action: discard)
                    }
                    .font(.caption).foregroundStyle(Desk.warning)
                } else if let receipt {
                    status(receipt)
                }
            }
            .frame(maxWidth: .infinity, alignment: .trailing).padding(.leading, 50)
        case .coordinator:
            HStack(alignment: .bottom, spacing: 8) {
                MochiAvatar(key: avatar, size: 28, round: true).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 6) {
                    // Like on the Mac: the coordinator's words stand on the background, without a bubble.
                    Text(RenderedText.markdown(line)).font(.callout).lineSpacing(2).textSelection(.enabled)
                        .padding(.vertical, 4)
                    // Files the answer shows on the Mac: only their names come along, the files stay on the Mac.
                    ForEach(Array((line.files ?? []).prefix(ChatLine.maxFiles).enumerated()), id: \.offset) { _, name in
                        MacFileCard(line: line, name: name)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding(.trailing, 40)
        }
    }
}

extension Bubble {
    /// The coordinator's answers with their Markdown (bold, links, code) read once per line, not on every redraw.
enum RenderedText {
    private final class Box { let text: AttributedString; init(_ text: AttributedString) { self.text = text } }
    private static let cache: NSCache<NSUUID, Box> = { let cache = NSCache<NSUUID, Box>(); cache.countLimit = 400; return cache }()

    static func markdown(_ line: ChatLine) -> AttributedString {
        if let box = cache.object(forKey: line.id as NSUUID) { return box.text }
        let text = parse(line.text)
        cache.setObject(Box(text), forKey: line.id as NSUUID)
        return text
    }

    /// Inline Markdown with line breaks kept, as the answer reads on the Mac; plain text if it is no valid Markdown.
    static func parse(_ text: String) -> AttributedString {
        (try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace,
                                                              failurePolicy: .returnPartiallyParsedIfPossible)))
            ?? AttributedString(text)
    }
}

/// The time it was written and where it is now, like in a messenger: one tick delivered, two blue ticks read.
    @ViewBuilder func status(_ receipt: Outbox.State) -> some View {
        let time = { (date: Date?) in date.map { " " + $0.formatted(date: .omitted, time: .shortened) } ?? "" }
        HStack(spacing: 4) {
            Text(line.time.formatted(date: .omitted, time: .shortened))
            Text("·")
            switch receipt {
            case .sending:
                Image(systemName: "clock")
                Text(t("Sending …", "Wird gesendet …"))
            case .delivered(let at):
                Image(systemName: "checkmark")
                Text(t("Delivered", "Zugestellt") + time(at))
            case .read(let at):
                Image(systemName: "checkmark").overlay(alignment: .leading) { Image(systemName: "checkmark").offset(x: 4) }
                    .padding(.trailing, 4).foregroundStyle(Desk.accent)
                Text(t("Read", "Gelesen") + time(at))
            case .failed, .refused, .lost:
                EmptyView()
            }
        }
        .font(.caption2).foregroundStyle(Desk.dim)
        .accessibilityElement(children: .combine)
    }
}

/// The coordinator is working on an answer.
struct Thinking: View {
    let avatar: String
    var name = "Mochi"
    /// What the coordinator is doing right now, newest last (from Macs that send it).
    var steps: [String] = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            dots
            // The latest steps as a quiet list, as on the Mac: the newest one bright, the older ones fading.
            if !steps.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(steps.suffix(3).enumerated()), id: \.offset) { index, step in
                        let latest = index == min(steps.count, 3) - 1
                        HStack(spacing: 8) {
                            Circle().fill(latest ? Desk.accent : Desk.edge).frame(width: 6, height: 6)
                            Text(step).font(.footnote).foregroundStyle(latest ? Desk.text : Desk.dim).lineLimit(1)
                        }
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
                .padding(.leading, 40)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: steps)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("work-steps")
            }
        }
    }

    private var dots: some View {
        HStack(alignment: .bottom, spacing: 8) {
            MochiAvatar(key: avatar, size: 28, working: true, round: true).accessibilityHidden(true)
            // Driven by the clock, so the dots keep bouncing for as long as the answer takes.
            TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
                let time = context.date.timeIntervalSinceReferenceDate
                HStack(spacing: 5) {
                    ForEach(0..<3) { index in
                        let wave = max(0, sin(time * 5 - Double(index) * 0.9))
                        Circle().fill(Desk.dim).frame(width: 7, height: 7)
                            .opacity(reduceMotion ? 0.6 : 0.35 + 0.65 * wave)
                            .offset(y: reduceMotion ? 0 : -3 * wave)
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 14).background(Desk.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            Text(steps.isEmpty ? t("\(name) is thinking …", "\(name) denkt nach …") : t("\(name) is working …", "\(name) arbeitet …"))
                .font(.caption).foregroundStyle(Desk.dim).padding(.bottom, 12)
            Spacer()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(steps.isEmpty ? t("\(name) is thinking", "\(name) denkt nach") : t("\(name) is working", "\(name) arbeitet"))
    }
}

/// A question of an agent's program, answered right here.
/// Up to three faces of the squad, overlapping, with an orange dot when someone waits for an answer.
struct SquadFaces: View {
    @EnvironmentObject private var store: PhoneStore
    var body: some View {
        let members = Array((store.team?.members ?? []).prefix(3))
        HStack(spacing: -9) {
            if members.isEmpty {
                Image(systemName: "person.3").font(.body)
            } else {
                ForEach(Array(members.enumerated()), id: \.element.id) { index, member in
                    MochiAvatar(key: member.avatar, size: 26, round: true)
                        .overlay(Circle().strokeBorder(Desk.canvas, lineWidth: 2))
                        .zIndex(Double(3 - index))
                }
            }
        }
        .overlay(alignment: .topTrailing) {
            if !store.approvals.isEmpty {
                Circle().fill(Desk.warning).frame(width: 9, height: 9).overlay(Circle().strokeBorder(Desk.canvas, lineWidth: 1.5))
                    .offset(x: 3, y: -2)
            }
        }
        .padding(.vertical, 2)
    }
}

/// In the chat when a message waits and the Mac gives no sign of life: what is going on, and that nothing is lost.
struct MacSilentLine: View {
    @EnvironmentObject private var store: PhoneStore
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "moon.zzz.fill").font(.subheadline).foregroundStyle(Desk.warning)
            Text(text).font(.footnote).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12).background(Desk.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine).accessibilityIdentifier("mac-silent")
    }
    private var text: String {
        if store.macCloud == false {
            return t("\(store.macName) can only be reached in the same Wi-Fi. Your message waits and goes out when you are back there.",
                     "\(store.macName) ist nur im selben WLAN erreichbar. Deine Nachricht wartet und geht raus, sobald du wieder dort bist.")
        }
        return t("\(store.macName) is asleep or offline. Your message waits and goes out as soon as it is back.",
                 "\(store.macName) schläft oder ist offline. Deine Nachricht wartet und geht raus, sobald er wieder da ist.")
    }
}

struct ApprovalCard: View {
    let approval: Approval
    @Environment(\.dynamicTypeSize) private var typeSize
    @EnvironmentObject private var store: PhoneStore
    @State private var sending: String?
    @State private var failed = false
    @State private var lastKey: String?
    /// A long text opens in full on request: nothing to decide on stays hidden behind a cut.
    @State private var expanded = false
    /// Redrawn when the wait for the Mac's word on a sent answer ends (two minutes), without any other event (I15).
    @State private var clock = Date()

    @ViewBuilder private func answerButton(_ option: Approval.Option, centered: Bool) -> some View {
        // The main answer is blue as on the Mac. A careful decision has no highlighted answer: both are read
        // before one is chosen, and its "yes" is drawn in the warning colour.
        let primary = !caution && (option.allow == true || (approval.allowOption == nil && option.id == approval.options.first?.id))
        Button { send(option.key) } label: {
            HStack {
                VStack(alignment: centered ? .center : .leading, spacing: 1) {
                    Text(option.label).font(.body.weight(.semibold))
                    if let detail = option.detail { Text(detail).font(.caption2).opacity(0.7).lineLimit(2) }
                }
                if !centered { Spacer(minLength: 0) }
                if sending == option.key { ProgressView().controlSize(.small) }
            }
            .foregroundStyle(primary ? Desk.onAccent : (caution && option.id == approval.options.first?.id ? Desk.warning : Desk.text))
            .padding(.horizontal, 16).padding(.vertical, 13).frame(maxWidth: .infinity, alignment: centered ? .center : .leading)
            .background(primary ? Desk.accent : Desk.field, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(sending != nil && sending != option.key ? 0.45 : 1)
        }
        .buttonStyle(.press).disabled(sending != nil || store.isAnswering(approval))
        .accessibilityIdentifier("approval-\(option.allow == true ? "allow" : option.allow == false ? "deny" : option.key)")
    }

    private func send(_ key: String) {
        sending = key
        lastKey = key
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        Task {
            let ok = await store.answer(approval.id, option: key)
            UINotificationFeedbackGenerator().notificationOccurred(ok ? .success : .error)
            if !ok { failed = true }
            sending = nil
        }
    }

    private var caution: Bool { approval.caution == true }
    private var tint: Color { caution ? Desk.warning : Desk.accent }
    /// Longer than this, the text shows its start and a button for the rest.
    private var context: String { approval.shownContext(t) }
    private var long: Bool { context.count > 600 || context.split(separator: "\n", omittingEmptySubsequences: false).count > 10 }

    /// What the user chose, in a few words, while the answer is on its way: the card has done its job.
    private var answered: (text: String, allowed: Bool?)? {
        guard approval.complete, store.isAnswering(approval) else { return nil }
        guard let key = lastKey, let option = approval.options.first(where: { $0.key == key }) else {
            return (t("Answer sent", "Antwort gesendet"), nil)
        }
        if option.allow == true { return (t("Allowed · \(approval.agent) goes on", "Erlaubt · \(approval.agent) macht weiter"), true) }
        if option.allow == false { return (t("Denied · \(approval.agent) does not do it", "Abgelehnt · \(approval.agent) lässt es"), false) }
        return (option.label + " · " + t("sent to your Mac", "an deinen Mac gesendet"), nil)
    }

    var body: some View {
        let _ = clock
        return Group {
            if let answered { answeredLine(answered) } else { card }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: answered?.text)
        .alert(t("Couldn’t send to your Mac", "Mac nicht erreicht"), isPresented: $failed) {
            Button(t("Send again", "Nochmal senden")) { if let key = lastKey { send(key) } }
            // The question stays open here and on the Mac; it can be answered once the Mac is back.
            Button(t("Not now", "Später"), role: .cancel) {}
        } message: { Text(t("Your answer did not arrive, your Mac is not reachable right now.", "Deine Antwort kam nicht an, dein Mac ist gerade nicht erreichbar.")) }
    }

    private func answeredLine(_ answered: (text: String, allowed: Bool?)) -> some View {
        HStack(spacing: 10) {
            MochiAvatar(key: approval.avatar, size: 26, round: true)
            Image(systemName: answered.allowed == false ? "xmark.circle.fill" : "checkmark.circle.fill")
                .foregroundStyle(answered.allowed == false ? Desk.dim : Desk.success)
            Text(answered.text).font(.subheadline.weight(.medium)).lineLimit(2)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 11)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .transition(.opacity.combined(with: .scale(scale: 0.97, anchor: .top)))
        .accessibilityElement(children: .combine).accessibilityIdentifier("approval-answered")
        .task(id: store.answering[approval.id]) {
            guard let sent = store.answering[approval.id] else { return }
            try? await Task.sleep(for: .seconds(max(1, PhoneStore.answerWait - Date().timeIntervalSince(sent) + 0.5)))
            if !Task.isCancelled { clock = Date() }
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                MochiAvatar(key: approval.avatar, size: 38, round: true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(approval.headline).font(.headline).fixedSize(horizontal: false, vertical: true)
                    // The command below says what is asked; only a suggestion keeps its line ("nothing happens until …").
                    if approval.isIdea {
                        Text(approval.subline).font(.subheadline).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 0)
            }
            if let folder = approval.folder {
                // The whole path: two squads' folders can have the same name.
                Text(folder).font(.footnote.monospaced()).foregroundStyle(Desk.text.opacity(0.85)).textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12).background(Desk.canvas.opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            if !context.isEmpty {
                // Everything there is to decide on can be read here: a suggestion in full ("Do it" sends exactly this
                // task), a long command or plan after "Show all".
                VStack(alignment: .leading, spacing: 8) {
                    Text(context).font(approval.isIdea ? .callout : .footnote.monospaced()).foregroundStyle(Desk.text.opacity(0.85))
                        .lineLimit(approval.isIdea || expanded || !long ? nil : 10)
                        .textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                    if long, !approval.isIdea {
                        Button(expanded ? t("Show less", "Weniger zeigen") : t("Show all", "Alles zeigen")) { expanded.toggle() }
                            .font(.footnote.weight(.semibold))
                    }
                }
                .padding(12).background(Desk.canvas.opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            if !approval.complete {
                // The Mac could not send all of it: deciding on a part is no decision.
                Label(t("Too long for the iPhone. Answer this question on your Mac.", "Zu lang für das iPhone. Beantworte diese Frage auf deinem Mac."),
                      systemImage: "laptopcomputer").font(.subheadline).foregroundStyle(Desk.warning)
            } else if store.isAnswering(approval) {
                // Sent, not yet taken: the card stays until the Mac's next list closes the question (or brings it back).
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text(t("Your answer is on its way to your Mac …", "Deine Antwort ist unterwegs zu deinem Mac …")).font(.subheadline).foregroundStyle(Desk.dim)
                }
            }
            let options = approval.complete ? approval.options : []
            // Two short answers sit side by side, the main one on the right as in iOS; anything longer stacks.
            let paired = !typeSize.isAccessibilitySize && options.count == 2 && options.allSatisfy { $0.detail == nil && $0.label.count <= 18 }
            let layout = paired ? AnyLayout(HStackLayout(spacing: 10)) : AnyLayout(VStackLayout(spacing: 10))
            layout {
                ForEach(paired ? options.reversed() : options) { option in
                    answerButton(option, centered: paired)
                }
            }
        }
        .padding(16)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(caution ? Desk.warning.opacity(0.4) : tint.opacity(0.18)) }
        .transition(.opacity.combined(with: .scale(scale: 0.98, anchor: .top)))
        .task(id: store.answering[approval.id]) {
            guard let sent = store.answering[approval.id] else { return }
            try? await Task.sleep(for: .seconds(max(1, PhoneStore.answerWait - Date().timeIntervalSince(sent) + 0.5)))
            if !Task.isCancelled { clock = Date() }
        }
    }
}

/// What "Save as routine" was used on: the task and the squad shown at that moment, fixed for the form.
struct RoutineDraft: Identifiable {
    let id = UUID()
    let task: String
    let squadName: String
    let squadID: String?
    let coordinator: String
}

/// A task from the chat becomes a routine: the coordinator does it again at the chosen time.
struct RoutineSheet: View {
    /// The task and the squad as they were when the menu was used: the routine is made for that squad. If the Mac
    /// reports another squad while the form is open, the form says so and does not save (finding I03).
    let draft: RoutineDraft
    @EnvironmentObject private var store: PhoneStore
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var time = Calendar.current.date(bySettingHour: 8, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var days = Set(1...7)
    @State private var saving = false
    @State private var failed = false
    @Environment(\.dynamicTypeSize) private var typeSize
    private let names = t("Mo Tu We Th Fr Sa Su", "Mo Di Mi Do Fr Sa So").split(separator: " ").map(String.init)

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(t("What should \(draft.coordinator) do?", "Was soll \(draft.coordinator) tun?"), text: $text, axis: .vertical).lineLimit(2...8)
                } header: { Text(t("Task", "Auftrag")) } footer: {
                    // The same limit as on the Mac, said before saving instead of cutting the task afterwards.
                    if tooLong {
                        Text(t("At most \(TeamSnapshot.maxRoutineTask) characters; this task has \(trimmed.count). Shorten it to save it.",
                               "Höchstens \(TeamSnapshot.maxRoutineTask) Zeichen; dieser Auftrag hat \(trimmed.count). Kürze ihn, um ihn zu speichern."))
                            .foregroundStyle(Desk.warning)
                    }
                }
                Section {
                    Text(draft.squadName).accessibilityIdentifier("routine-squad")
                } header: { Text(t("Squad", "Squad")) } footer: {
                    if moved {
                        Text(t("Your Mac is in another squad now (“\(store.team?.project ?? "")”). This routine was meant for “\(draft.squadName)”, so it is not saved. Close the form and open it again in the new squad.",
                               "Dein Mac ist jetzt in einem anderen Squad („\(store.team?.project ?? "")“). Diese Routine war für „\(draft.squadName)“ gedacht und wird darum nicht gespeichert. Schließ das Formular und öffne es im neuen Squad noch einmal."))
                            .foregroundStyle(Desk.warning).accessibilityIdentifier("routine-moved")
                    }
                }
                Section {
                    DatePicker(t("Time", "Uhrzeit"), selection: $time, displayedComponents: .hourAndMinute)
                    // Seven in a row at usual sizes; with large text two columns with whole names, so every day stays
                    // readable. Chosen days carry a check mark (not only a colour) and say "selected" to VoiceOver.
                    let large = typeSize.isAccessibilitySize
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: large ? 2 : 7), spacing: 6) {
                        ForEach(1...7, id: \.self) { day in
                            let on = days.contains(day)
                            Button {
                                if on, days.count > 1 { days.remove(day) } else { days.insert(day) }
                            } label: {
                                HStack(spacing: 4) {
                                    if on, large { Image(systemName: "checkmark").font(.caption.weight(.bold)) }
                                    Text(large ? RoutineWording.dayName(day, t) : names[day - 1])
                                        .font(.caption.weight(on ? .semibold : .regular)).lineLimit(1).minimumScaleFactor(0.7)
                                }
                                .foregroundStyle(on ? Desk.onPrimary : Desk.dim)
                                .frame(maxWidth: .infinity).frame(minHeight: 44)
                                .background(on ? Desk.primary : Desk.field, in: Capsule())
                                .overlay(alignment: .topTrailing) {
                                    if on, !large {
                                        Image(systemName: "checkmark.circle.fill").font(.system(size: 9, weight: .bold))
                                            .foregroundStyle(Desk.onPrimary).offset(x: -3, y: 3)
                                    }
                                }
                            }
                            .buttonStyle(.press)
                            .accessibilityLabel(RoutineWording.dayName(day, t))
                            .accessibilityIdentifier(names[day - 1])
                            .accessibilityAddTraits(on ? .isSelected : [])
                            .accessibilityHint(on && days.count == 1 ? t("At least one day stays chosen.", "Mindestens ein Tag bleibt gewählt.") : "")
                        }
                    }
                } header: { Text(t("When", "Wann")) } footer: {
                    Text(t("\(draft.coordinator) does this on your Mac at that time, even when Mochi Squad is closed. The result comes here.",
                           "\(draft.coordinator) erledigt das zu dieser Zeit auf deinem Mac, auch wenn Mochi Squad geschlossen ist. Das Ergebnis kommt hierher."))
                }
            }
            .navigationTitle(t("New routine", "Neue Routine")).inlineTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(t("Cancel", "Abbrechen")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(t("Save", "Speichern")) {
                        if store.needsConsent { store.askConsent = true; return }
                        saving = true
                        let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
                        Task {
                            // The form's id is the request's: pressing Save again here (its answer got lost) makes no
                            // second routine on the Mac.
                            let ok = await store.saveRoutine(task: trimmed, hour: parts.hour ?? 8, minute: parts.minute ?? 0,
                                                             days: days.count == 7 ? [] : days.sorted(), squad: (draft.squadName, draft.squadID),
                                                             op: draft.id)
                            saving = false
                            if ok { dismiss() } else { failed = true }
                        }
                    }.disabled(saving || trimmed.isEmpty || tooLong || moved)
                }
            }
            .alert(t("Couldn’t send to your Mac", "Mac nicht erreicht"), isPresented: $failed) { Button("OK") {} }
            .onAppear {
                text = draft.task
                #if DEBUG
                store.fixtureSheetAppeared()
                #endif
            }
        }
        .presentationDetents([.medium, .large])
    }

    /// The Mac reports another squad than the one the form was opened for.
    private var moved: Bool {
        guard let team = store.team else { return false }
        return draft.squadID.map { team.squad != $0 } ?? (team.project != draft.squadName)
    }

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var tooLong: Bool { trimmed.count > TeamSnapshot.maxRoutineTask }
}

func UIPasteboardCopy(_ text: String) {
    #if os(iOS)
    UIPasteboard.general.string = text
    #endif
}

// MARK: Team

struct TeamScreen: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @EnvironmentObject private var store: PhoneStore

    var body: some View {
            List {
                if let team = store.team {
                    let waiting = Set(store.approvals.map(\.agent))
                    // Whoever waits for you on top, then who is working, then the rest.
                    let order: (TeamSnapshot.Member) -> Int = { waiting.contains($0.name) ? -1 : $0.working ? 1 : 2 }
                    let sorted: ([TeamSnapshot.Member]) -> [TeamSnapshot.Member] = { list in
                        list.enumerated().sorted { (order($0.element), $0.offset) < (order($1.element), $1.offset) }.map(\.element)
                    }
                    let helpers = sorted(team.members.filter { $0.helper == true && !$0.coordinator })
                    let agents = sorted(team.members.filter { $0.helper != true && !$0.coordinator })
                    Section {
                        ForEach(team.members.filter(\.coordinator)) { row($0, waits: waiting.contains($0.name)) }
                    } header: {
                        Text(team.project)
                    }
                    Section {
                        if helpers.isEmpty {
                            Text(t("No helper is working right now. \(team.coordinator) gets some by itself when there is something bigger to do.",
                                   "Gerade arbeitet kein Helfer. \(team.coordinator) holt sich welche, sobald es etwas Größeres zu tun gibt."))
                                .font(.subheadline).foregroundStyle(Desk.dim).accessibilityIdentifier("no-helpers")
                        } else {
                            ForEach(helpers) { row($0, waits: waiting.contains($0.name)) }
                        }
                    } header: {
                        Text(t("Helpers", "Helfer"))
                    } footer: {
                        if !helpers.isEmpty {
                            Text(t("\(team.coordinator) started them and checks their work. Tap one to tell \(team.coordinator) something for it.",
                                   "\(team.coordinator) hat sie gestartet und prüft ihre Arbeit. Tipp einen an, um \(team.coordinator) etwas für ihn mitzugeben."))
                        }
                    }
                    // Agents the user set up on the Mac: only when there are any.
                    if !agents.isEmpty {
                        Section {
                            ForEach(agents) { row($0, waits: waiting.contains($0.name)) }
                        } header: {
                            Text(t("Your own agents", "Deine eigenen Agenten"))
                        } footer: {
                            Text(t("Tap one to write to it. \(team.coordinator) hands the task on.", "Tipp einen an, um ihm zu schreiben. \(team.coordinator) gibt die Aufgabe weiter."))
                        }
                    }
                    RoutinesSection()
                } else {
                    waiting
                }
            }
            .refreshable { await store.refresh() }
            .navigationTitle(t("Helpers", "Helfer"))
    }

    /// One of the squad: its mochi, name, role or latest step, and whether it works or waits for the user.
    private func row(_ member: TeamSnapshot.Member, waits: Bool) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(spacing: 14))
        return Button {
            // Who waits: to the question. Anyone else: to the chat, the name already in the field.
            if waits { store.showQuestion(of: member.name) }
            else if member.coordinator { store.path = [] }
            else { store.write(to: member.name) }
        } label: {
            layout {
                MochiAvatar(key: member.avatar, size: 36, working: member.working).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(member.name).font(.body.weight(.semibold))
                    if member.working, let step = member.steps?.last {
                        Text(step).font(.subheadline).foregroundStyle(Desk.dim).lineLimit(1)
                    } else {
                        Text(member.job).font(.subheadline).foregroundStyle(Desk.dim)
                    }
                }
                if !typeSize.isAccessibilitySize { Spacer() }
                if waits {
                    Label(t("waits for you", "wartet auf dich"), systemImage: "hand.raised.fill").labelStyle(StatusLabel()).foregroundStyle(Desk.warning)
                } else if member.working {
                    Label(t("working", "arbeitet"), systemImage: "circle.fill").labelStyle(StatusLabel()).foregroundStyle(Desk.working)
                } else {
                    Text(t("idle", "frei")).font(.footnote).foregroundStyle(Desk.faint)
                }
            }
            .padding(.vertical, 1).contentShape(Rectangle())
        }
        .buttonStyle(.press).foregroundStyle(Desk.text)
        .listRowBackground(waits ? Desk.warning.opacity(0.14) : nil)
        .accessibilityHint(waits ? t("Opens the question in the chat", "Öffnet die Frage im Chat")
                           : member.coordinator ? t("Opens the chat", "Öffnet den Chat")
                           : t("Writes to \(member.name) in the chat", "Schreibt \(member.name) im Chat"))
        .accessibilityIdentifier("member-\(member.name)")
    }

    private var waiting: some View {
        VStack(spacing: 10) {
            ProgressView()
            Text(t("Waiting for your Mac …", "Warte auf deinen Mac …")).foregroundStyle(Desk.dim)
        }.frame(maxWidth: .infinity).padding(.vertical, 40).listRowBackground(Color.clear)
    }
}

/// In the chat, under Mochi's own "is thinking": the helpers it started, while they work. One line each with what
/// it is doing; a tap opens the list of all of them.
struct HelpersAtWork: View {
    @EnvironmentObject private var store: PhoneStore

    var body: some View {
        let helpers = (store.team?.members ?? []).filter { $0.helper == true && $0.working && !$0.coordinator }
        if !helpers.isEmpty {
            Button { store.path = [.squad] } label: {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(helpers) { helper in
                        HStack(spacing: 10) {
                            MochiAvatar(key: helper.avatar, size: 26, working: true).accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 1) {
                                (Text(helper.name).font(.footnote.weight(.semibold)).foregroundColor(Desk.text)
                                 + Text("  " + helper.job).font(.footnote).foregroundColor(Desk.dim)).lineLimit(1)
                                Text(helper.steps?.last ?? t("is working …", "arbeitet …")).font(.caption).foregroundStyle(Desk.faint).lineLimit(1)
                            }
                            Spacer(minLength: 0)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.horizontal, 14).padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Desk.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.press)
            .accessibilityHint(t("Shows all helpers", "Zeigt alle Helfer"))
            .accessibilityIdentifier("helpers-at-work")
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct StatusLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 5) {
            configuration.icon.font(.system(size: 7))
            configuration.title.font(.footnote.weight(.medium))
        }
    }
}

// MARK: Routines

/// The squad's routines, below its members: started from here, set up on the Mac or from a message in the chat.
struct RoutinesSection: View {
    @EnvironmentObject private var store: PhoneStore
    @State private var starting = Set<String>()
    @State private var failed = false
    @State private var notRun: String?

    var body: some View {
            Section(t("Routines", "Routinen")) {
                if let routines = store.team?.routines, !routines.isEmpty {
                    ForEach(routines) { routine in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(routine.agent).font(.body.weight(.semibold))
                                Text("· " + routine.summary).font(.subheadline).foregroundStyle(Desk.dim)
                                Spacer()
                            }
                            Text(routine.task).font(.subheadline).foregroundStyle(Desk.dim)
                            let state = status(of: routine)
                            Button {
                                starting.insert(routine.id)
                                Task {
                                    let ok = await store.startRoutine(routine)
                                    starting.remove(routine.id)
                                    if !ok, !store.askConsent { failed = true }
                                }
                            } label: {
                                Label(state.title, systemImage: state.symbol).font(.subheadline.weight(.semibold))
                            }
                            .buttonStyle(.bordered).disabled(state.busy)
                            .accessibilityIdentifier("run-\(routine.id)")
                        }
                        .padding(.vertical, 6)
                    }
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "clock.arrow.circlepath").font(.system(size: 34, weight: .light)).foregroundStyle(Desk.dim)
                        Text(t("No routines yet", "Noch keine Routinen")).font(.body.weight(.semibold))
                        Text(t("Routines are tasks your Mochi does on a schedule. Set them up on your Mac, or here: touch and hold one of your messages in the chat and choose “Save as routine”. You can start them from here.",
                               "Routinen sind Aufgaben, die dein Mochi nach Plan erledigt. Richte sie auf dem Mac ein oder hier: Halte im Chat eine deiner Nachrichten gedrückt und wähle „Als Routine speichern“. Starten kannst du sie hier."))
                            .font(.subheadline).foregroundStyle(Desk.dim).multilineTextAlignment(.center)
                    }.frame(maxWidth: .infinity).padding(.vertical, 24)
                }
            }
            .alert(t("Couldn’t send to your Mac", "Mac nicht erreicht"), isPresented: $failed) {
                Button("OK") {}
            } message: {
                Text(t("Try starting the routine again when your Mac is connected.",
                       "Starte die Routine erneut, sobald dein Mac verbunden ist."))
            }
            .alert(t("Not started", "Nicht gestartet"), isPresented: Binding(get: { notRun != nil }, set: { if !$0 { notRun = nil } })) {
                Button("OK") {}
            } message: {
                Text(t("Your Mac did not start “\(notRun ?? "")”. The chat says why.", "Dein Mac hat „\(notRun ?? "")“ nicht gestartet. Im Chat steht, warum."))
            }
            .onChange(of: store.operations) { old, new in
                // A start the Mac turned down: said once.
                for (id, op) in store.routineRuns where new[op] == .failed && old[op] != .failed {
                    notRun = store.team?.routines.first { $0.id == id }?.task
                }
            }
    }

    /// What the button says: on its way, taken by the Mac, started, or ready to run (again).
    private func status(of routine: TeamSnapshot.Routine) -> (title: String, symbol: String, busy: Bool) {
        if routine.running { return (t("Running", "Läuft"), "checkmark", true) }
        if starting.contains(routine.id) { return (t("Sending …", "Wird gesendet …"), "paperplane", true) }
        switch store.run(of: routine) {
        case .sent?: return (t("Sent to your Mac", "An den Mac gesendet"), "paperplane", true)
        case .accepted?: return (t("Your Mac has it", "Dein Mac hat es"), "tray.and.arrow.down", true)
        case .done?: return (t("Started", "Gestartet"), "checkmark", true)
        case .failed?, nil: return (t("Run now", "Jetzt ausführen"), "play.fill", false)
        }
    }
}

/// iOS does not let Mochi into the local network (the user tapped "Don't Allow"): what to do, and the way there.
struct LocalNetworkHint: View {
    static var text: String {
        t("Mochi may not use your Wi-Fi, so it cannot find your Mac there. Turn on “Local Network” for Mochi in Settings.",
          "Mochi darf dein WLAN nicht nutzen und findet deinen Mac dort darum nicht. Schalte in den Einstellungen bei Mochi „Lokales Netzwerk“ ein.")
    }

    static var settingsButton: some View {
        Button(t("Open Settings", "Einstellungen öffnen")) {
            #if os(iOS)
            if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            #endif
        }
        .accessibilityIdentifier("open-local-network-settings")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(Self.text).font(.footnote).foregroundStyle(Desk.warning)
            Self.settingsButton.font(.footnote.weight(.semibold))
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("local-network-denied")
    }
}

// MARK: Settings

struct SettingsScreen: View {
    @EnvironmentObject private var store: PhoneStore
    @ObservedObject private var voice = Voice.shared
    @State private var confirm = false
    @State private var liveActivity = UserDefaults.standard.object(forKey: Glance.enabledKey) as? Bool ?? true
    @State private var notificationText = PhoneStore.notificationText

    var body: some View {
            List {
                Section(t("Connected Mac", "Verbundener Mac")) {
                    HStack(spacing: 14) {
                        Image(systemName: "laptopcomputer").font(.system(size: 26)).foregroundStyle(Desk.dim)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(store.macName.isEmpty ? "Mac" : store.macName).font(.body.weight(.semibold))
                            ConnectionLine()
                        }
                    }.padding(.vertical, 4)
                    if let heard = store.heard {
                        LabeledContent(t("Last contact", "Zuletzt erreicht"), value: heard.formatted(.relative(presentation: .named)))
                    }
                    if let advice = ConnectionLine.advice(store) {
                        Label(advice, systemImage: "exclamationmark.triangle").font(.subheadline).foregroundStyle(Desk.warning)
                            .accessibilityIdentifier("connection-advice")
                        if store.localNetworkDenied { LocalNetworkHint.settingsButton }
                    }
                }
                Section {
                    Toggle(t("Live Activity while your Mochi works", "Live-Aktivität, solange dein Mochi arbeitet"), isOn: Binding(
                        get: { liveActivity }, set: { liveActivity = $0; Glance.shared.setEnabled($0) }))
                    Toggle(t("Message text in notifications", "Nachrichtentext in Mitteilungen"), isOn: Binding(
                        get: { notificationText }, set: { notificationText = $0; UserDefaults.standard.set($0, forKey: PhoneStore.notificationTextKey) }))
                } header: { Text(t("On this iPhone", "Auf diesem iPhone")) } footer: {
                    Text(t("Off: notifications only say that something new is there.\nNotifications away from home need iCloud on this iPhone and on your Mac.",
                           "Aus: Mitteilungen sagen nur, dass es etwas Neues gibt.\nMitteilungen unterwegs brauchen iCloud auf diesem iPhone und auf deinem Mac."))
                        .accessibilityIdentifier("notifications-footer")
                }
                Section {
                    NavigationLink(t("Privacy policy", "Datenschutzerklärung")) { PrivacyView() }.accessibilityIdentifier("settings-privacy")
                    if !store.demo {
                        Toggle(t("Send to the AI program on my Mac", "An das KI-Programm meines Macs senden"),
                               isOn: Binding(get: { store.consented }, set: { store.setConsent($0) }))
                            .accessibilityIdentifier("consent-toggle")
                    }
                } header: { Text(t("Privacy", "Datenschutz")) } footer: {
                    Text(t("Your Mac hands your messages and attachments to Claude Code (Anthropic) or Codex (OpenAI). Off: nothing new is sent, and unsent messages wait here; answers to waiting questions still go.",
                           "Dein Mac gibt deine Nachrichten und Anhänge an Claude Code (Anthropic) oder Codex (OpenAI). Aus: Nichts Neues wird gesendet, nicht gesendete Nachrichten warten hier; nur Antworten auf wartende Fragen gehen noch."))
                }
                Section {
                    Text(t("Same Wi-Fi: direct to your Mac. Elsewhere: through your own iCloud, a few seconds slower. Always encrypted.",
                           "Im selben WLAN direkt zum Mac. Unterwegs über deine eigene iCloud, ein paar Sekunden langsamer. Immer verschlüsselt."))
                        .font(.subheadline).foregroundStyle(Desk.dim)
                } header: { Text(t("How it works", "So funktioniert's")) }
                Section {
                    if store.demo {
                        Button(t("End the demo and connect a Mac", "Demo beenden und Mac verbinden")) { store.endDemo() }
                    } else {
                        Button(t("Disconnect from this Mac", "Von diesem Mac trennen"), role: .destructive) { confirm = true }
                    }
                }
                Section {
                    Link(t("Mochi Squad for Mac", "Mochi Squad für den Mac"), destination: URL(string: "https://mochi-squad.com/")!)
                    LabeledContent(t("Version", "Version"), value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")
                }
            }
            .navigationTitle(t("Settings", "Einstellungen"))
            .confirmationDialog(t("Disconnect from \(store.macName)?", "Von \(store.macName) trennen?"), isPresented: $confirm, titleVisibility: .visible) {
                Button(t("Disconnect", "Trennen"), role: .destructive) { store.unpair() }
                Button(t("Cancel", "Abbrechen"), role: .cancel) {}
            } message: {
                Text(t("The conversation on this iPhone is deleted. To connect again, scan a new code on your Mac.",
                       "Der Verlauf auf diesem iPhone wird gelöscht. Um dich wieder zu verbinden, scanne einen neuen Code auf deinem Mac."))
            }
    }
}

extension View {
    /// A small title bar on the iPhone (the Mac, used only to check the code builds, has none).
    func inlineTitle() -> some View {
        #if os(iOS)
        navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }
}
