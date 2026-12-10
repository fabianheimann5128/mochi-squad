# What's new

## Next version

- **Job applications: sending only after your click.** Mochi can no longer switch the sending plan on, or send more, by itself: it shows you a card, and you confirm it with a click on your Mac, in the chat or on the page "Sending plan". From the phone or a messenger it cannot be switched on. Pausing works at once.
  - **A daily limit again:** at most 30 applications a day (5, 10, 20 or 30), and the plan shows "up to … a day". Sending stops there.
  - **No double applications:** Mochi checks every company, role and posting you applied to, rejections included, before it sends.
  - **Reply checks without the web:** checking your mailbox for replies and invoices no longer uses the internet. Price checks and sending still do, and say so.
  - **Import:** a spreadsheet without an ID column no longer doubles everything when you import it again.
  - **Office hours:** a new sending plan sends from 8:00 to 18:00, Monday to Friday. A plan you already have keeps its hours.
  - **The reply check rests** while no application waits for a reply, instead of asking twice an hour for nothing.
- **Routines in your chat read calmly.** A routine's run shows as one small line (“Routine ‘Replies to applications’ checked at 09:52”) instead of a long message in your name; "nothing new" stays out.
- **An expired sign-in says what to do.** Instead of a technical note you read that your sign-in has expired, with a button to sign in again; the note itself is under "Details".
- **Helpers never get more rights than your Mochi.** If your Mochi may only look, its helpers only look too, and Mochi tells you when a task needs more rights.
- **More secrets locked.** Agents can no longer read the histories of your shell and other consoles, nor a few more places where keys are kept.
- **Finance: correct numbers.**
  - Dates like "15.01.24" from DKB or Sparkasse are read as 2024; bookings saved with a wrong year are repaired.
  - Identical bookings in one statement are all kept, and importing the same file again adds nothing.
  - A booking from a statement and the same one from your bank connection count once.
  - Totals count only your main currency; bookings in other currencies stay listed, with a note saying how many were left out.
  - "1.234,56-" and "(12.50)" count as spending, "€" counts as euro, and dates like 15/01/2024 are read again.
  - A subscription on the 31st stays on the month's last day; "every two weeks" is recognised.
  - A short line says it: an overview, not financial advice.
- **Mochi Memory: the password filter is gentler.** It hides only the part that looks like a password and keeps the rest of the line. File paths and links stay. It also catches typical phrasings such as "Passwort für Netflix: …".
- **Mochi Memory moves completely.** "Connect to Obsidian" or a new folder takes every note and folder along. Nothing in the target is written over. Renaming a note when only upper and lower case change works now.
- **A numbered message no longer blocks the chat.** A list like "1. … 2. …" you wrote is no longer taken for a question.
- **Honest store pages.** Each app's privacy label says where your data is stored and who gets any of it: your Claude or ChatGPT plan, your bank, employers you apply to.
  - **Shopping:** Mochi is told never to buy; you buy at the merchant yourself. A price shows the day Mochi saw it.
  - **Website Studio:** the store says what the skill does, without promises about awards.
- **iPhone app: said plainly.** The Mac now says the iPhone app is not in the App Store yet, is built with Xcode for now and reaches your Mac only in the same Wi-Fi. On the go, use Telegram.
- **Help and tour fixed.** They name only the skill that exists, and say that helpers have nothing to set up.
- **Clearer macOS questions.** The permission texts say what the microphone, speech recognition and your folders are used for, desk taps included. The app is listed under Productivity.
- **Licenses.** Sparkle's license now comes with the app.
- **First setup.**
  - **Codex without Homebrew or Node.js:** "Install" now downloads OpenAI's own Codex release, checks its checksum and puts it into the app's folder. A Codex from the ChatGPT app is used as it is.
  - **"Let's go" waits** until Claude Code or Codex is installed and signed in, and says in one line what is missing. "Set up later" stays possible and says that Mochi cannot work until then.
  - **Which plan you need:** Claude Pro, Max or Ultra, or ChatGPT Plus or Pro (a Team, Enterprise or Business seat works too), with links for anyone who has none yet.
  - **The Dock is yours:** setup no longer changes and restarts the Dock on its own. A box "Keep Mochi Squad in the Dock" (off by default) appears only when the app is in the Applications folder.
