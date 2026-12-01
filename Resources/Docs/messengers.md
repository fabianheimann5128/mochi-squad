---
title: Telegram and WhatsApp
summary: Write to your coordinator from your phone. It knows what every agent is doing, hands out work and answers in the messenger.
app: 0.3.2
---

## How it works

Both are set up in [Settings](settings.md) under **Phone & messengers**, next to the [iPhone app](iphone-app.md). A messenger connects your phone with the squad chat of one squad. You talk to the coordinator only; it reaches the other agents for you.

- Only the coordinator's answers and the app's notices go back to your phone. Other agents' lines stay in the app.
- Answers follow you for 30 minutes after your last message from the phone.
- Routine results, plan warnings and [keyword starts](routines.md#keyword) also reach your phone.
- With more than one squad, choose which one under **Squad chat of**.
- Besides text, you can send voice messages, photos and files. See [Voice messages, photos and files](#voice-photos-files).

Both need Mochi Squad open on your Mac, and the Mac awake.

## Voice messages, photos and files {#voice-photos-files}

- **Voice messages** are turned into text on your Mac and go to the coordinator like a written message.
- **Photos and files** you send are copied into the squad's attachments, where its agents can read them. Telegram takes files up to 20 MB, WhatsApp up to 25 MB.
- **Files from an answer:** when the coordinator's answer names files from the squad's folder, Telegram offers them as buttons (*Want the file on your phone?*); on WhatsApp you reply *file* to get them. An offer counts once and for at most 12 hours, and only for the file as it was when offered.

## Questions on the phone {#questions}

Everyday questions of your agents, those with a clear *allow* and *no*, also reach the messenger you wrote from in the last 30 minutes: on Telegram with **Allow** and **No** buttons, on WhatsApp as a message you answer with *1* (allow) or *2* (no). WhatsApp asks one question at a time; the next follows once it is answered. Your answer counts only if the question is still the same.

## Telegram

Telegram uses a bot you create yourself. This is Telegram's official bot interface.

1. In Settings, click **Set up** next to Telegram.
2. Click **Open BotFather** and send `/newbot` there. Pick any name for your bot.
3. BotFather answers with a token. Paste it into **Bot token**; the whole reply works too. Click **Connect**.
4. Scan the code with your phone, or open the link on this Mac. The link is valid for 15 minutes.
5. Press **Start** in the chat with your bot.
6. The window shows your account. Click **Yes, link it**.

From now on only this account can write to your squad. Messages from anyone else are ignored.

The token is kept in your Mac's keychain. Mochi Squad asks Telegram for new messages itself; there is no server and no public address.

To remove it: **Manage** › **Remove Telegram**. The token is deleted from the keychain. The bot itself stays at Telegram; you can delete it in BotFather.

## WhatsApp

WhatsApp links this Mac as a device of your own account, like WhatsApp Web, and uses only your *Message yourself* chat. All your other chats are neither read nor stored.

> [!WARNING]
> WhatsApp offers no official way to do this for private accounts. Mochi Squad connects through an unofficial library ([Baileys](https://github.com/WhiskeySockets/Baileys)). WhatsApp's terms do not allow that, and there is a small risk that WhatsApp blocks a number for it.

You need [Node.js](https://nodejs.org) 20 or newer.

1. In Settings, click **Set up** next to WhatsApp.
2. Click **Connect WhatsApp**. The first time, the library is downloaded once.
3. On your phone, open WhatsApp › **Settings** › **Linked devices** › **Link a device**.
4. Scan the code. It renews itself about every minute.
5. Open the *Message yourself* chat (your own number at the top of the chat list) and write there.

To remove it: **Manage** › **Unlink WhatsApp**. This Mac is removed from your linked devices and the stored session is deleted.

## Keep your phone locked

Whoever has your unlocked phone, or controls your Telegram or WhatsApp account, can give your coordinator tasks, with everything the coordinator is allowed to do. Keep that in mind when you choose its [access level](access-levels.md).

Problems connecting? See [Troubleshooting](troubleshooting.md#messengers).
