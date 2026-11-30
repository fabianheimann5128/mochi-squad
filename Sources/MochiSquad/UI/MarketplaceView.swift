import AppKit
import SwiftUI

/// The marketplace: ready-made squads, checked and published by the Mochi Squad project. One click puts a whole
/// team into a folder; every agent stays editable afterwards.
struct MarketplaceView: View {
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var agents: AgentStore
    @EnvironmentObject private var team: TeamLog
    @EnvironmentObject private var nav: Navigation
    @Environment(\.dismiss) private var dismiss
    @StateObject private var market = Marketplace()
    @State private var open: String?
    @State private var installing: SquadListing?
    @State private var folder: URL?
    @State private var problem: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            if let installing, let folder {
                confirm(installing, folder: folder)
            } else {
                list
            }
        }
        .padding(24).frame(width: 680).frame(minHeight: 520, maxHeight: 760)
        .task { await market.refresh() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Marketplace").font(.system(size: 22, weight: .semibold))
                Spacer()
                Button(t("Done", "Fertig")) { dismiss() }.buttonStyle(.primaryPill).keyboardShortcut(.cancelAction)
            }
            Text(t("Ready-made squads for one job each, put together and checked by the Mochi Squad team. One click adds the whole team in its own folder. You can change every agent afterwards.",
                   "Fertige Squads für je eine Aufgabe, zusammengestellt und geprüft vom Mochi-Squad-Team. Ein Klick legt das ganze Team in einem eigenen Ordner an. Jeden Agenten kannst du danach ändern."))
                .explanation()
        }
        .padding(.bottom, 4)
    }

    private var list: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                if market.squads.isEmpty {
                    Text(t("No squads yet. Check your internet connection and open the marketplace again.",
                           "Noch keine Squads. Prüfe deine Internetverbindung und öffne den Marketplace noch einmal."))
                        .font(.system(size: 13)).foregroundStyle(Desk.dim).frame(maxWidth: .infinity).padding(.vertical, 60)
                }
                ForEach(market.squads) { card($0) }
            }.padding(.vertical, 2)
        }
    }

    private func card(_ squad: SquadListing) -> some View {
        let expanded = open == squad.id
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: squad.symbol).font(.system(size: 20, weight: .semibold)).foregroundStyle(Desk.accent)
                    .frame(width: 48, height: 48).background(Desk.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        Text(squad.name.text).font(.system(size: 16, weight: .semibold)).foregroundStyle(Desk.text)
                        Label(t("Checked", "Geprüft"), systemImage: "checkmark.seal.fill").font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Desk.accent).padding(.horizontal, 8).frame(height: 20).background(Desk.accent.opacity(0.12), in: Capsule())
                            .help(t("Published by the Mochi Squad team", "Vom Mochi-Squad-Team veröffentlicht"))
                    }
                    Text(squad.tagline.text).font(.system(size: 13)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            members(squad, expanded: expanded)
            if expanded {
                Text(squad.description.text).explanation(13)
            }
            HStack(spacing: 10) {
                Button { withAnimation(.easeOut(duration: 0.15)) { open = expanded ? nil : squad.id } } label: {
                    Label(expanded ? t("Less", "Weniger") : t("What the agents do", "Was die Agenten machen"),
                          systemImage: expanded ? "chevron.up" : "chevron.down")
                }.buttonStyle(.pill)
                Spacer()
                Button { problem = nil; folder = Marketplace.suggestedFolder(for: squad); installing = squad } label: {
                    Label(t("Add squad", "Squad hinzufügen"), systemImage: "plus")
                }.buttonStyle(.primaryPill)
            }
        }
        .padding(18)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Desk.edge) }
    }

    @ViewBuilder private func members(_ squad: SquadListing, expanded: Bool) -> some View {
        if expanded {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(squad.members, id: \.name) { member in
                    HStack(alignment: .top, spacing: 10) {
                        initial(member.name)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(member.name) · \(member.job.text)").font(.system(size: 13, weight: .semibold)).foregroundStyle(Desk.text)
                            Text(member.instructions.text).font(.system(size: 12.5)).foregroundStyle(Desk.dim).lineSpacing(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        } else {
            HStack(spacing: 8) {
                ForEach(squad.members, id: \.name) { member in
                    HStack(spacing: 6) {
                        initial(member.name)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(member.name).font(.system(size: 12, weight: .semibold)).foregroundStyle(Desk.text)
                            Text(member.job.text).font(.system(size: 11)).foregroundStyle(Desk.faint).lineLimit(1)
                        }
                    }
                    .padding(.leading, 4).padding(.trailing, 10).frame(height: 36)
                    .background(Desk.canvas.opacity(0.55), in: Capsule())
                }
            }
        }
    }

    private func initial(_ name: String) -> some View {
        Text(String(name.prefix(1)).uppercased()).font(.system(size: 12, weight: .bold)).foregroundStyle(Desk.text)
            .frame(width: 28, height: 28).background(Desk.pillSelected, in: Circle())
    }

    // MARK: Adding a squad

    private func confirm(_ squad: SquadListing, folder: URL) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                Image(systemName: squad.symbol).font(.system(size: 17, weight: .semibold)).foregroundStyle(Desk.accent)
                    .frame(width: 40, height: 40).background(Desk.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                Text(t("Add “\(squad.name.text)”?", "„\(squad.name.text)“ hinzufügen?")).font(.system(size: 17, weight: .semibold))
            }
            VStack(alignment: .leading, spacing: 8) {
                Text(t("The squad gets its own folder. Your agents save everything they make there.",
                       "Der Squad bekommt einen eigenen Ordner. Dort legen deine Agenten alles ab, was sie machen."))
                    .explanation(13)
                HStack(spacing: 10) {
                    Image(systemName: "folder.fill").foregroundStyle(Desk.accent)
                    Text(display(folder)).font(.system(size: 13, weight: .medium)).lineLimit(1).truncationMode(.middle)
                    Spacer()
                    Button(t("Other folder …", "Anderer Ordner …")) { chooseFolder() }.buttonStyle(.pill)
                }
                .padding(.horizontal, 12).frame(height: 44).field(12)
            }
            VStack(alignment: .leading, spacing: 6) {
                bullet("person.3.fill", t("\(squad.members.count) agents join: \(squad.members.map(\.name).joined(separator: ", ")). Your coordinator leads them.",
                                          "\(squad.members.count) Agenten kommen dazu: \(squad.members.map(\.name).joined(separator: ", ")). Dein Koordinator leitet sie an."))
                bullet("lock.fill", t("They may only work inside this folder. Nothing is published or bought without your OK.",
                                      "Sie dürfen nur in diesem Ordner arbeiten. Ohne dein OK wird nichts veröffentlicht oder gekauft."))
                bullet("slider.horizontal.3", t("Name, job, model and rights of every agent can be changed at any time.",
                                                "Name, Aufgabe, Modell und Rechte jedes Agenten kannst du jederzeit ändern."))
            }
            if let problem {
                Label(problem, systemImage: "exclamationmark.triangle.fill").font(.system(size: 12.5)).foregroundStyle(Desk.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            HStack {
                Button(t("Back", "Zurück")) { installing = nil; self.folder = nil }.buttonStyle(.pill)
                Spacer()
                Button(t("Add squad", "Squad hinzufügen")) { install(squad, into: folder) }.buttonStyle(.primaryPill).keyboardShortcut(.defaultAction)
            }
        }
        .padding(20).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func bullet(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol).font(.system(size: 12)).foregroundStyle(Desk.faint).frame(width: 18)
            Text(text).font(.system(size: 13)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func display(_ folder: URL) -> String {
        let home = NSHomeDirectory()
        return folder.path.hasPrefix(home + "/") ? "~" + folder.path.dropFirst(home.count) : folder.path
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = t("Choose", "Auswählen")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        folder = url
    }

    private func install(_ squad: SquadListing, into folder: URL) {
        switch Marketplace.install(squad, into: folder, settings: settings, agents: agents) {
        case .failure(let error):
            problem = error.message
        case .success(let done):
            var line = t("🧩 \(squad.name.text) from the marketplace: \(done.added.joined(separator: ", ")) joined the squad. Tell your coordinator what you have in mind, and the team gets going.",
                         "🧩 \(squad.name.text) aus dem Marketplace: \(done.added.joined(separator: ", ")) sind im Squad. Schreib deinem Koordinator, was du vorhast, dann legt das Team los.")
            if !done.skipped.isEmpty {
                line += t(" Already here, so left out: \(done.skipped.joined(separator: ", ")).",
                          " Schon da und darum ausgelassen: \(done.skipped.joined(separator: ", ")).")
            }
            team.notice(line, project: done.folder.path)
            nav.project = done.folder
            dismiss()
        }
    }
}