- **Mac conventions:** ⌘, opens the settings. When dictation lacks the microphone or speech recognition, a button opens the right page of System Settings.
- **VoiceOver:** every switch and icon button now has a name.
- **Results reach you while the app is closed.** When a routine or watcher has something to say and Mochi Squad is not open, it starts in the background without taking the screen and tells you on the Mac and on your phone. Nothing older is dropped anymore; results that waited carry their time, and several come as one message. At night they wait until 7 in the morning.
- **Calm about failures.** A routine that fails tells you once, with what to do, then stays quiet while the same problem lasts. It reminds you at most once a day and says "Works again" when it does.
- **Watchers really report once.** The same situation is not reported again; a watcher speaks up only when something changes.
- **Folder triggers see subfolders** and tell you once when macOS keeps a folder such as Downloads closed, with how to allow it.
- **Running tasks shows running routines,** each with a Stop button.
- **Desk taps:** they continue by themselves once AirPods or headphones are no longer the microphone. Starting a routine by a tap says so at once, and a paused routine stays paused. "Show my screen" asks for the screen recording permission instead of sending only the wallpaper.
- **One Mochi, one set of words.** The app says "Mochi" everywhere, no longer "coordinator", and uses one word for each thing (Mochi Store, skills, whiteboard, archive). The squad chat with @names appears only once you have permanent agents. Many small typos and unclear error texts are fixed.
- **Summaries no longer look like your message.** When Mochi sums up a long chat or goes on with another plan, a short line says so in your language.
- **Fewer dead ends.** At the limit of open chats, Mochi closes the longest idle one by itself. Errors show inline with a plain sentence and details on request. Damaged settings are kept as a copy and read as far as possible, and you are told once.
- **Apps can be removed.** An app's store page has "Remove app": its routines and skill go, your data stays unless you choose to delete it (it goes to the Bin). App skills update themselves with new versions unless you changed them.
- **Connecting your bank, step by step,** in plain words with a copy button, and importing a statement as the simpler alternative.
- **Store listings are pinned:** a skill from the internet is shown as checked only when it matches the one the app ships with, and a learned skill is never changed without your click.
- **Mochi Memory:** the page no longer reads every note every two seconds. A version is kept whenever you and an agent take turns, even within a minute. New memories in English get English folder names; existing folders stay. Pages on the whiteboard open links only when you click them.
- **iPhone:** if Mochi may not use the local network, the app says so and opens the right setting instead of asking for a new code. Questions from Mochi can also arrive as a visible notification. The scanner helps when the camera is denied and works sideways, dictation stops cleanly on a call, and the widget no longer shows wrong states in the demo or right after pairing.
- **The app closes again after a background check.** When Mochi Squad was closed and opens by itself in the background to tell you a routine result, it closes again on its own afterwards. Results from the night reach you at 7 in the morning, even if the app is closed.
- **Messages from your phone in Mochi's chat.** What you write Mochi from Telegram, WhatsApp or the iPhone app, and Mochi's answers, now also appear in Mochi's chat on your Mac, with a small sign showing where they came from and where the answer went.
- **Codex installs more safely.** Without Homebrew, Codex now installs with npm when Node.js is there, and otherwise downloads straight from OpenAI. Mochi Squad checks that the download is signed by OpenAI before it first starts, and you can then start it in the Terminal by typing codex.

## 0.6.0

- **New app: Shopping.** Tell Mochi what you need. It asks at most two questions, compares price comparison sites and the merchants themselves, and checks the real final price with shipping on the merchant's own page. You get three options, the best first, with delivery date and one sentence why.
  - **Coupons, honestly:** Mochi tries the codes it finds where it can, and you see which ones really worked.
  - **Watchlist:** every product with its price history, the lowest price and how it moved since you added it.
  - **Price alerts:** set a target price or ask to hear when something is back in stock. Mochi checks every few hours, on the merchant's page, and speaks up only when it matters.
  - **No affiliate links, and you buy yourself.** Mochi earns nothing on what you buy and is told never to buy; you buy at the merchant yourself.
- **New app: Finance.** Income, spending and subscriptions at a glance. Connect your bank read only (Revolut and most European banks, through Enable Banking with your own free key) or import a statement as CSV. Drop invoices and receipts onto the page: Mochi reads who, when and how much, files them and spots subscriptions with their cancellation deadlines. Ask in the chat what you spent on what.

## 0.5.1

