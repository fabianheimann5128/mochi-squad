---
title: Dictation and attachments
summary: Speak a message instead of typing it, and send images or files along.
app: 0.3.2
---

## Dictate

1. Click the microphone in the input field (**Dictate a message**).
2. Speak. A level display shows that it hears you.
3. Click it again (**Stop recording**), or just send.

The first time, macOS asks to allow Mochi Squad the microphone and speech recognition. If you said no, allow it in System Settings › Privacy & Security.

Recording ends when you send, when you press stop, and as soon as the app goes to the background. Dictation works in agent chats and in the squad chat.

Words you said appear in the field while you speak and are kept exactly once. You can type while dictating; your typing stays.

With a whiteboard open beside the chat, the microphone works as a conversation: each sentence goes out by itself after a pause, and the microphone stays on. See [Whiteboard](whiteboard.md).

## Recognition and language {#recognition}

- **macOS 26 and newer:** Mochi Squad uses Apple's SpeechAnalyzer, which recognises speech on the Mac itself; the audio stays on your Mac. The first time you dictate in a language, macOS downloads its speech model once; a line next to the microphone says so (*Loading the speech model for … once …*). If SpeechAnalyzer does not offer your language, the older recogniser takes over.
- **macOS 14 and 15**, and languages SpeechAnalyzer does not offer: the app uses the older recogniser, on the Mac only. Dictation never falls back to Apple's servers on its own. If the Mac cannot recognise the language by itself, dictation does not start and says why.
- **Allow Apple's servers:** a switch in [Settings](settings.md) under **Language**, off until you turn it on. Switched on, the older recogniser uses Apple's servers, and the recording and the names of your agents and squads go to Apple.
- **Squad vocabulary:** the recogniser is given the names of your squad's agents, your coordinator and your squads, plus a few fixed terms such as Mochi, Claude, Codex and Obsidian, and nothing else. Apple does not clearly document how much this helps.
- **Dictation language:** in [Settings](settings.md), **Dictation** sits under **Language**, right below **App**: **Like the app**, **Deutsch** or **English**. So you can dictate German with an English interface, for example.

## Attach images and files

- Click the paperclip (**Attach images or files**), or drag files onto the input field.
- A preview appears above the field. The **×** on it removes the file again.
- Send as usual.

Attachments work in an agent's own chat.

## Where attachments go

Attached files are copied into the project, under `.mochi-squad/attachments`, and stay there. Every agent of the project can read them.

- A file may be up to 100 MB. Folders are not attached.
- In a read-only project, files cannot be attached. Your text can still be sent.
- If one of several files cannot be attached, none is.
- In the chat, a click opens an image. Other files are shown in Finder and never run.
