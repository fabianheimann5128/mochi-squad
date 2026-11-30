import AppKit
import SwiftUI

/// Mochi Memory, dead simple: what your agents remember, who learned it, and the three steps by which it works.
/// The notes are plain Markdown, so the folder opens in Obsidian as it is.
struct MemoryView: View {
    @EnvironmentObject private var memory: MemoryStore
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var agents: AgentStore
    @Environment(\.dismiss) private var dismiss
    /// nil = about you, otherwise a project folder.
    @State private var selected: String?
    @State private var draft = ""
    @State private var editing: String?
    @State private var editText = ""
    @State private var notice: String?
    /// What is known about Obsidian, looked up once per memory folder off the main thread (the list may be large,
    /// the folders may lie on a slow drive): installed, its vaults, and the vault the memory lies in.
    @State private var obsidian = false
    @State private var vaults = [Obsidian.Vault]()
    @State private var connectedVault: URL?

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header
            HowItWorks(team: agents.agents.prefix(3).map(\.avatar))
            HStack(alignment: .top, spacing: 16) {
                topics.frame(width: 210)
                entries.frame(maxWidth: .infinity)
            }.frame(height: 360)
            footer
        }
        .padding(24).frame(width: 820)
        .onAppear { memory.reload() }
        .task(id: memory.folder) {
            let folder = memory.folder
            let found = await Task.detached(priority: .utility) {
                (Obsidian.installed, Obsidian.vaults(), Obsidian.vault(containing: folder))
            }.value
            (obsidian, vaults, connectedVault) = found
        }
        // Facts an agent saves while the window is open appear right away.
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(3))
                // While a line is being corrected the list stays still; the save checks the note again anyway.
                guard editing == nil else { continue }
                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { memory.reload() }
            }
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Mochi Memory").font(.system(size: 22, weight: .semibold))
            Text(t("\(total) things remembered", "\(total) Dinge gemerkt")).font(.system(size: 13)).foregroundStyle(Desk.dim)
            Spacer()
            Button(t("Done", "Fertig")) { dismiss() }.buttonStyle(.primaryPill).keyboardShortcut(.cancelAction)
        }
    }

    /// A small extra beside the folder, for people who use Obsidian; without Obsidian it is not there at all.
    /// Connected: the memory is looked at there. Not yet: one click finds the vault and moves the memory into it;
    /// with several vaults a short list.
    @ViewBuilder private var obsidianLink: some View {
        if connectedVault != nil {
            // Named after what really opens: without Obsidian the folder is shown in Finder.
            Button(obsidian ? t("View in Obsidian", "In Obsidian ansehen") : t("Show in Finder", "Im Finder zeigen")) {
                Obsidian.show((note ?? memory.profile)?.url ?? memory.folder, fallback: memory.folder, known: vaults)
            }.buttonStyle(.press).font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.accent)
        } else if obsidian {
            if vaults.count > 1 {
                Menu(t("Connect to Obsidian …", "Mit Obsidian verbinden …")) {
                    // Two vaults of the same name are told apart by the folder they lie in.
                    ForEach(Array(zip(vaults, Obsidian.labels(vaults))), id: \.0.id) { vault, label in
                        Button(label) { connect(vault.url) }
                    }
                }
                .menuStyle(.button).buttonStyle(.press).menuIndicator(.hidden).fixedSize()
                .font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.accent)
            } else {
                Button(t("Connect to Obsidian", "Mit Obsidian verbinden")) {
                    if let vault = vaults.first { connect(vault.url) } else { chooseFolder() }
                }.buttonStyle(.press).font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.accent)
            }
        }
    }

    private var total: Int { memory.notes.reduce(0) { $0 + $1.entries.count } }

    // MARK: Topics: you and your projects

    private var topics: some View {
        VStack(alignment: .leading, spacing: 4) {
            topic(id: nil, title: t("About you", "Über dich"), count: memory.entries(for: nil).count) {
                Image(systemName: "person.fill").font(.system(size: 12)).foregroundStyle(Desk.text)
            }
            Text(t("Squads", "Squads")).font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.faint).padding(.top, 10).padding(.leading, 10)
            ScrollView {
                VStack(spacing: 4) {
                    ForEach(projectPaths, id: \.self) { path in
                        topic(id: path, title: URL(fileURLWithPath: path).lastPathComponent, count: memory.entries(for: path).count) {
                            Image(systemName: "folder.fill").font(.system(size: 11.5)).foregroundStyle(Desk.text)
                        }
                    }
                }
            }
        }
    }

    private var projectPaths: [String] {
        let known = settings.projects.map(\.path)
        return known + memory.notes.compactMap(\.project).filter { !known.contains($0) }
    }

    private func topic<Icon: View>(id: String?, title: String, count: Int, @ViewBuilder icon: () -> Icon) -> some View {
        let chosen = selected == id
        return Button { withAnimation(.easeOut(duration: 0.2)) { selected = id; editing = nil } } label: {
            HStack(spacing: 10) {
                icon().frame(width: 28, height: 28).background((chosen ? Desk.accent : Color.white.opacity(0.08)), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text(title).font(.system(size: 13, weight: chosen ? .semibold : .regular)).lineLimit(1)
                Spacer(minLength: 4)
                Text("\(count)").font(.system(size: 12, weight: .medium).monospacedDigit()).foregroundStyle(Desk.dim)
            }
            .padding(.horizontal, 8).frame(height: 42)
            .background(chosen ? Desk.selected : .clear, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .contentShape(Rectangle())
        }.buttonStyle(.press)
    }

    // MARK: Entries

    private var note: MemoryNote? { selected.map { memory.note(for: $0) } ?? memory.profile }
    /// Every entry about the chosen topic, from all its notes: the same as agents get.
    private var shown: [MemoryEntry] { memory.entries(for: selected) }

    private var entries: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                TextField(selected == nil ? t("Tell your agents something about you …", "Erzähl deinen Agenten etwas über dich …")
                                          : t("Tell your agents something about this squad …", "Erzähl deinen Agenten etwas über diesen Squad …"),
                          text: $draft).textFieldStyle(.plain).font(.system(size: 13)).padding(.horizontal, 12).frame(height: 36).field(10)
                    .onSubmit(add)
                Button(t("Remember", "Merken"), action: add).buttonStyle(.primaryPill).disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            if let notice {
                Label(notice, systemImage: "exclamationmark.triangle.fill").font(.system(size: 12)).foregroundStyle(Desk.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 6) {
                    let list = Array(shown.reversed())
                    if list.isEmpty { empty }
                    ForEach(list) { entry in
                        row(entry).transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .opacity))
                    }
                }.padding(.bottom, 4)
            }
        }
    }

    private var empty: some View {
        VStack(spacing: 8) {
            Image(systemName: "sparkles").font(.system(size: 22, weight: .light)).foregroundStyle(Desk.dim)
            Text(t("Nothing remembered yet", "Noch nichts gemerkt")).font(.system(size: 14, weight: .semibold))
            Text(selected == nil
                 ? t("As soon as an agent learns something about you, for example how you like your answers, it shows up here.",
                     "Sobald ein Agent etwas über dich lernt, zum Beispiel wie du Antworten magst, steht es hier.")
                 : t("As soon as an agent learns something about this squad, for example a decision, it shows up here.",
                     "Sobald ein Agent etwas über diesen Squad lernt, zum Beispiel eine Entscheidung, steht es hier."))
                .font(.system(size: 12.5)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).frame(maxWidth: 340)
        }.frame(maxWidth: .infinity).padding(.vertical, 50)
    }

    private func row(_ entry: MemoryEntry) -> some View {
        let agent = entry.source?.agent.flatMap { id in agents.agents.first { $0.id.uuidString == id } }
            ?? agents.agents.first { $0.name == entry.author }
        let fresh = entry.date == Date().formatted(.iso8601.year().month().day())
        return HStack(alignment: .center, spacing: 12) {
            if let agent { MochiAvatar(key: agent.avatar, size: 30, round: true) }
            else {
                Image(systemName: "person.fill").font(.system(size: 12)).foregroundStyle(Desk.dim)
                    .frame(width: 30, height: 30).background(Color.white.opacity(0.08), in: Circle())
            }
            VStack(alignment: .leading, spacing: 3) {
                if editing == entry.id {
                    TextField("", text: $editText).textFieldStyle(.plain).font(.system(size: 13.5)).onSubmit { save(entry) }
                } else {
                    Text(entry.text).font(.system(size: 13.5)).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                }
                HStack(spacing: 6) {
                    Text(byline(entry)).font(.system(size: 11.5)).foregroundStyle(Desk.faint)
                    if MemoryStore.looksSecret(entry.text) {
                        // Written by hand outside the app: kept in the note, but never given to agents.
                        Label(t("not given to agents", "geht nicht an Agenten"), systemImage: "lock.fill")
                            .font(.system(size: 10.5, weight: .semibold)).foregroundStyle(Desk.warning)
                    }
                    if entry.unconfirmed {
                        // Agents with more rights, and agents of other projects for facts about you, get it once you confirm.
                        Button { confirm(entry) } label: {
                            Label(t("Confirm", "Bestätigen"), systemImage: "checkmark")
                                .font(.system(size: 10.5, weight: .semibold)).foregroundStyle(Desk.accent)
                        }.buttonStyle(.press)
                            .help(t("Confirmed facts reach every agent, also those with more rights and, for facts about you, agents of other squads.",
                                    "Bestätigte Einträge erreichen jeden Agenten, auch solche mit mehr Rechten und bei Einträgen über dich die Agenten anderer Squads."))
                    }
                    if fresh {
                        Text(t("new", "neu")).font(.system(size: 10.5, weight: .semibold)).foregroundStyle(Desk.accent)
                            .padding(.horizontal, 6).frame(height: 16).background(Desk.accent.opacity(0.15), in: Capsule())
                    }
                }
            }
            Spacer(minLength: 6)
            if editing == entry.id {
                Button(t("Save", "Sichern")) { save(entry) }.buttonStyle(.pill)
            } else {
                Menu {
                    Button { editing = entry.id; editText = entry.text } label: { Label(t("Correct", "Korrigieren"), systemImage: "pencil") }
                    Button(role: .destructive) { change(entry, to: nil) } label: { Label(t("Forget", "Vergessen"), systemImage: "trash") }
                } label: {
                    Image(systemName: "ellipsis").font(.system(size: 12, weight: .semibold)).foregroundStyle(Desk.dim).frame(width: 26, height: 26).contentShape(Rectangle())
                }.menuStyle(.button).buttonStyle(.press).menuIndicator(.hidden).fixedSize()
                    .accessibilityLabel(t("Correct or forget", "Korrigieren oder vergessen"))
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(Desk.card.opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay { if fresh { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.accent.opacity(0.35)) } }
    }

    /// "Learned by Mira · 26 Nov 2026", or "Added by you".
    private func byline(_ entry: MemoryEntry) -> String {
        let day = entry.date.flatMap(Self.day)
        guard let author = entry.author else { return t("Added by you", "Von dir eingetragen") }
        let owner = settings.value.ownerName
        // The app's marker says who typed it; the name alone may be an old owner name.
        let mine = entry.source?.user == true || entry.source == nil && (author == owner || author == t("You", "Du"))
        let who = mine ? t("Added by you", "Von dir eingetragen") : t("Learned by \(author)", "Gelernt von \(author)")
        return [who, day].compactMap { $0 }.joined(separator: " · ")
    }

    private var footer: some View {
        HStack(spacing: 8) {
            Image(systemName: "folder").font(.system(size: 11)).foregroundStyle(Desk.faint)
            Text(memory.folder.path.replacingOccurrences(of: NSHomeDirectory(), with: "~")).font(.system(size: 11.5)).foregroundStyle(Desk.faint).lineLimit(1).truncationMode(.head)
            Button(t("Change folder …", "Ordner ändern …"), action: chooseFolder).buttonStyle(.press).font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.accent)
            obsidianLink
            if let vault = connectedVault {
                let inside = Obsidian.squads(settings.value.projects, inside: vault)
                // Off until the user turns it on: a vault can hold private things.
                Toggle(t("Agents may read my other notes in \(vault.lastPathComponent)", "Agenten dürfen meine anderen Notizen in \(vault.lastPathComponent) lesen"),
                       isOn: Binding(get: { settings.value.obsidianNotes.map { Obsidian.canonical(URL(fileURLWithPath: $0)).path } == vault.path },
                                     set: { settings.value.obsidianNotes = $0 ? vault.path : nil }))
                    .toggleStyle(.switch).controlSize(.mini).font(.system(size: 11.5)).foregroundStyle(Desk.dim).fixedSize()
                    .help(Self.notesHelp(squadsInside: inside.map { URL(fileURLWithPath: $0).lastPathComponent }))
                if !inside.isEmpty {
                    Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 10.5)).foregroundStyle(Desk.warning)
                        .help(Self.notesHelp(squadsInside: inside.map { URL(fileURLWithPath: $0).lastPathComponent }))
                        .accessibilityLabel(Self.notesHelp(squadsInside: inside.map { URL(fileURLWithPath: $0).lastPathComponent }))
                }
            }
            Spacer()
            Text(t("Anything that looks like a password, key or token is refused. Do not add such things yourself.",
                   "Was nach Passwort, Schlüssel oder Zugangsschlüssel aussieht, wird abgelehnt. Trag so etwas auch selbst nicht ein."))
                .font(.system(size: 11.5)).foregroundStyle(Desk.faint).lineLimit(2).multilineTextAlignment(.trailing)
        }
    }

    /// What the switch really does, said plainly, including where it cannot hold (scripts/launcher.py, vault_rules).
    static func notesHelp(squadsInside: [String]) -> String {
        let base = t("On: agents may read the notes in this notes folder (vault), but never change them. Off: they cannot read it at all. Mochi Memory itself always stays out of their reach. A change applies from each agent's next start. Agents with full access can reach everything on this Mac either way.",
                     "An: Agenten dürfen die Notizen in diesem Obsidian-Notizordner lesen, aber nie ändern. Aus: Sie können ihn gar nicht lesen. Mochi Memory selbst bleibt für sie immer unzugänglich. Eine Änderung gilt ab dem nächsten Start eines Agenten. Agenten mit Vollzugriff erreichen ohnehin alles auf diesem Mac.")
        guard !squadsInside.isEmpty else { return base }
        let names = squadsInside.joined(separator: ", ")
        return base + "\n\n" + t("This does not hold for squads that lie inside this vault (\(names)): their agents work in the vault, so they can read its other notes, and with editing rights change the notes in their squad's folder.",
                                 "Für Squads, die in diesem Obsidian-Notizordner liegen (\(names)), gilt das nicht: Ihre Agenten arbeiten im Notizordner. Sie können seine anderen Notizen lesen und mit Bearbeitungsrecht die Notizen im Ordner ihres Squads ändern.")
    }

    // MARK: Actions

    private func add() {
        let text = draft.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        do {
            _ = try withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                try memory.remember(text, project: selected, author: settings.value.ownerName.isEmpty ? t("You", "Du") : settings.value.ownerName,
                                    source: MemorySource(user: true))
            }
            draft = ""; notice = nil
        } catch { notice = error.localizedDescription }
    }

    private func save(_ entry: MemoryEntry) { change(entry, to: editText); editing = nil }

    private func change(_ entry: MemoryEntry, to text: String?) {
        do { try withAnimation(.easeOut(duration: 0.25)) { try memory.edit(entry, to: text) }; notice = nil } catch { notice = error.localizedDescription }
    }

    private func confirm(_ entry: MemoryEntry) {
        do { try withAnimation(.easeOut(duration: 0.25)) { try memory.confirm(entry) }; notice = nil } catch { notice = error.localizedDescription }
    }

    /// A folder inside an Obsidian vault puts the memory right into it; picking the vault itself uses a subfolder.
    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false; panel.canChooseDirectories = true; panel.canCreateDirectories = true
        panel.prompt = t("Use this folder", "Diesen Ordner nutzen")
        // Starts in Documents, where vaults usually live, not wherever the last panel was.
        panel.directoryURL = Obsidian.userHome.appendingPathComponent("Documents", isDirectory: true)
        panel.message = t("Choose where Mochi Memory keeps its notes, for example your Obsidian notes folder (vault).",
                          "Wähle, wo Mochi Memory seine Notizen ablegt, zum Beispiel deinen Obsidian-Notizordner.")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        // The same test as for Obsidian's own list and at each agent's start: a folder ".obsidian", by canonical path.
        if Obsidian.hasMarker(url) { connect(url) } else { move(to: url) }
    }

    /// Puts the memory into a vault's "Mochi Memory" folder and shows it there.
    private func connect(_ vault: URL) {
        guard Obsidian.usable(vault, home: Obsidian.userHome) else {
            notice = t("This folder cannot be used as a notes folder (vault): it is your home folder or contains it. Choose the vault folder itself.",
                       "Dieser Ordner geht nicht als Obsidian-Notizordner: Er ist dein Benutzerordner oder enthält ihn. Wähle den Notizordner selbst.")
            return
        }
        let base = Obsidian.canonical(vault)
        let target = base.appendingPathComponent(Obsidian.memoryFolder, isDirectory: true)
        guard (try? FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)) != nil else {
            notice = t("Mochi could not write into this vault. Choose another one.", "Mochi konnte nicht in diesen Obsidian-Notizordner schreiben. Wähle einen anderen.")
            return
        }
        // "Mochi Memory" might be a link to somewhere else: the memory moves only where it really lies inside the vault.
        guard Obsidian.canonical(target).path.hasPrefix(base.path + "/"), Obsidian.vault(containing: target)?.path == base.path else {
            notice = t("The folder \"\(Obsidian.memoryFolder)\" in this vault leads somewhere else. Rename it in Finder, then connect again.",
                       "Der Ordner „\(Obsidian.memoryFolder)“ in diesem Obsidian-Notizordner führt woandershin. Benenne ihn im Finder um und verbinde dann erneut.")
            return
        }
        guard move(to: target) else { return }
        try? memory.ensureProfile()
        Obsidian.show(memory.profile?.url ?? target, fallback: target, known: vaults)
    }

    /// Only Mochi notes move; nothing is lost. The new folder is used only once everything is there.
    @discardableResult
    private func move(to url: URL) -> Bool {
        guard url.standardizedFileURL != memory.folder.standardizedFileURL else { return true }
        let result = memory.move(to: url)
        guard result.switched else {
            notice = t("The memory could not be moved there, so it stays in its folder. Choose a folder you can write to.",
                       "Das Gedächtnis ließ sich dorthin nicht verschieben und bleibt in seinem Ordner. Wähle einen Ordner, in den du schreiben kannst.")
            return false
        }
        settings.value.memoryFolder = url.path
        // Reading the other notes was allowed for one vault only: a new place asks again.
        if let allowed = settings.value.obsidianNotes,
           Obsidian.vault(containing: url)?.path != Obsidian.canonical(URL(fileURLWithPath: allowed)).path { settings.value.obsidianNotes = nil }
        notice = result.stayed.isEmpty ? nil : t("These notes changed while moving and stayed in the old folder: \(result.stayed.joined(separator: ", ")).",
                                                 "Diese Notizen wurden beim Umzug geändert und sind im alten Ordner geblieben: \(result.stayed.joined(separator: ", ")).")
        return true
    }

    static func day(_ iso: String) -> String? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]
        guard let date = formatter.date(from: iso) else { return nil }
        return date.formatted(.dateTime.day().month(.abbreviated).year().locale(L10n.language.locale))
    }
}