- **Desk taps.** The desk beside your MacBook becomes four buttons. Under Settings › Desk taps, Mochi learns your desk with ten taps on each spot; then a tap talks to Mochi, shows Mochi your screen, opens the whiteboard, or starts a routine, an app, a website or a shortcut. It listens through the built-in microphone, on the Mac only, and pauses while you dictate. Tap detection comes from Holo (MIT).
- **Job applications: replies the moment they arrive.** Set up instant replies with a Gmail app password, and Mochi keeps a read-only connection to your inbox: every reply, receipt and bounce is matched to its application within seconds, with a notification on your Mac and no model run. Without it, Mochi looks every 30 minutes.
- **Job applications: a simpler sending plan.** "At most a day" is gone; the plan shows how many applications a day follow from how often and when.
- **iPhone:** at the largest text sizes the chat is readable for VoiceOver again.

## 0.5.0

- **Mochi Store, new.** Apps for your Mochi: each one gives Mochi a page of its own in the window. One click on Get, and the app sits in your sidebar. Every app is published by Mochi Squad; what an app stores stays on your Mac, and its store page says what it sends where.
- **First app: Job applications.** Every application in one place: company, job posting, contact, channel, the CV that went out and every reply, with date and time.
  - **Overview:** sent this week, reply rate, talks, what needs a follow-up, the weekly rhythm and the latest replies.
  - **Pipeline and list:** drag an application from sent to talking to offer; a click shows links, facts and the timeline.
  - **Sending plan:** how often, from when to when, on which days and how many a day. Nothing is sent before you switch it on. You can also just tell Mochi.
  - **Replies from your mailbox:** every hour from 7 to 22 Mochi looks for replies, receipts and bounces in your connected mailbox and adds them. Nothing is answered or deleted.
  - **Import:** brings in the spreadsheet you kept so far, without doubles, and keeps following one another agent keeps.
- **Your sidebar, your apps.** Right-click an app to take it out of the sidebar; All apps brings it back.
- **New app icon:** the Mochi, close up.
- **Chat reads like a document.** Calmer type, links and file paths you can click, small buttons beside pictures and files, and a much longer history, also on the phone.
- **Skills** stay in the skill library; the store shows apps only.

## 0.4.1

- **Website Studio, new.** The skill now builds websites in clear steps: facts and copy, then two or three directions, each with a lead figure in 3D and a short scene. You choose; only then is the page built, the scene first. At the end Mochi compares the site with well-made reference sites and judges it honestly. A handbook of colour, type, space, motion and 3D, and analyses of about 40 award sites, come with the skill.
- **Website preview.** Mochi and its helpers see a website they build the way you would: screenshots at phone, tablet and desktop width, frames of a slow scroll and a check report. You can open the address in your browser.
- **For now one skill in the marketplace:** the Website Studio. More follow once they reach its level.

## 0.4.0

- **One Mochi.** You talk to one assistant about everything. It does small things itself and starts helpers for the bigger ones, with the model that fits. You are told the result; you never have to pick an agent.
- **One chat.** The chat list is gone. The bar on the left is all the navigation there is. Helpers, earlier chats and your folders are under Tools ▸ Helpers and chats.
- **Skills instead of squads.** The marketplace now teaches your Mochi a skill with one click: no folder to choose, no agents to set up. Mochi then tells you what it can do and asks what it needs.
- **Getting to know you.** After the tour, Mochi asks what you work on, looks around with your OK, and keeps what you confirmed in Mochi Memory.
- **Helpers in view.** While helpers work, each shows as a line under the chat. Their reports are folded lines you can open.
- **Fewer questions.** Helpers have the rights of your Mochi. If your Mochi has full access, its helpers do not ask either. A question from a helper appears in Mochi's chat.
- **A chat that never fills up.** Your Mochi's chat sums itself up when it gets long.
- **Fixed:** on a Mac where Claude Code had never run, the first chat could wait for ever on Claude Code's colour question.
- **Your agents stay.** Agents you set up before are still there as permanent helpers.

## 0.3.4

- **Checked again.** An independent review found more problems in this version. They are fixed.
  - **Memory:** your typing never overwrites a change from Obsidian or an agent. A conflict is kept as its own note.
  - **Memory:** opening a note never changes it. Moving or renaming keeps links and earlier versions.
  - **Memory:** new notes are checked for passwords too. A protected folder can't become the memory folder.
  - **Memory:** the net and the search stay fast with thousands of notes, and the net works with the keyboard and VoiceOver.
  - **Whiteboard:** ⌘Z takes back only your own step and keeps what the agent drew.
  - **Show me:** a picture with a password field or a private window is left out. The trial run really asks before every step.
  - **Show me:** a later answer never replaces a learned skill. "Go on" after a pause keeps listening.
  - **Easier to read:** blue buttons and badges have stronger contrast. The tour first closes open pages.
