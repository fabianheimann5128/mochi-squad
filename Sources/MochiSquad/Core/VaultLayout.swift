import Foundation

/// How the memory vault is laid out (the same names as scripts/memory.py): an inbox, the daily notes by month, a
/// folder per squad with its overview note, the processes, the archive.
///
/// Each folder has an English and a German name. A new memory gets the names of the interface language; a memory that
/// has its folders already keeps them (in either language), and everything that looks for a folder finds both names.
enum VaultLayout: Sendable {
    typealias Names = (en: String, de: String)

    static let inbox: Names = ("00 Inbox", "00 Eingang")
    static let daily: Names = ("01 Daily notes", "01 Tagesnotizen")
    nonisolated static let squads = "02 Squads"
    static let processes: Names = ("03 Processes", "03 Abläufe")
    static let archived: Names = ("09 Archive", "09 Archiv")
    static let archive: Set<String> = [archived.en, archived.de]

    /// Whether this vault uses the German names: those of its folders that are there say so, else the interface language.
    static func german(_ root: URL) -> Bool {
        let all = [inbox, daily, processes, archived]
        if all.contains(where: { exists($0.de, in: root) }) { return true }
        if all.contains(where: { exists($0.en, in: root) }) { return false }
        return L10n.language == .de
    }

    /// The name of this folder in this vault: the one that is there, else the one the vault's other folders use.
    static func name(_ names: Names, in root: URL) -> String {
        if exists(names.de, in: root) { return names.de }
        if exists(names.en, in: root) { return names.en }
        return german(root) ? names.de : names.en
    }

    /// The folders a vault is given, in its names.
    static func folders(in root: URL) -> [String] {
        [name(inbox, in: root), name(daily, in: root), squads, name(processes, in: root), name(archived, in: root)]
    }

    /// "01 Daily notes/2026-12/2026-12-01.md" (or the German folder where the vault has it)
    static func dailyPath(in root: URL, for date: Date = Date(), calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let month = String(format: "%04d-%02d", parts.year ?? 0, parts.month ?? 0)
        return "\(name(daily, in: root))/\(month)/\(month)-\(String(format: "%02d", parts.day ?? 0)).md"
    }

    /// A new daily note: the date as title, an index on top (one line per thing done), the details below.
    static func dailyTemplate(for date: Date = Date()) -> String {
        let day = date.formatted(.iso8601.year().month().day())
        let title = date.formatted(.dateTime.weekday(.wide).day().month(.wide).year().locale(L10n.language.locale))
        return "---\ntype: \(t("daily", "tagesnotiz"))\ncreated: \(day)\n---\n# \(title)\n\n## Index\n\n\n## \(t("Details", "Details"))\n\n"
    }

    private static func exists(_ name: String, in root: URL) -> Bool {
        var info = stat()
        return lstat(root.appendingPathComponent(name).path, &info) == 0 && (info.st_mode & S_IFMT) == S_IFDIR
    }
}