/// The idea in three steps, with a light that travels from one to the next: an agent learns something, it is
/// written into memory, and every agent knows it from its next start.
private struct HowItWorks: View {
    let team: [String]
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: still)) { clock in
            let phase = still ? 0.5 : (clock.date.timeIntervalSinceReferenceDate / 4.5).truncatingRemainder(dividingBy: 1)
            HStack(spacing: 0) {
                step(active: Self.near(phase, 0.0), title: t("An agent learns something", "Ein Agent lernt etwas"),
                     detail: t("while it works with you", "während er mit dir arbeitet")) {
                    MochiAvatar(key: team.first ?? "mochi", size: 34, round: true)
                }
                arrow(progress: Self.segment(phase, from: 0.08, to: 0.42))
                step(active: Self.near(phase, 0.5), title: t("It is saved here", "Es wird hier gespeichert"),
                     detail: t("as a note you can change", "als Notiz. Du kannst sie ändern")) {
                    Image(systemName: "brain").font(.system(size: 16, weight: .medium)).foregroundStyle(.white)
                        .frame(width: 34, height: 34).background(Desk.accent, in: Circle())
                }
                arrow(progress: Self.segment(phase, from: 0.58, to: 0.92))
                step(active: Self.near(phase, 1.0), title: t("Every agent knows it", "Jeder Agent weiß es"),
                     detail: t("from its next start", "ab seinem nächsten Start")) {
                    GroupAvatar(keys: team.isEmpty ? ["mochi"] : team, size: 34, round: true)
                }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(Desk.card.opacity(0.5), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    /// Close to `point` on the loop (with wrap-around), for the gentle highlight of the step the light is at.
    static func near(_ phase: Double, _ point: Double) -> Bool {
        let distance = min(abs(phase - point), 1 - abs(phase - point))
        return distance < 0.09
    }

    /// 0…1 while the light crosses an arrow, nil when it is elsewhere.
    static func segment(_ phase: Double, from: Double, to: Double) -> Double? {
        phase >= from && phase <= to ? (phase - from) / (to - from) : nil
    }

    private func step<Icon: View>(active: Bool, title: String, detail: String, @ViewBuilder icon: () -> Icon) -> some View {
        HStack(spacing: 10) {
            icon().scaleEffect(active ? 1.08 : 1).shadow(color: Desk.accent.opacity(active ? 0.6 : 0), radius: 8)
                .animation(.easeOut(duration: 0.3), value: active)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 12.5, weight: .semibold)).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                Text(detail).font(.system(size: 11.5)).foregroundStyle(Desk.dim).lineLimit(2).fixedSize(horizontal: false, vertical: true)
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private func arrow(progress: Double?) -> some View {
        GeometryReader { area in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.1)).frame(height: 2)
                if let progress {
                    Circle().fill(Desk.accent).frame(width: 7, height: 7).shadow(color: Desk.accent, radius: 5)
                        .offset(x: (area.size.width - 7) * progress)
                }
            }.frame(maxHeight: .infinity)
        }.frame(width: 44).padding(.horizontal, 6)
    }
}