- **Pages in one look.** Settings, memory, marketplace and running tasks now look the same.
  - Each one is a calm page of its own, not a pop-up.
  - The Mochi in the left bar always takes you back to your chats.
  - Settings are sorted like on the Mac: General, Plans & programs, Phone & messengers, This Mac, Data.
- **Documentation in the app.** The help menu opens a page that explains every part of Mochi Squad.
  - Each word has its own short page: what it is, how it works, what is good to know.
  - Topics on the left, an overview with cards, and a search.
- **A library for every agent.** Each agent shows every file it made.
  - You find it next to "Activity".
  - A click opens the file.
- **Memory as a vault, like Obsidian.** Your memory is now its own page with notes in folders.
  - Notes link to each other with [[links]]. A click on a link opens the note.
  - Type "[[" and Mochi suggests notes.
  - Rename a note, and every link to it changes too.
  - The **net** shows every note as a dot and every link as a line.
  - "Today" opens today's note. ⌘O finds any note fast.
  - Agents read and write the notes themselves and keep them tidy.
  - Every note keeps its older versions. Lines that look like a password are removed.
- **Show me once.** Do a task once while your Mochi watches. Then it can do it alone.
  - Press "Show me" in an agent's chat and do the task as always.
  - Press Done when you are finished. You see every picture before anything is sent.
  - Password fields and password apps are never recorded.
  - The agent keeps the task as a skill. You can change every step.
  - After a good trial, you can make it a routine.
- **Checked from top to bottom.** An independent review found 93 problems before release, and all are fixed.
  - **Whiteboard:** no card gets lost when you and the agent draw at the same time. A broken board is never overwritten.
  - **iPhone:** photos and files waiting to be sent survive a restart. Pairing is safer.
  - **Messengers:** files always go to the right squad. WhatsApp asks one question at a time.
  - **Mac:** previews, dictation and the squad chat are more reliable.

- **Whiteboard mode, like Miro.** A board opens beside the chat, and the agent draws along while you talk. The display button at the top right of every chat (or "let's do whiteboard mode", "make me a whiteboard about …") opens a board beside the chat, half and half, with a border to drag; the chat list folds away and the coordinator slides into the left rail. While you talk, the agent draws along live and picks what fits: a mind map, rings around a centre, a flow with decisions, numbered steps, columns, a dashboard with figures and charts (bar, line, area, pie), with boxes, sticky notes, circles, labels, labelled connections and groups. New cards glide in. Drag cards, double-click to edit, double-click empty space for your own note, drag the dot on a card's edge to connect, ⌫ to delete, switch the arrangement, zoom with two fingers and save the board as a picture. Each board is a file in the squad's folder under "Whiteboards".
- **Conversation mode.** With the whiteboard open, you can just talk. Press the microphone once. After each pause, your sentence goes to the agent by itself. The microphone stays on.
- **Updates in one click.** When a new version is out, a round button with a "1" appears above the plan gauge. A click says "A new update is here" with what is new, and "Yes" downloads, installs and restarts the app. It looks at launch and then hourly; the signature check stays.
- **Many more Mochis.** Over 649,000 ways to make your Mochi. There are new shapes, hats, eyes, extras and nine new colours. A small studio shows each choice on your Mochi right away.
- **A calmer start.** The coordinator's chat begins with your Mochi and one sentence instead of six suggestion tiles.
- **One button for "under the hood".** An agent's computer, routines and load now open with the chip button at the top right.

