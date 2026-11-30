import AVFoundation
import Foundation
import Speech

/// Voice messages from Telegram or WhatsApp, turned into text on this Mac. The recognition runs on the Mac itself;
/// Apple's servers are used only when the user allowed that for dictation in the settings (`serverDictation`).
enum VoiceNote {
    enum Failure: Error, Equatable {
        /// Speech recognition is not allowed for the app.
        case notAllowed
        /// This Mac cannot recognise the language on its own, and the servers are not allowed.
        case notOnDevice
        /// The file is not audio macOS can read, or it is too long.
        case unreadable
        /// Nothing was understood.
        case empty

        /// One sentence for the messenger, in the user's language.
        var reply: String {
            switch self {
            case .notAllowed:
                return t("I may not recognise speech on your Mac yet. Allow it in System Settings › Privacy & Security › Speech Recognition for Mochi Squad, or write to me.",
                         "Ich darf auf deinem Mac noch keine Sprache erkennen. Erlaube es in den Systemeinstellungen › Datenschutz & Sicherheit › Spracherkennung für Mochi Squad, oder schreib mir.")
            case .notOnDevice:
                return t("Your Mac cannot understand this language on its own. Please write to me, or allow online dictation in Mochi Squad's settings.",
                         "Dein Mac versteht diese Sprache nicht allein. Schreib mir bitte, oder erlaube in den Einstellungen von Mochi Squad das Online-Diktat.")
            case .unreadable:
                return t("I could not play this voice message. Please send it again or write to me.",
                         "Diese Sprachnachricht konnte ich nicht abspielen. Schick sie bitte noch einmal oder schreib mir.")
            case .empty:
                return t("I could not understand anything in this voice message. Please try again or write to me.",
                         "In dieser Sprachnachricht habe ich nichts verstanden. Versuch es bitte noch einmal oder schreib mir.")
            }
        }
    }

    /// Longest voice message that is transcribed (the recognizer's own limit is about a minute per request on older
    /// systems; longer ones are cut, which is said in the text).
    static let maxSeconds: Double = 10 * 60

    /// The text of a voice message, or why not. Asks for speech recognition only now, the first time it is needed.
    static func transcribe(_ file: URL, locale: Locale, serverAllowed: Bool) async -> Result<String, Failure> {
        guard let audio = try? AVAudioFile(forReading: file), audio.length > 0 else { return .failure(.unreadable) }
        let seconds = Double(audio.length) / audio.processingFormat.sampleRate
        guard seconds <= maxSeconds else { return .failure(.unreadable) }
        guard await allowed() else { return .failure(.notAllowed) }
        guard let recognizer = SFSpeechRecognizer(locale: locale) ?? SFSpeechRecognizer() else { return .failure(.notOnDevice) }
        let onDevice = recognizer.supportsOnDeviceRecognition
        guard onDevice || serverAllowed else { return .failure(.notOnDevice) }
        let request = SFSpeechURLRecognitionRequest(url: file)
        request.requiresOnDeviceRecognition = onDevice
        request.shouldReportPartialResults = false
        request.addsPunctuation = true
        return await withCheckedContinuation { continuation in
            var finished = false
            recognizer.recognitionTask(with: request) { result, error in
                guard !finished else { return }
                if let result, result.isFinal {
                    finished = true
                    let text = result.bestTranscription.formattedString.trimmingCharacters(in: .whitespacesAndNewlines)
                    continuation.resume(returning: text.isEmpty ? .failure(.empty) : .success(text))
                } else if error != nil {
                    finished = true
                    continuation.resume(returning: .failure(.empty))
                }
            }
        }
    }

    private static func allowed() async -> Bool {
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized: return true
        case .notDetermined:
            return await withCheckedContinuation { continuation in
                SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0 == .authorized) }
            }
        default: return false
        }
    }

    /// The message the coordinator gets: what was said, marked as a voice message.
    static func message(_ text: String) -> String {
        t("🎤 (voice message) ", "🎤 (Sprachnachricht) ") + text
    }
}
