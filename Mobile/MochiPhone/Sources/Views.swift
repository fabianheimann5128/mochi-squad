import MochiLink
import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: PhoneStore

    var body: some View {
        Group {
            if store.paired || store.demo { MainView() } else { WelcomeView() }
        }
        .background(Desk.canvas.ignoresSafeArea())
        .animation(.easeInOut(duration: 0.3), value: store.paired)
    }
}

// MARK: Welcome and pairing

/// The first screen: what the app is, and the one step to connect it.
struct WelcomeView: View {
    @EnvironmentObject private var store: PhoneStore
    @State private var scanning = false
    @State private var pasting = false
    @State private var pasted = ""
    @State private var wrongCode = false

    var body: some View {
        ScrollView {
            VStack(spacing: 26) {
                MochiCanvas(look: .coordinator).accessibilityHidden(true).frame(width: 120, height: 120).padding(.top, 50)
                VStack(spacing: 10) {
                    Text("Mochi Squad").font(.largeTitle.weight(.bold))
                    Text(t("Talk to your AI team on your Mac, from anywhere.", "Sprich mit deinem KI-Team auf dem Mac, von überall."))
                        .font(.body).foregroundStyle(Desk.dim).multilineTextAlignment(.center)
                }
                if store.unpairedByMac {
                    Label(t("Your Mac removed this iPhone. Scan a new code to connect again.", "Dein Mac hat dieses iPhone entfernt. Scanne einen neuen Code, um dich wieder zu verbinden."),
                          systemImage: "info.circle").font(.subheadline).foregroundStyle(Desk.warning).padding(.horizontal, 8)
                }
                VStack(alignment: .leading, spacing: 16) {
                    step(1, t("Open Mochi Squad on your Mac.", "Öffne Mochi Squad auf deinem Mac."))
                    step(2, t("Settings › Your phone › Mochi app for iPhone › Show the code.", "Einstellungen › Dein Handy › Mochi-App fürs iPhone › Code anzeigen."))
                    step(3, t("Scan the code here. Done: no account, no sign-in.", "Scanne den Code hier. Fertig: kein Konto, keine Anmeldung."))
                }
                .padding(20).frame(maxWidth: .infinity, alignment: .leading)
                .background(Desk.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                VStack(spacing: 12) {
                    Button { scanning = true } label: {
                        Label(t("Connect to Mac", "Mit Mac verbinden"), systemImage: "qrcode.viewfinder").frame(maxWidth: .infinity)
                    }.buttonStyle(PrimaryButton())
                    Button(t("Paste a code instead", "Stattdessen Code einfügen")) { pasting = true }.font(.subheadline).foregroundStyle(Desk.dim)
                }
                VStack(spacing: 8) {
                    Text(t("No Mochi Squad on your Mac yet?", "Noch kein Mochi Squad auf dem Mac?")).font(.subheadline).foregroundStyle(Desk.faint)
                    Link(t("Get it free at mochi-squad.com", "Kostenlos auf mochi-squad.com"), destination: URL(string: "https://mochi-squad.com/")!)
                        .font(.subheadline.weight(.medium))
                    Button(t("Look around first", "Erst mal umschauen")) { store.startDemo() }.font(.subheadline).foregroundStyle(Desk.dim).padding(.top, 6)
                }
                Label(t("Everything stays between your Mac and your iPhone, encrypted. Mochi Squad has no server.",
                        "Alles bleibt zwischen deinem Mac und deinem iPhone, verschlüsselt. Mochi Squad hat keinen Server."),
                      systemImage: "lock.shield").font(.footnote).foregroundStyle(Desk.faint).multilineTextAlignment(.center).padding(.bottom, 30)
            }
            .padding(.horizontal, 24)
        }
        .sheet(isPresented: $scanning) {
            ScannerSheet { code in
                scanning = false
                if !store.pair(text: code) { wrongCode = true }
            }
        }
        .alert(t("Paste the code", "Code einfügen"), isPresented: $pasting) {
            TextField("mochisquad://pair?…", text: $pasted)
            Button(t("Connect", "Verbinden")) { if !store.pair(text: pasted) { wrongCode = true }; pasted = "" }
            Button(t("Cancel", "Abbrechen"), role: .cancel) { pasted = "" }
        } message: {
            Text(t("On the Mac you can copy the code's link instead of scanning it.", "Auf dem Mac kannst du den Link des Codes kopieren, statt ihn zu scannen."))
        }
        .alert(t("That is not a Mochi Squad code", "Das ist kein Mochi-Squad-Code"), isPresented: $wrongCode) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(t("Show the code in Mochi Squad on your Mac: Settings › Your phone › Mochi app for iPhone.",
                   "Zeig den Code in Mochi Squad auf deinem Mac: Einstellungen › Dein Handy › Mochi-App fürs iPhone."))
        }
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(number)").font(.system(size: 14, weight: .bold).monospacedDigit()).foregroundStyle(Desk.onPrimary)
                .frame(width: 26, height: 26).background(Desk.primary, in: Circle())
            Text(text).font(.callout).fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct ScannerSheet: View {
    let found: (String) -> Void
    @Environment(\.dismiss) private var dismiss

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
                QRScanner(found: found).ignoresSafeArea()
                RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(.white.opacity(0.9), lineWidth: 3)
                    .frame(width: 250, height: 250)
                VStack {
                    Spacer()
                    Text(t("Point the camera at the code on your Mac.", "Richte die Kamera auf den Code auf deinem Mac."))
                        .font(.callout.weight(.medium)).padding(.horizontal, 18).padding(.vertical, 12)
                        .background(.ultraThinMaterial, in: Capsule()).padding(.bottom, 40)
                }
                #endif
            }
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(t("Cancel", "Abbrechen")) { dismiss() } } }
        }
    }
}

