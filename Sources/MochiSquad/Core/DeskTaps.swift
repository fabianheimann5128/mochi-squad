import Foundation
import DeskTapCore

/// Desk taps: the desk beside the MacBook as four buttons. The built-in microphone hears a tap, and the classifier
/// that the user trained with ten taps per zone tells where it was. The signal processing is Holo's (Packages/DeskTap).

/// The four places beside the MacBook, as the user sees the desk from above: the upper ones by the display, the lower
/// ones by the trackpad.
extension DeskZone {
    var title: String {
        switch self {
        case .leftTop: return t("Upper left", "Links oben")
        case .leftBottom: return t("Lower left", "Links unten")
        case .rightTop: return t("Upper right", "Rechts oben")
        case .rightBottom: return t("Lower right", "Rechts unten")
        }
    }

    /// Where to tap, in one line for the calibration.
    var whereToTap: String {
        switch self {
        case .leftTop: return t("Tap the desk left of the MacBook, level with the display.", "Tipp links neben dem MacBook auf den Tisch, auf Höhe des Bildschirms.")
        case .leftBottom: return t("Tap the desk left of the MacBook, level with the trackpad.", "Tipp links neben dem MacBook auf den Tisch, auf Höhe des Trackpads.")
        case .rightTop: return t("Tap the desk right of the MacBook, level with the display.", "Tipp rechts neben dem MacBook auf den Tisch, auf Höhe des Bildschirms.")
        case .rightBottom: return t("Tap the desk right of the MacBook, level with the trackpad.", "Tipp rechts neben dem MacBook auf den Tisch, auf Höhe des Trackpads.")
        }
    }

    /// The order of the calibration: around the MacBook, clockwise from the upper left.
    static let calibrationOrder: [DeskZone] = [.leftTop, .rightTop, .rightBottom, .leftBottom]
}

/// What a tap on one zone does.
struct DeskTapAction: Codable, Equatable {
    enum Kind: String, Codable, CaseIterable, Identifiable {
        case none, dictate, look, whiteboard, routine, app, website, shortcut
        var id: String { rawValue }

        var title: String {
            switch self {
            case .none: return t("Nothing", "Nichts")
            case .dictate: return t("Talk to Mochi", "Mit Mochi sprechen")
            case .look: return t("Show Mochi the screen", "Mochi den Bildschirm zeigen")
            case .whiteboard: return t("Open or close the whiteboard", "Whiteboard auf- und zuklappen")
            case .routine: return t("Run a routine", "Routine starten")
            case .app: return t("Open an app", "App öffnen")
            case .website: return t("Open a website", "Webseite öffnen")
            case .shortcut: return t("Run a shortcut", "Kurzbefehl ausführen")
            }
        }

        /// The few words on the desk's tile.
        var short: String {
            switch self {
            case .none: return t("Nothing", "Nichts")
            case .dictate: return t("Talk", "Sprechen")
            case .look: return t("Show screen", "Bildschirm zeigen")
            case .whiteboard: return t("Whiteboard", "Whiteboard")
            case .routine: return t("Routine", "Routine")
            case .app: return t("App", "App")
            case .website: return t("Website", "Webseite")
            case .shortcut: return t("Shortcut", "Kurzbefehl")
            }
        }

        var symbol: String {
            switch self {
            case .none: return "circle.dashed"
            case .dictate: return "mic.fill"
            case .look: return "eye.fill"
            case .whiteboard: return "rectangle.on.rectangle"
            case .routine: return "clock.arrow.circlepath"
            case .app: return "app.fill"
            case .website: return "globe"
            case .shortcut: return "square.stack.3d.up.fill"
            }
        }

        /// Kinds that need something more: which routine, app, address or shortcut.
        var needsValue: Bool { [.routine, .app, .website, .shortcut].contains(self) }
    }

    var kind: Kind = .none
    /// The routine's id, the app's path, the web address or the shortcut's name.
    var value: String?

    var isSet: Bool { kind != .none && (!kind.needsValue || !(value ?? "").trimmingCharacters(in: .whitespaces).isEmpty) }
}

/// Everything desk taps keep: whether they are on, what each zone does and the trained classifier. Lies in
/// desk-taps.json beside settings.json, because the classifier carries the 40 calibration taps.
struct DeskTapConfig: Codable, Equatable {
    var enabled = false
    /// By zone (DeskZone's raw value as text, so the JSON stays an object).
    var actions: [String: DeskTapAction] = DeskTapConfig.starterActions
    var classifier: TrainedTapClassifier?
    /// How many of the calibration taps the classifier puts in the right zone when each is left out once (0…1).
    var accuracy: Double?
    var calibratedAt: Date?

    /// A first set that shows at once what the desk can do; each zone can be changed.
    static let starterActions: [String: DeskTapAction] = [
        key(.leftBottom): DeskTapAction(kind: .dictate),
        key(.rightBottom): DeskTapAction(kind: .look),
        key(.leftTop): DeskTapAction(kind: .whiteboard),
        key(.rightTop): DeskTapAction(kind: .none),
    ]

    static func key(_ zone: DeskZone) -> String { String(zone.rawValue) }

    func action(for zone: DeskZone) -> DeskTapAction { actions[Self.key(zone)] ?? DeskTapAction() }
    mutating func set(_ action: DeskTapAction, for zone: DeskZone) { actions[Self.key(zone)] = action }

    var calibrated: Bool { classifier != nil }
}

/// The ten taps per zone the user is giving right now, in the order of `DeskZone.calibrationOrder`.
struct DeskTapCalibration: Equatable {
    static let tapsPerZone = 10
    var samples: [LabeledTap] = []
    /// Why the last tap did not count (too soft, too loud, noisy), until the next one counts.
    var issue: String?

    func count(_ zone: DeskZone) -> Int { samples.filter { $0.zone == zone }.count }

    var zone: DeskZone? { DeskZone.calibrationOrder.first { count($0) < Self.tapsPerZone } }
    var done: Bool { zone == nil }
    var total: Int { samples.count }
    static var needed: Int { tapsPerZone * DeskZone.allCases.count }

    /// Trains the classifier on the taps and measures how well it tells the zones apart.
    func train() throws -> (TrainedTapClassifier, Double) {
        let classifier = try TrainedTapClassifier.train(positiveExamples: samples)
        let check = try ClassifierEvaluator.leaveOneOut(samples)
        return (classifier, check.accuracy)
    }
}

extension GuidedCaptureQualityIssue {
    /// The calibration's hint, in the user's language.
    var hint: String {
        switch self {
        case .weak: return t("That was too soft. Tap a little firmer.", "Das war zu leise. Tipp etwas fester.")
        case .noisy: return t("Too much noise around. Wait for a quiet moment.", "Gerade ist es zu laut. Warte auf einen ruhigen Moment.")
        case .clipped: return t("That was too hard. Tap a little softer.", "Das war zu fest. Tipp etwas sanfter.")
        }
    }
}

@MainActor enum DeskTapStore {
    static var file: URL { AppPaths.file("desk-taps.json") }
    static func load() -> DeskTapConfig { JSONFile.load(DeskTapConfig.self, from: file) ?? DeskTapConfig() }
    static func save(_ config: DeskTapConfig) {
        SaveGuard.save(t("desk tap settings", "Tisch-Tipp-Einstellungen")) { try JSONFile.save(config, to: file) }
    }
}