- **The coordinator suggests changes.** Ask it to change a setting, or it suggests one when it would help: a card shows what changes (before → after) with Apply and No, also on the phone. Possible: app language, dictation, keeping the Mac awake, plan fallback, and an agent's provider, model, reasoning depth, rights (not full access), job, tasks and character.
- **Agents know Mochi Squad.** Every agent can read a guide to the app and explains where a setting is, how something works and what to try when something does not work; the coordinator opens the right place for you while it explains. Agents still do not click inside Mochi Squad itself, so none can answer its own approvals.
- **Logos for everything.** Skills and services whose logo is not built in get it from Simple Icons in the background (CC0 only).
- **Your Mac works while you are away.** Write, talk or send photos from the iPhone app, Telegram or WhatsApp. Voice messages from Telegram and WhatsApp are transcribed on your Mac; photos and files land in the squad. The iPhone shows where a task stands (sent, arrived, working, needs you) and has six start ideas; a file an answer names comes to the phone with "Get it" (open, share), on Telegram with a button, on WhatsApp with "file". Everyday approvals reach Telegram (buttons) and WhatsApp ("1"/"2") too. Agents that operate the screen leave a screenshot as proof.
- **Watchers.** Ask your coordinator to keep an eye on something; it proposes a watcher in one sentence with Start and No (in the app, on the phone, on Telegram). It checks at its interval (from 15 minutes), reports only when it happens, rests six hours after a report and stays quiet at night, without using your plan then. Tools › Watchers lists them with their last check and what they saw, to pause or remove; a hint says when one checks often.
- **Photos and scans from the iPhone.** The "+" in the chat takes a photo, picks pictures, scans a document into a PDF or picks a file (up to six, 25 MB each); the camera is asked for only when you choose it. Answers on the iPhone stand without a bubble, like on the Mac.
- **Plainer agent settings.** The provider reads "Claude" or "ChatGPT", and the rights "Look only", "Work in its folder" (recommended) and "Full access", each with one sentence on what it means.
- **Whiteboard.** When an agent makes a page, a document, a picture or a table, it opens beside the chat, like in Claude: web pages in a locked-down view (nothing from the internet until you allow it, links open in your browser), Markdown as a formatted document, code as text, everything else through Quick Look. It reloads when the agent changes the file. Drag the border to share the room; the chat list folds into small Mochis meanwhile. Every file preview has "Open on the whiteboard".
- **Answers without bubbles.** Agents' answers stand on the background like a page; your own messages keep their bubble. Scroll bars are thin and appear only while scrolling.
- **Documents in Mochi Memory.** Drop PDFs, Word files, RTF, ODT, text, Markdown or CSV into Mochi Memory (or choose them), for you or for a squad. The app keeps their text as notes under "Unterlagen", which Obsidian shows too, and every agent gets it from its next start, long documents shortened and lines that look like secrets left out. Agents still cannot open the memory folder themselves. Documents move along when the memory folder moves. The memory window explains itself in three numbered steps, and its bottom line sorts the folder, the Obsidian switch (now "Let agents read your other Obsidian notes", with what it means) and the rule on secrets into lines of their own. Help in the left bar has a speech bubble instead of a bare question mark.
- **Web search without asking.** In a chat, agents search the web without a question each time (Claude Code and Codex). Opening a page still asks, and routines stay offline unless you switch the web on for them.
- **Easier for newcomers.** A missing Claude Code or Codex installs with one click (the official installer, visible in a small window, no admin password), and sign-in follows right away. Signing in shows only "Sign in in your browser" with a waiting line, "Open the browser again" and a field for a code; the program's own output is one click away, and the window closes by itself. The left bar shows six buttons instead of eleven: connected services, skills and Mochi Memory sit under "Tools", what's new, the tour, ideas and bug reports under "Help", where "Words in brief" explains squad, coordinator, approval and the rest in one sentence each; the tour has eight steps instead of eleven. Everyday approvals (reading, a script in the protected work area, a look on the web) ask in one quiet line with "Allow" and "No"; deleting, admin rights and changes outside the squad keep the full card. "Edit in the folder" is marked as recommended.
- **Marketplace.** A page of its own in the left bar. Ready-made squads, checked by the Mochi Squad team, are coming soon; until then the page says so and offers to create an agent.
- **Soft animations.** New messages spring in, approval cards rise in, typing dots hop, the send button pops when there is something to send, highlights fade, setup steps glide. "Reduce motion" keeps everything still.
- **Agents pause later.** Agents relaying to each other pause after 40 relays counted since your last message (before: 24 per half hour), say why, and go on with one click.
- **Files right in the chat.** When an agent names a file in its answer, the chat shows it under the message: images as thumbnails that open large, videos (9:16 reels upright, not full width) with play/pause, scrubbing and full screen, audio with a compact player, the first page of a PDF, the first rows of a CSV, TSV or Excel table, and the first lines of text and code. Every file has "Quick Look" (also the space bar), "Show in Finder" and, for ordinary documents and media, "Open with default app". Only files that exist are shown, and only from the squad folder or the agent's session folder (also when the squad lies on an external drive); nothing from other squads, Mochi Memory, your Obsidian vault or protected folders such as .ssh, .claude, .codex or your keychains. Before every action the app checks that the file is still the one shown; a renamed or replaced file is looked up again. Large pictures, files on network drives and cloud files that are not downloaded get their preview only on request. Apps, scripts, web pages and links are never opened with a click. Agents are told that naming a path is enough.
- **Sturdier table previews.** A damaged Excel file no longer stops the app, and CSV files with a comma inside a quoted column title or with old Mac line ends show the right columns.
- **Messages you send are safer.** Switching chats can no longer bring the previous chat's text back into the one on screen. A message that waits for a free input goes only into the session it was typed for; if the agent has since been restarted or switched plan or squad, it is marked "not delivered" with "Send again" instead of reaching someone else. "Delivered" now appears only after the message was really submitted, "Handing over …" before that. Waiting messages survive quitting the app, a message whose session ended unconfirmed keeps its text, two equal messages need two confirmations, and "Send again" keeps the message (and puts it back into the input) if the new start fails. A message the program only queued says "Queued at" instead of "Read at". What you typed but did not send, and attached files, stay when you open another chat.
- **Program updates only for standard installs.** Mochi Squad now finds Claude Code and Codex in their installers' own places before the PATH, and a Claude Code that is no standard installation (a company wrapper, say) is shown as an update to do by hand instead of being run as an updater.
- **Faster chat.** An agent's answer shows about 20 ms after it is written instead of about 170 ms: the history helper now stays running instead of starting Python for every read. A long chat is prepared about four times faster and off the main thread, and drawing it takes a fraction of the time and memory.
- **Steadier history.** A history file replaced by one of the same size is read again, "Load earlier messages" is not lost while a read runs, a chat open for days keeps only its recent part in memory, unusual or very long lines no longer stop a chat from loading, and steps of long squad rounds stay out of the personal chat. The computer panel shows no helper rounds and hides command arguments that look like secrets. "Copy message" and "Forward to" take the whole answer, not one paragraph.
- **Safer move to Applications.** The dialog names the exact target. Only an older Mochi Squad signed by the same developer is replaced; a different app or folder with the same name and a newer Mochi Squad are left alone, with a clear message. The copy keeps macOS's download mark unless its signature checks out, and only a real disk image is ejected afterwards, never another drive.
- **More reliable program updates.** The update card shows which program it updates and updates exactly that one. "Updated" appears only when the program really reports a newer version; if the updater installed nothing newer, or the new version is still too old for the model, the card says so and offers "Check again" and another model. A version number in an error message is no longer taken for the installed version, and an answer that merely quotes such an error no longer brings up the card.
- **First setup.** Switching the language in the first window no longer closes it. If the suggested squad folder cannot be created (a file of that name is in the way, say), setup says so and leads back to the folder. The first coordinator runs with the program you are signed in to, and setup says which one. The tour calls your coordinator by the name you gave it.
- **Dictation stays on your Mac.** Dictation no longer falls back to Apple's servers on its own, on any macOS version. A new switch in Settings, off by default, allows them where the Mac cannot recognise a language itself; otherwise dictation tells you why it cannot start. Speech recognition and the microphone are asked for one after the other, and a missing permission is named. The microphone also goes off when the recogniser ends on its own.
- **Safe links.** Links in messages open only for web and mail addresses.
- **Accurate notes on iCloud.** README and SECURITY say that the iPhone connection through iCloud needs a Mac app signed with the iCloud entitlement; the downloads up to 0.3.2 and copies built from source work in the same network only.
- **Chat menu and routines.** "Forward to" appears from the first launch on. A forwarded message or a task saved as a routine that is too long says how much was left out instead of cutting it silently. A squad-chat task for several agents or a group says who the routine is for. "Save as routine" opens one form, not two on wide windows. The routine examples come as tasks to edit and say what they need (web access, a folder, the right to change it), and the keyword help names the iPhone app too.
- **Clearer and calmer.** Long names of connected services show in two lines with the whole name on hover. Long work steps show more of their text, the step count no longer gets cut, and "Reduce motion" also calms the step list. The computer panel shows the real folder path and a short line in your language instead of the internal greeting task, which the chat list no longer shows either. Your own messages have a slightly darker blue for better contrast, Memory's explanation is no longer cut off, and large Markdown tables show a bounded part.
- **Private files.** App data, routine and pulse logs are readable by you only, also files an older version created with wider rights; routine logs keep at most 20,000 characters per run.
- **Plainer words.** "Running tasks" instead of "Processes", "Connected services" instead of "Connectors", "Restart agent", "Program output" instead of "Console", "Chat load" with "Room for this chat" instead of "Context" and "Context window", and "protected work area" instead of "sandbox".
- **Tables in answers.** Markdown tables appear as real tables and scroll sideways when they are wide.
- **iPhone.** An answer that shows files says "File on the Mac: reel.mp4" on the phone; the files themselves stay on the Mac for now.
- **iPhone link, sturdier.** What goes to the phone is bound to the squad and the pairing it was made for: switching squads or pairing another phone while the Mac prepares a history no longer sends it there. Routines started or saved from the phone run once, also when iCloud brings the request twice or the Mac restarts, and a routine keyword whose start cannot be noted does not run. A message leaves iCloud only once the receiving app has saved it. The Mac's chat no longer lets one history line confirm two equal messages over two looks, keeps two different messages of the same second that start alike, and "Load earlier messages" no longer shrinks a long-open chat.