struct PrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.body.weight(.semibold)).foregroundStyle(Desk.onPrimary)
            .padding(.vertical, 16).background(Desk.primary.opacity(configuration.isPressed ? 0.8 : 1), in: Capsule())
    }
}

// MARK: Main

struct MainView: View {
    @EnvironmentObject private var store: PhoneStore
    /// `-MochiTab <0…3>` opens a tab at launch (for the App Store screenshots).
    @State private var tab = ProcessInfo.processInfo.arguments.firstIndex(of: "-MochiTab")
        .flatMap { index in ProcessInfo.processInfo.arguments.dropFirst(index + 1).first.flatMap { Int($0) } } ?? 0

    var body: some View {
        TabView(selection: $tab) {
            ChatScreen().tabItem { Label(store.coordinator, systemImage: "bubble.left.and.bubble.right.fill") }.tag(0)
            TeamScreen().tabItem { Label(t("Team", "Team"), systemImage: "person.3.fill") }.tag(1)
            RoutinesScreen().tabItem { Label(t("Routines", "Routinen"), systemImage: "clock.arrow.circlepath") }.tag(2)
            SettingsScreen().tabItem { Label(t("Mac", "Mac"), systemImage: "laptopcomputer") }.tag(3)
        }
    }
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
    private var color: Color { store.demo ? Desk.warning : store.direct ? Desk.success : (store.heard.map { Date().timeIntervalSince($0) < 600 } ?? false) ? Desk.accent : Desk.faint }
    private var text: String {
        if store.demo { return t("Demo", "Demo") }
        if store.direct { return t("\(store.macName) · same Wi-Fi", "\(store.macName) · gleiches WLAN") }
        guard store.cloudAvailable else { return t("\(store.macName) · offline", "\(store.macName) · offline") }
        return t("\(store.macName) · via iCloud", "\(store.macName) · über iCloud")
    }
}

// MARK: Chat

