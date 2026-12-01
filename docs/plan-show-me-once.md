# Show me once: build plan

Branch `show-me-once`. Nothing is pushed or released without the maintainer's OK.

## Competitors (checked 1 Dec 2026)

- **Claude Cowork "Record a skill"** (Anthropic, July 2026; Mac only, Pro/Max/Team):
  - records the screen with voice narration;
  - turns it into an editable skill;
  - scheduled tasks exist, but recorded skills as routines are not documented.
- **ChatGPT/Codex "Record & Replay"** (OpenAI, June 2026; Mac, paid plans; not in the EEA, UK or Switzerland at launch):
  - demonstrate once, a skill with inputs, replayed via computer use, browser and plugins;
  - no narration or schedules documented.
- **Microsoft Skill Recorder** (open source, Aug 2026):
  - learns intent and steps, and adds schedules and triggers;
  - you build it yourself and need Copilot or your own API key, so it is not for laypeople.
- **OpenBot:** no demonstration feature.

So Mochi is not first. It sets itself apart by doing these things together:

- demonstrate, then a visible trial run, then a routine, in one flow;
- Claude **or** ChatGPT, open source, no lock-in to one lab;
- you see every picture before anything leaves, and raw pictures are deleted;
- the skill can be passed to other agents in the squad, and started from the iPhone and messengers;
- the watching Mochi.

## Design decisions (checked against the code)

1. **Recording:** a new `Demonstration` module, with no video.
   - **Events:**
     - global `NSEvent` monitors for mouse down/up only, never key events;
     - `NSWorkspace` app activation;
     - focus changes through Accessibility (`AXUIElement`).
   - **What each event keeps:** app, window title, role and label of the clicked element, and the URL for Safari/Chrome/Arc via Accessibility.
   - **Picture:** one picture of the front window through ScreenCaptureKit (`SCScreenshotManager`, macOS 14), at most 1280 px, JPEG.
   - **Field contents:** only the value of a text field when it loses focus, and only if it is not secure and passes the secret filter.
   - **Files:** FSEvents on Downloads, Desktop, Documents and the squad folder.
   - **Limits:** 15 minutes and 150 pictures; the overlay says when a limit is near.
2. **Never recorded:**
   - `AXSecureTextField`, or anything while `IsSecureEventInputEnabled()` is on;
   - Keychain Access, the Passwords app, 1Password, Bitwarden, Dashlane, LastPass and others, matched by bundle id;
   - Mochi Squad itself;
   - raw keystrokes.

   Every text goes through the secret filter. Today that is `MemoryStore.looksSecret`; we extend it with the stronger patterns from `history.py` `hide_secrets`.
3. **Storage:**
   - The recording lives in `AppPaths.folder("demos")/<id>/` (`log.json` plus pictures, 0700).
   - Before sending, a preview of all pictures; any picture can be removed.
   - To be read, the recording is copied to `<squad>/.mochi-squad/demos/<id>/`, because agents cannot read app data. Both copies are deleted once the skill exists, unless "Keep" is on.
4. **Narration:** the existing dictation, with two changes:
   - it keeps listening while Mochi is in the background (today it stops then);
   - each final segment gets a timestamp, so it can be matched to the steps.
5. **Understanding:** the agent gets the log, pictures and narration through its normal program.
   - **Input:** the same path as chat attachments (`Attachments`, `manager.post`/`launch`).
   - **Output:** it answers with a new tool, `propose_demo_skill`, containing summary, trigger, steps, variables, success check, "what to do when it looks different", and its open question.
   - The app checks this and shows the card. There are no new keys.
6. **Skill:**
   - a normal `SKILL.md` through `SkillStore.importing`;
   - a new optional field `demonstrated: Date` in `Skill`, shown in Skills as "Demonstrated on …".
7. **Trial run:**
   - in the chat, always visible, with the existing live steps;
   - before it starts, the agent marks each step "I can do this alone" or "I need you here";
   - screen control only if the agent has it switched on;
   - asking before money, sending and deleting stays.
8. **Routine:** routines never operate the screen today (`launcher.py` switches it off, `SECURITY.md` says so). Proposal: **keep it that way.**
   - "From now on, regularly" is offered when the trial run worked **without** screen control: files, web, connected services.
   - If a step needs the screen, Mochi says so plainly ("This step needs your screen; I'll remind you and do it while you watch").
   - The alternative, a deliberate exception with its own approval, would be a security change that needs your OK.
9. **Watching Mochi:** a new `NSPanel` (floating, does not take focus, on all Spaces) at the screen edge.
   - It shows the agent's Mochi with eyes that follow the pointer, a short reaction for each step, and a step counter.
   - Buttons: "Done", "Pause", "Cancel".
   - A red recording dot is always visible.
   - With "Reduce motion" there is no eye movement or bouncing.
10. **macOS permissions** (Screen Recording, Accessibility) are asked for only at the first "Show me", after an explanation card. Without them it stops cleanly, with a "Open Settings" button.

## Files affected

**New:**
- `Sources/MochiSquad/Sessions/Demonstration.swift` (recording, events, limits, filters)
- `Sources/MochiSquad/Sessions/DemoCapture.swift` (ScreenCaptureKit, Accessibility)
- `Sources/MochiSquad/UI/DemoOverlay.swift` (the watching Mochi, `NSPanel`)
- `Sources/MochiSquad/UI/DemoCards.swift` (intro/permissions card, preview, summary card with 3 buttons, step correction)
- `Tests/MochiSquadTests/DemonstrationTests.swift`
- `Tests/MochiSquadTests/Fixtures/demo-invoice/` (fixed example log)

**Changed:**
- `Core/Skills.swift` (`demonstrated`)
- `UI/SkillsView.swift` (mark)
- `Core/Memory.swift` (secret filter)
- `UI/SpeechInput.swift` (background mode, timestamps)
- `UI/ChatView.swift` ("Show me" button, cards)
- `Sessions/SessionManager.swift` + `scripts/bridge.py` (`propose_demo_skill`, also for non-coordinators)
- `scripts/launcher.py` (briefing on demonstration skills)
- `UI/RoutineFromChat.swift` / `Sessions/Routines.swift` (routine only after a successful trial run)
- `Resources/Info.plist` (text for Screen Recording)
- `SECURITY.md`, `README.md` ("Where is my data?"), `CHANGELOG.md`/`.de.md`, `scripts/mochi-guide.md`

## Order

1. Sample piece: recording, summary in the chat and skill, using the invoice example (no routine). **Shown to the maintainer.**
2. Trial run and routine.
3. Polish: overlay, explanation cards, correcting steps, docs, tests.
4. Later: iPhone, Marketplace.

## Open questions for the maintainer

- Final name. Suggestion: button "Show me" / „Zeig's mir“; feature "Show me once" / „Zeig's mir einmal“.
- Routines with screen control: keep it off (proposal), or a deliberate exception?
- Self-testing:
  - The maintainer has to grant Screen Recording and Accessibility once for the test copy in System Settings, since Claude may not approve that.
  - Claude needs access to the test copy (computer use) to click through it.
- Invoice example: which apps? Proposal: Apple Mail + Numbers, with a test mailbox and no real account.
