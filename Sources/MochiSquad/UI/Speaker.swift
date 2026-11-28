import AVFoundation
import MochiLink
import SwiftUI

/// Mochi answers aloud: after a message that was dictated, its answer is read; with the speaker switched on, every answer.
/// The voice is the best one macOS has installed for the interface language.
@MainActor final class Speaker: ObservableObject {
    static let shared = Speaker()

    @Published var readAloud = UserDefaults.standard.bool(forKey: "readAnswersAloud") {
        didSet {
            UserDefaults.standard.set(readAloud, forKey: "readAnswersAloud")
            if !readAloud {
                synthesizer.stopSpeaking(at: .immediate)
                // No old dictation mark may make the next typed message's answer speak.
                dictated = false
                expecting.removeAll()
            }
        }
    }
    /// The draft being written was dictated (set by the microphone, used by the next send).
    var dictated = false
    /// Chats whose next answer is read because the message was spoken.
    private var expecting = Set<String>()
    private let synthesizer = AVSpeechSynthesizer()

    /// A message went out in `chat`.
    func sent(in chat: String) {
        if dictated { expecting.insert(chat) }
        dictated = false
    }

    /// An answer arrived in `chat`.
    func answer(_ text: String, in chat: String) {
        // The mark is used up by every answer, also while every answer is read anyway.
        let spoken = expecting.remove(chat) != nil
        guard readAloud || spoken else { return }
        speak(text)
    }

    func speak(_ text: String) {
        let plain = SpokenText.plain(text)
        guard !plain.isEmpty else { return }
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: plain)
        utterance.voice = Self.bestVoice()
        synthesizer.speak(utterance)
    }

    func stop() { synthesizer.stopSpeaking(at: .immediate) }

    static func bestVoice() -> AVSpeechSynthesisVoice? {
        let code = L10n.language == .de ? "de-DE" : "en-US"
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == code }
        return voices.first { $0.quality == .premium } ?? voices.first { $0.quality == .enhanced } ?? AVSpeechSynthesisVoice(language: code)
    }
}

/// The speaker switch in a chat's header.
struct SpeakerToggle: View {
    @ObservedObject private var speaker = Speaker.shared

    var body: some View {
        Button { speaker.readAloud.toggle() } label: {
            Image(systemName: speaker.readAloud ? "speaker.wave.2.fill" : "speaker.slash").font(.system(size: 13))
                .foregroundStyle(speaker.readAloud ? Desk.text : Desk.dim)
                .frame(width: 36, height: 36).background(Desk.glass, in: Circle())
                .overlay { Circle().strokeBorder(Desk.glassStroke) }.contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(speaker.readAloud ? t("Stop reading answers aloud", "Antworten nicht mehr vorlesen")
                                : t("Read answers aloud (answers to dictated messages are always read)", "Antworten vorlesen (Antworten auf eingesprochene Nachrichten werden immer vorgelesen)"))
        .accessibilityLabel(speaker.readAloud ? t("Stop reading answers aloud", "Antworten nicht mehr vorlesen") : t("Read answers aloud", "Antworten vorlesen"))
    }
}

/// Reads an agent's answer once its session has finished the turn.
struct AnswerReader: View {
    @ObservedObject var session: AgentSession
    let chat: String
    let latest: () -> String?

    var body: some View {
        Color.clear.frame(width: 0, height: 0)
            .onChange(of: session.working) { was, now in
                guard was, !now else { return }
                Task { @MainActor in
                    // The client writes its history a moment after it stops working.
                    try? await Task.sleep(for: .milliseconds(900))
                    if let text = latest() { Speaker.shared.answer(text, in: chat) }
                }
            }
    }
}
