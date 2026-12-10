import Foundation
import os
import UserNotifications

/// Mac notifications for results that arrive while the user looks elsewhere, such as a finished routine.
/// macOS asks once for permission; without it, nothing is shown and nothing fails.
enum Notifier {
    private static let posting = OSAllocatedUnfairLock(initialState: 0)
    /// Notifications handed to macOS whose posting has not finished yet (an app woken in the background waits for
    /// them before it quits again).
    static var inFlight: Int { posting.withLock { $0 } }

    static func post(title: String, body: String) {
        // Only an app has a notification centre; a test run or a plain build would stop here.
        guard Bundle.main.bundleURL.pathExtension == "app" else { return }
        posting.withLock { $0 += 1 }
        let done: @Sendable (Error?) -> Void = { _ in posting.withLock { $0 -= 1 } }
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return done(nil) }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = String(body.prefix(400))
            content.sound = .default
            center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil), withCompletionHandler: done)
        }
    }

    /// The part of a routine's answer that fits a notification: the last lines, without blank ones.
    static func summary(of output: String, limit: Int = 300) -> String {
        let lines = output.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        var picked = [String]()
        for line in lines.reversed() {
            if picked.joined(separator: " ").count + line.count > limit, !picked.isEmpty { break }
            picked.insert(line, at: 0)
        }
        let text = picked.joined(separator: " ")
        return text.count > limit ? String(text.prefix(limit - 1)) + "…" : text
    }
}

/// A run or chat that failed because the sign-in of its program ran out ("Failed to authenticate … Run `claude auth
/// login`", "Invalid API key", "Please run /login", Codex's "codex login"). Such a raw note is shown as one plain
/// sentence with what to do; the program's own words stay under "Details".
enum SignInTrouble {
    private static let claudeSigns = ["failed to authenticate", "invalid api key", "please run /login", "run /login",
                                      "not logged in", "oauth token has expired", "claude auth login", "claude setup-token",
                                      "authentication_error", "reached its time limit and cannot be renewed"]
    private static let codexSigns = ["codex login", "access token could not be refreshed", "refresh token was already used",
                                     "refresh_token_reused", "token_expired", "please sign in again", "please log in again"]

    /// What only the programs' own notes say; a model's answer about some other login ("Gmail is not logged in",
    /// "Failed to authenticate with the mailbox") does not.
    private static let strongSigns = ["please run /login", "oauth token has expired", "claude auth login", "claude setup-token",
                                      "authentication_error", "reached its time limit and cannot be renewed", "codex login"]
    /// Signs that name Codex itself; the generic ones ("please sign in again") count for Codex only when Claude's own
    /// signs are missing.
    private static let codexOwnSigns = ["codex login", "access token could not be refreshed", "refresh token was already used",
                                        "refresh_token_reused"]

    /// The program whose sign-in ran out, or nil when the text is no such note. `strict` for text that may be a
    /// model's answer rather than the program's own note.
    static func provider(in text: String, strict: Bool = false) -> Provider? {
        let lower = text.lowercased()
        if strict, !strongSigns.contains(where: lower.contains) { return nil }
        if codexOwnSigns.contains(where: lower.contains) || (lower.contains("not logged in") && lower.contains("codex")) { return .codex }
        if claudeSigns.contains(where: lower.contains) { return .claude }
        if codexSigns.contains(where: lower.contains) { return .codex }
        return nil
    }

    /// The plain sentence: for routines (notifications, the run log) or for a chat.
    static func message(_ provider: Provider, routines: Bool) -> String {
        let plan = provider == .codex ? "ChatGPT" : "Claude"
        return routines
            ? t("Your \(plan) sign-in has expired, so routines cannot run. Sign in again; it takes a minute.",
                "Deine Anmeldung bei \(plan) ist abgelaufen, deshalb können Routinen nicht laufen. Melde dich neu an; das dauert eine Minute.")
            : t("Your \(plan) sign-in has expired. Sign in again; it takes a minute.",
                "Deine Anmeldung bei \(plan) ist abgelaufen. Melde dich neu an; das dauert eine Minute.")
    }
}
