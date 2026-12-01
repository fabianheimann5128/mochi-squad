---
title: iPhone app
summary: Write or talk to your coordinator from your iPhone, answer your agents' questions and see your squad at a glance. The app is not in the App Store; you build it yourself with Xcode.
app: 0.3.2
---

> [!NOTE]
> The iPhone app is **not in the App Store**. You build it yourself with Xcode from the folder `Mobile/` in the source code on `main`, and run it in the iOS Simulator or on your own iPhone. It pairs with the Mac app from the [download](install.md) or with one you built yourself.

## What it does

Pair the iPhone app with your Mac through a QR code. Then write or talk to your coordinator, answer your agents' questions, save a task as a routine, say yes to Mochi's [suggestions](coordinator.md#mochi-looks-after-your-squads) and see your squad in a widget and a Live Activity.

**Hold to talk** like a voice message: let go to send, slide left to cancel, slide up to keep talking hands-free. Dictation is recognised on the iPhone itself and knows the names of your squad's agents; its language follows your iPhone.

## Build it

You need a Mac with Xcode.

```bash
git clone https://github.com/fabianheimann5128/mochi-squad.git
cd mochi-squad
open Mobile/MochiPhone.xcodeproj
```

- **Simulator:** choose the scheme `MochiPhone` and an iPhone simulator, and run. No Apple team is needed.
- **Your own iPhone:** device builds are signed with your own Apple developer team. The team ID is personal and stays out of the repository: put it into `Mobile/Signing.local.xcconfig`, which git ignores, once per checkout:

  ```bash
  echo 'DEVELOPMENT_TEAM = <your team ID>' > Mobile/Signing.local.xcconfig
  ```

  Instead of the file you can also add `DEVELOPMENT_TEAM=<your team ID>` to an `xcodebuild` command line. Never commit your team ID.

A copy you build yourself does not update itself. For a newer version, pull and build again.

## Pair with your Mac

1. On the Mac, open [Settings](settings.md). Under **Phone & messengers**, click **Set up** next to **Mochi app for iPhone**, then **Show the code**.
2. On the iPhone, open the app, tap **Connect to Mac** and scan the code.

The code and the link both contain your pairing key. Keep them private. Settings then shows *connected with …*, with **Connect another iPhone** and **Remove**. Pairing with another Mac clears everything of the previous one on the phone.

## The connection

- **Same Wi-Fi.** A copy you build yourself has no iCloud connection, so the phone reaches the Mac only in the same local network. The Mac says *This build reaches the phone only in the same Wi-Fi.*
- **Encrypted.** Messages between phone and Mac are encrypted end to end, and no Mochi Squad server is involved.
- **Mac on.** Mochi Squad must be open on the Mac and the Mac awake. See [Keeping the Mac awake](keep-awake.md).

## Photos, scans and files {#photos-scans-files}

- **Send:** the **+** next to the message field offers **Take a photo**, **Choose photos**, **Scan a document** (made into a PDF; only where the iPhone can scan) and **Choose a file**. Up to six go with one message, each up to 25 MB. The camera is asked for only when you choose it.
- **Where a task stands:** under your message the phone shows *Sent*, *Arrived*, *Working* or *Needs you*.
- **Get files from an answer:** a file the answer names shows with **Get it**. Once it is on the phone, **Open** shows it and the share button passes it on.

## What the receipts mean {#receipts}

Under your messages the iPhone shows what really happened:

- **Delivered** means the Mac has saved the message on its disk. It confirms only after that and keeps the message until it is handled. Without that confirmation the phone sends the message again by itself for up to 30 minutes; after that it shows it as not delivered, and you can send it again.
- **Read** means the history of your coordinator's program holds exactly this message (for a keyword such as `#report`: the routine has started). Without that proof the message stays *Delivered*.
- **Not passed on · again** means the Mac has the message but could not hand it on, for example because no session took it, the routine did not start, or it was too old after a restart of the Mac. *Again* sends it as a new message. A message once handed to a program is never handed on a second time by itself, also not after a restart.

## Questions and tasks on the phone

- **The right squad.** After pairing, the phone sends nothing until it knows the Mac's squad. A message always goes to the squad it was written for; if that squad is no longer open on the Mac, the phone asks you to send it again or discard it.
- **Decide only on what you can read.** The phone offers "Allow" or "Do it" only when the whole question or task reached it. Long texts open with "Show all". Questions come in the phone's language.
- **Not on the lock screen.** A question about a folder shows the full path in the notification, and you decide it in the app. A question whose start is not visible on the Mac's screen is answered on the Mac only.
- **Plan switches** are asked on the Mac only. See [When a plan is used up](chatgpt-plans.md#go-on-when-a-plan-is-used-up).

Whoever has your unlocked phone can give your coordinator tasks, so choose its [access level](access-levels.md) with that in mind.