## 0.3.2

- **Out-of-date Claude Code or Codex.** If a program is too old for an agent's model, the chat no longer shows the raw API error but a card that says so in plain words ("Claude Code is out of date (2.1.131). This model needs at least 2.1.280.") with "Update now". The update runs only after your click, as you, without admin rights, with the program's own updater (`claude update`; for Codex brew or npm, or the ChatGPT app it came with), and the agent's session then starts again by itself. If the update does not work, you can choose another model the installed version can run, or copy the official install command. Settings and the first setup show the installed versions and offer the same update before the first agent starts.
- **Move to the Applications folder.** Started from the disk image, from Downloads or from a place macOS moved it to, Mochi Squad offers once to move itself into the Applications folder (or into Applications in your home folder when that needs no admin rights), so that updates work. An older copy goes to the Trash, the disk image is ejected, and your data stays where it is.

## 0.3.1

- **You see what your agents do.** A message you send appears at once, with "Waiting until … is free" and then "Delivered"; if it cannot be delivered, "Send again" is right there. While an agent works, its steps show live in plain words ("reads …", "searches the web for …"), and each answer keeps a short "N steps" summary.
- **Agents report back.** On a new task an agent first confirms in one sentence what it will do and gives short updates on longer work. Quiet routines stay quiet.
- **Much faster chat.** The app reacts to new answers within a fraction of a second instead of checking every two seconds.
- **Better dictation.** On macOS 26 and newer the app uses Apple's newer speech recognition, knows the names of your agents and squads, and has its own dictation language. Words no longer appear twice.
- **Calmer start.** The panel on the right starts closed. The console is no longer in the chat; you find it under View › Show console, and a sign-in opens in its own window when needed.