struct ChatScreen: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @EnvironmentObject private var store: PhoneStore
    @State private var draft = ""
    @FocusState private var typing: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { scroller in
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            if store.lines.isEmpty { empty }
                            ForEach(store.lines) { line in
                                Bubble(line: line, avatar: store.coordinatorAvatar, unsent: store.unsent.contains(line.id)) { store.retry(line) }
                                    .id(line.id)
                            }
                            if store.coordinatorWorking { Thinking(avatar: store.coordinatorAvatar).id("thinking") }
                        }
                        .padding(.horizontal, 14).padding(.vertical, 12)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .refreshable { await store.refresh() }
                    .onChange(of: store.lines.last?.id) { _, id in withAnimation { scroller.scrollTo(id, anchor: .bottom) } }
                    .onAppear { scroller.scrollTo(store.lines.last?.id, anchor: .bottom) }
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
        }
    }

    private var empty: some View {
        VStack(spacing: 12) {
            MochiAvatar(key: store.coordinatorAvatar, size: 64).accessibilityHidden(true)
            Text(t("Ask \(store.coordinator) anything", "Frag \(store.coordinator) irgendwas")).font(.headline.weight(.semibold))
            Text(t("It knows what every agent is working on and hands out work for you.", "Er weiß, woran jeder Agent arbeitet, und verteilt Aufgaben für dich."))
                .font(.subheadline).foregroundStyle(Desk.dim).multilineTextAlignment(.center)
            ForEach([t("What is the status of my projects?", "Wie ist der Stand meiner Projekte?"),
                     t("What should I do next?", "Was sollte ich als Nächstes tun?")], id: \.self) { idea in
                Button(idea) { store.send(idea) }.font(.subheadline).padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Desk.card, in: Capsule())
            }
        }.padding(.top, 80).padding(.horizontal, 20)
    }

    private var composer: some View {
        HStack(alignment: .bottom, spacing: 10) {
            TextField(typeSize.isAccessibilitySize ? t("Message", "Nachricht") : t("Message \(store.coordinator)", "Nachricht an \(store.coordinator)"), text: $draft, axis: .vertical)
                .lineLimit(1...6).focused($typing)
                .padding(.horizontal, 16).padding(.vertical, 11)
                .background(Desk.field, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Desk.edge) }
            Button {
                store.send(draft)
                draft = ""
                typing = false
            } label: {
                Image(systemName: "arrow.up").font(.body.weight(.bold)).foregroundStyle(Desk.onPrimary)
                    .frame(width: 40, height: 40).background(Desk.primary, in: Circle())
            }
            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .opacity(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.4 : 1)
            .accessibilityLabel(t("Send", "Senden"))
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(Desk.canvas)
    }
}

struct Bubble: View {
    let line: ChatLine
    let avatar: String
    let unsent: Bool
    let retry: () -> Void

    var body: some View {
        switch line.kind {
        case .notice:
            Text(line.text).font(.footnote).foregroundStyle(Desk.dim).multilineTextAlignment(.center)
                .padding(.horizontal, 14).padding(.vertical, 8).background(Desk.card.opacity(0.6), in: Capsule())
                .frame(maxWidth: .infinity)
        case .user:
            VStack(alignment: .trailing, spacing: 4) {
                Text(line.text).font(.callout).foregroundStyle(.white).textSelection(.enabled)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Desk.bubble, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                if unsent {
                    Button(action: retry) { Label(t("Not sent · try again", "Nicht gesendet · nochmal"), systemImage: "exclamationmark.circle") }
                        .font(.caption).foregroundStyle(Desk.warning)
                }
            }
            .frame(maxWidth: .infinity, alignment: .trailing).padding(.leading, 50)
        case .coordinator:
            HStack(alignment: .bottom, spacing: 8) {
                MochiAvatar(key: avatar, size: 28, round: true).accessibilityHidden(true)
                Text(.init(line.text)).font(.callout).textSelection(.enabled)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Desk.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding(.trailing, 40)
        }
    }
}

/// The coordinator is working on an answer.
struct Thinking: View {
    let avatar: String
    @State private var phase = 0.0
    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            MochiAvatar(key: avatar, size: 28, working: true, round: true).accessibilityHidden(true)
            HStack(spacing: 5) {
                ForEach(0..<3) { index in
                    Circle().fill(Desk.dim).frame(width: 7, height: 7)
                        .opacity(0.35 + 0.65 * max(0, sin(phase - Double(index) * 0.8)))
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 14).background(Desk.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            Spacer()
        }
        .onAppear { withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) { phase = .pi * 2 } }
    }
}

// MARK: Team

