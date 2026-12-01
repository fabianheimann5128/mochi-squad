import Foundation

/// How the memory vault is laid out (the same names as scripts/memory.py): an inbox, the daily notes by month, a
/// folder per squad with its overview note, the processes, the archive.
enum VaultLayout: Sendable {
    static let inbox = "00 Eingang"
    static let daily = "01 Tagesnotizen"
    nonisolated static let squads = "02 Squads"
    static let processes = "03 Abläufe"
    static let archive: Set<String> = ["09 Archiv", "09 Archive"]
    static let folders = [inbox, daily, squads, processes, "09 Archiv"]

    /// "01 Tagesnotizen/2026-12/2026-12-01.md"
    static func dailyPath(for date: Date = Date(), calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let month = String(format: "%04d-%02d", parts.year ?? 0, parts.month ?? 0)
        return "\(daily)/\(month)/\(month)-\(String(format: "%02d", parts.day ?? 0)).md"
    }

    /// A new daily note: the date as title, an index on top (one line per thing done), the details below.
    static func dailyTemplate(for date: Date = Date()) -> String {
        let day = date.formatted(.iso8601.year().month().day())
        let title = date.formatted(.dateTime.weekday(.wide).day().month(.wide).year().locale(L10n.language.locale))
        return "---\ntype: \(t("daily", "tagesnotiz"))\ncreated: \(day)\n---\n# \(title)\n\n## Index\n\n\n## \(t("Details", "Details"))\n\n"
    }
}