## 0.3.0

- Includes everything listed under 0.2.1, which never came as a download.
- **Mochi on your iPhone.** Pair with a QR code, talk to your coordinator, answer your agents' questions, save a task as a routine and see your squad in a widget and a Live Activity. Hold the microphone to talk like a voice message. The app is not in the App Store; you build it yourself with Xcode (see the README).
- **Groups and archive.** Right-click an agent to start a new chat, edit it, schedule it as a routine, put it in a group, pass its knowledge to a colleague, stop it or archive it. `@Facebook` in the squad chat reaches every member of the group "Facebook". Archived agents and their routines rest until you bring them back from the archive symbol at the top of the list.
- **Mochi Memory in Obsidian.** "Connect to Obsidian" finds your vault and moves the memory into a folder "Mochi Memory" there. A switch, off until you turn it on, lets restricted agents read your other notes in that vault, read only.
- **Go on when a plan is used up.** An agent whose plan reaches its limit can continue with another plan of yours and comes back once its own plan starts over. The plan that takes over gets the latest chat word for word (at most about 60,000 characters). In Settings you choose: ask each time, switch on its own, or wait. It switches on its own only within the same program and only when the usage numbers confirm the limit; a switch to the other program, and so to another company, is always asked first. Routines stay on the agent's own plan.
- **Several Claude plans.** Add further Claude plans like ChatGPT plans and choose one per agent; the usage gauge shows each plan.
- **Full access without questions.** For agents with full access the app answers the start-up and permission questions, in Claude Code and Codex alike; real choices still reach you. The agent is told to ask you before anything that costs money; that is an instruction to the model, not a lock. The coordinator can request full access for a new agent, and you confirm with one click.
- **More reliable.** The Mac confirms an iPhone message only once it is saved and does not hand it to a program a second time by itself, also after a restart; "Not passed on" lets you send it again. A plan switch needs the usage numbers, not just a line on the screen. Many smaller fixes for routines, plan switching, pairing and deleting.
- **Questions in plain words.** When an agent's program asks something (trust this folder, full access, a command), you read it in simple words with clear buttons, on the Mac and on the iPhone.
- **Mochi looks after your squads.** If you switch it on in Settings, Mochi notices a failed routine, a stuck agent or a waiting question and suggests what to do; nothing happens until you say yes.
- **Agents from the chat.** Ask your coordinator for a new agent with a name, role and model; it creates it, and the newcomer introduces itself in the squad chat.
- **Squads.** A team of agents with its folder is now called a squad, and the team chat the squad chat.
- **Your language.** Until you pick one, the app follows your Mac: German for any German, English for everything else.
- **Wake for routines.** If you like, the Mac wakes a minute before a routine.
- **ChatGPT models right after sign-in.** A freshly signed-in Codex offers its models at once.
- **New icon.** The coordinator Mochi on navy, for Mac and iPhone.
- Mochi no longer reads answers aloud; dictation stays.