struct TeamScreen: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @EnvironmentObject private var store: PhoneStore

    var body: some View {
        NavigationStack {
            List {
                if let team = store.team {
                    Section {
                        ForEach(team.members) { member in
                            let layout = typeSize.isAccessibilitySize
                                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                                : AnyLayout(HStackLayout(spacing: 14))
                            layout {
                                MochiAvatar(key: member.avatar, size: 44, working: member.working).accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(member.name).font(.body.weight(.semibold))
                                    Text(member.job).font(.subheadline).foregroundStyle(Desk.dim)
                                }
                                if !typeSize.isAccessibilitySize { Spacer() }
                                if member.working {
                                    Label(t("working", "arbeitet"), systemImage: "circle.fill").labelStyle(StatusLabel()).foregroundStyle(Desk.working)
                                } else {
                                    Text(t("idle", "frei")).font(.footnote).foregroundStyle(Desk.faint)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    } header: {
                        Text(team.project)
                    } footer: {
                        Text(t("Write to \(team.coordinator) to give someone a task.", "Schreib \(team.coordinator), um jemandem eine Aufgabe zu geben."))
                    }
                    let running = team.routines.filter(\.running)
                    if !running.isEmpty {
                        Section(t("Running routines", "Laufende Routinen")) {
                            ForEach(running) { routine in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(routine.agent).font(.headline)
                                    Text(routine.task).font(.body)
                                }
                            }
                        }
                    }
                } else {
                    waiting
                }
            }
            .refreshable { await store.refresh() }
            .navigationTitle(t("Team", "Team"))
        }
    }

    private var waiting: some View {
        VStack(spacing: 10) {
            ProgressView()
            Text(t("Waiting for your Mac …", "Warte auf deinen Mac …")).foregroundStyle(Desk.dim)
        }.frame(maxWidth: .infinity).padding(.vertical, 40).listRowBackground(Color.clear)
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

struct RoutinesScreen: View {
    @EnvironmentObject private var store: PhoneStore
    @State private var started = Set<String>()
    @State private var failed = false

    var body: some View {
        NavigationStack {
            List {
                if let routines = store.team?.routines, !routines.isEmpty {
                    ForEach(routines) { routine in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(routine.agent).font(.body.weight(.semibold))
                                Text("· " + routine.summary).font(.subheadline).foregroundStyle(Desk.dim)
                                Spacer()
                            }
                            Text(routine.task).font(.subheadline).foregroundStyle(Desk.dim)
                            Button {
                                started.insert(routine.id)
                                Task {
                                    if await !store.startRoutine(routine) {
                                        started.remove(routine.id)
                                        failed = true
                                    }
                                }
                            } label: {
                                Label(routine.running || started.contains(routine.id) ? t("Started", "Gestartet") : t("Run now", "Jetzt ausführen"),
                                      systemImage: routine.running || started.contains(routine.id) ? "checkmark" : "play.fill")
                                    .font(.subheadline.weight(.semibold))
                            }
                            .buttonStyle(.bordered).disabled(routine.running || started.contains(routine.id))
                        }
                        .padding(.vertical, 6)
                    }
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "clock.arrow.circlepath").font(.system(size: 34, weight: .light)).foregroundStyle(Desk.dim)
                        Text(t("No routines yet", "Noch keine Routinen")).font(.body.weight(.semibold))
                        Text(t("Routines are tasks your agents do on a schedule. Set them up on your Mac; you can start them from here.",
                               "Routinen sind Aufgaben, die deine Agenten nach Plan erledigen. Richte sie auf dem Mac ein; starten kannst du sie hier."))
                            .font(.subheadline).foregroundStyle(Desk.dim).multilineTextAlignment(.center)
                    }.frame(maxWidth: .infinity).padding(.vertical, 40).listRowBackground(Color.clear)
                }
            }
            .refreshable { await store.refresh() }
            .navigationTitle(t("Routines", "Routinen"))
            .alert(t("Couldn’t send to your Mac", "Mac nicht erreicht"), isPresented: $failed) {
                Button("OK") {}
            } message: {
                Text(t("Try starting the routine again when your Mac is connected.",
                       "Starte die Routine erneut, sobald dein Mac verbunden ist."))
            }
            .onChange(of: store.team?.routines) { _, _ in started = [] }
        }
    }
}

// MARK: Settings

struct SettingsScreen: View {
    @EnvironmentObject private var store: PhoneStore
    @State private var confirm = false

    var body: some View {
        NavigationStack {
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
                }
                Section {
                    Text(t("In the same Wi-Fi your iPhone talks to your Mac directly. Elsewhere, messages go through your own iCloud and take a few seconds. Everything is encrypted; Mochi Squad has no server.",
                           "Im selben WLAN spricht dein iPhone direkt mit deinem Mac. Unterwegs gehen Nachrichten über deine eigene iCloud und brauchen ein paar Sekunden. Alles ist verschlüsselt; Mochi Squad hat keinen Server."))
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
            .navigationTitle(t("Mac", "Mac"))
            .confirmationDialog(t("Disconnect from \(store.macName)?", "Von \(store.macName) trennen?"), isPresented: $confirm, titleVisibility: .visible) {
                Button(t("Disconnect", "Trennen"), role: .destructive) { store.unpair() }
                Button(t("Cancel", "Abbrechen"), role: .cancel) {}
            } message: {
                Text(t("The conversation on this iPhone is deleted. To connect again, scan a new code on your Mac.",
                       "Der Verlauf auf diesem iPhone wird gelöscht. Um dich wieder zu verbinden, scanne einen neuen Code auf deinem Mac."))
            }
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
