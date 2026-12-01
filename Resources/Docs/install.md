---
title: Download and install
summary: Get Mochi Squad onto your Mac. It takes a minute and needs no Terminal.
app: 0.3.2
---

## What you need

- A Mac with macOS 14 (Sonoma) or newer. Apple silicon and Intel both work.
- Claude Code with a Claude plan that includes it (Pro, Max, Ultra, or a Team or Enterprise seat), or Codex with a ChatGPT plan (Plus, Pro, Business, Enterprise or Edu; Free and Go with tight limits). One of the two is enough. Details in [What it costs](pricing.md#your-plan-what-you-may-already-pay).
- Apple's command line tools. If they are missing, the app installs them for you on first launch.
- Only for WhatsApp: [Node.js](https://nodejs.org) 20 or newer.

Mochi Squad itself is free. It uses no API keys.

## Install

1. [Download Mochi Squad](https://github.com/fabianheimann5128/mochi-squad/releases/latest/download/MochiSquad.dmg). Older versions are on the [releases page](https://github.com/fabianheimann5128/mochi-squad/releases).
2. Open the disk image.
3. Drag **Mochi Squad** to **Applications**.
4. Open Mochi Squad from your Applications folder.

## Move to Applications {#move-to-applications}

Updates replace the app where it is. On the disk image that is impossible, because a disk image is read only, and a copy in Downloads may be one macOS has moved to a hidden, read-only place on its first launch. So when you start Mochi Squad from the disk image, from Downloads or from such a place, it asks once: *Move Mochi Squad to the Applications folder?* *Then updates work automatically.*

- **Move** copies the app into the Applications folder, or into Applications in your home folder when the main one would need admin rights. An older copy there goes to the Trash. The app then opens again from its new place, and the disk image is ejected.
- **Not now** leaves everything as it is. The question does not come back for the same place; drag the app into Applications yourself whenever you like.

Your agents, chats and settings are not in the app itself, so they stay where they are ([Where your data is](data.md)). If the move does not work, the app says *Mochi Squad could not be moved* and asks you to drag it into the Applications folder in the Finder.

The disk image is signed with the maintainer's Developer ID and notarized by Apple, so macOS opens it without warnings about an unknown developer.

> [!NOTE]
> The download is version **0.3.2**, the version these docs describe. It is the Mac app only. The iPhone app is not in the App Store; you build it yourself with Xcode, see [iPhone app](iphone-app.md).

## Check the download

macOS checks the signature when you open the app. To check it yourself, run this in Terminal after copying the app to Applications:

```bash
spctl --assess --verbose "/Applications/Mochi Squad.app"
```

It should say *accepted* and *source=Notarized Developer ID*. The [releases page](https://github.com/fabianheimann5128/mochi-squad/releases) lists a SHA-256 checksum for every file, and the app is built from the public source code.

Next: [First launch](first-launch.md).

## Build it from source instead

If you prefer to build the app yourself, you need Apple's command line tools with Swift 6 or newer.

```bash
git clone https://github.com/fabianheimann5128/mochi-squad.git
cd mochi-squad
./setup.sh
```

The source code on `main` is version 0.3.2. `setup.sh` checks the requirements, builds the Mac app, puts it into `~/Applications/Mochi Squad.app` and opens it. The first build takes a few minutes. To update, quit the app, pull, and run `./setup.sh` again.

> [!NOTE]
> A copy you built yourself does not look for updates. Only the signed download does.

## Uninstall

Quit the app and move it to the Trash. To also remove its data, follow [Resetting](data.md#resetting).