## 0.2.1

- **Tidy up long chats.** “Summarise and start fresh” in the context tab writes a short summary and continues in a fresh chat; suggested once the context fills up.
- **Start routines from your phone or a link.** Send a keyword such as #report on Telegram or WhatsApp, or open a routine's start link from Shortcuts, Raycast or a script; text you add goes along as the task.
- **Clear words on subscriptions.** The README explains what Anthropic and OpenAI say about using your own plan with Mochi Squad.
- **Mochi Memory.** Your agents remember lasting facts about you and your projects and know them from their next start. Plain notes you can correct in the app or open in Obsidian.
- **Plan usage at a glance.** A gauge in the left bar shows how much of your Claude and ChatGPT plans is used; at 80 % and 95 % you get a warning, also on your phone.
- **Routines that only speak up when it matters.** Run every few hours or when a folder changes, report as a notification and on Telegram or WhatsApp, and stay silent when nothing is new.
- **The Mac stays awake** while agents work; a setting keeps it awake all the time for a Mac that runs your squad.
- **Context and Mac at a glance.** A ring chart shows what fills an agent's context; the computer tab shows processor, memory and temperature live.
- **Skills link themselves.** Every skill you have in Claude Code or Codex is there from the first launch and stays current; a new or changed skill shows up on its own.
- **Skills window, tidied.** Search, filter by where a skill comes from, one line per skill, and a menu to show it in Finder or leave it out.
- **Exact models.** Claude agents can use Fable 5.2, Opus 5.5, Sonnet 5.5 or Haiku 5.5; Codex models show their real names.
- **Long dictation.** Talking for a long time no longer loses the first sentences.
- **Cleaner chat list.** Times no longer wrap, and a job that repeats the name is left out.

## 0.2.0

- **Download and go.** Mochi Squad comes as a signed disk image for Apple silicon and Intel Macs; drag it to Applications and open it.
- **Updates built in.** The app looks for new versions once a day and installs them after asking; "Check for Updates…" is in the app menu.
- **Setup without Terminal.** If Apple's command line tools are missing, one click installs them and setup continues by itself.
- **English first.** English is now the main language; German can be chosen during setup and in Settings.
- **Agents speak your language.** They answer in the language you write to them, whatever the interface is set to.
- **Telegram.** Talk to your coordinator from your phone through your own bot.
- **WhatsApp.** Talk to your coordinator through the "Message yourself" chat (unofficial link, see the note in setup).
- **New icon bar.** New agent, processes, connectors, what's new, feedback and settings sit in one bar on the left.
- **Chats read better.** Lists with clean indentation, highlighted file names, shorter lines.
- **Skills.** Teach your agents how you want things done: add skills already on your Mac with one click or drop in a folder or .zip. They work for Claude and Codex agents.
- **The whole computer.** With "Operate computer", Claude agents now take over the screen in any app, not only Chrome; one-time notices of the client no longer leave a session waiting.
- **Coordinator with Codex.** The coordinator can run with Codex too, so one subscription is enough.
- **Routines you can rely on.** Schedule problems are shown, a routine never runs twice at once, and Codex runs appear in the agent's chat.
- **Fixes from an independent review.** Many corrections to rights, data safety and reliability (see SECURITY.md).

## 0.1.0

- Guided creation of agents: name, job, task, behaviour, provider and model, access
- Own Mochi characters with ears, hats, eyes and extras
- Three access levels per agent: read only, edit in project, full access
- Operate the computer: Codex controls apps and the browser, Claude the Chrome browser
- Several ChatGPT plans, selectable per agent
- Attach images and files, with a preview in the chat
- Dictate messages, with a level display
- Squad chat (then team chat): without a mention the coordinator answers, @all addresses everyone
- Change model and access right in the info column, restart the session with one click
- When closing, agents can keep running in the background
- Routines with test run and run log
