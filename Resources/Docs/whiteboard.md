---
title: Whiteboard
summary: A board beside the chat on which the agent draws along while you talk, a conversation mode that sends each spoken sentence by itself, and files an agent made shown next to the chat.
app: 0.3.2
---

The whiteboard sits beside the chat, half and half. It shows either a **board** on which the agent draws (whiteboard mode) or a **file** an agent made.

## Open whiteboard mode {#open-whiteboard-mode}

- Click the button with the little screen at the top right of a chat (**Whiteboard: the agent draws along while you talk**).
- Or ask for it in the chat, for example *let's do whiteboard mode*, *make me a whiteboard about …* or *open a whiteboard*. The board opens before the message goes out. A sentence that says no (*don't open a whiteboard*) opens nothing.

The board opens beside the chat and takes half of the window. Drag the border between them to share the room differently; the share is kept. The chat list folds away meanwhile, and your coordinator sits in the icon bar on the left, one click back to the chats. In a window too narrow for both side by side, the chat sits above the board.

The same button (or **×**, **Close the whiteboard**, in the board's header) closes it again.

While the board is open, every message you send tells the agent which board it is, so it draws along. You do not see that line in the chat.

## What the agent draws {#what-the-agent-draws}

An empty board says *Just talk, … draws along*. The agent picks the arrangement that fits what you say:

| Arrangement | What it is |
|---|---|
| **Mindmap** | A centre with branches; each first branch has a colour of its own. |
| **Rings** | Rings around a centre. |
| **Flow** | A flow with decisions. |
| **Steps** | Numbered steps one after the other. |
| **Columns** | Cards in columns. |
| **Dashboard** | Figures and charts. |
| **Free** | Cards where they were put. |

Cards can be a **Box**, a **Sticky note**, a **Circle**, a **Decision** or a **Label**, and also a big figure with its change or a chart (bar, line, area or pie). Cards can be connected, also with a label on the connection, and gathered in groups. New cards glide into place. While the agent changes the board, *… is drawing …* shows for a few seconds.

## Work on the board {#work-on-the-board}

- **New card:** double-click empty space for a sticky note of your own, or use **Add a sticky note** and **Add a box** in the toolbar.
- **Edit text:** double-click a card, or choose it and press <kbd>↩</kbd>.
- **Move:** drag a card. It snaps to the edges and middles of other cards, and a fine line shows the alignment.
- **Resize:** drag a card's corner.
- **Connect:** drag a dot on a card's edge onto another card. With the keyboard, <kbd>⇧</kbd> with an arrow key connects the chosen card to the next one.
- **Choose several:** <kbd>⇧</kbd>-click, or hold <kbd>⇧</kbd> and drag a frame on the empty board. <kbd>⌘A</kbd> chooses every card.
- **Delete:** <kbd>⌫</kbd>.
- **Colour, shape, copy, delete:** the small tools above the chosen cards, or right-click a card (**Edit text**, **Colour**, **Shape**, **Delete**). A card you placed by hand has **Let it be arranged again**.
- **Arrangement:** the arrangement menu in the toolbar switches to another one. Cards placed by hand join the new arrangement.

| Keys | What they do |
|---|---|
| <kbd>⌘Z</kbd> / <kbd>⇧⌘Z</kbd> | Take back your last step / bring it again. What the agent drew is not on this list. |
| <kbd>⌘D</kbd> | Duplicate the chosen cards. |
| <kbd>⌘C</kbd>, <kbd>⌘V</kbd> | Copy and paste cards. |
| Arrow keys | Choose the next card in that direction. |
| <kbd>esc</kbd> | Stop editing, or let go of the chosen cards. |

## Move around {#move-around}

Two fingers on the trackpad move the board; a pinch, or <kbd>⌘</kbd> with the scroll wheel, zooms around the pointer. The toolbar has **Zoom out**, **Zoom in** and **Show everything**. On a narrow board the rarer tools sit under **More**.

## Boards and files {#boards-and-files}

Each board is a file in the squad's folder, under `Whiteboards`, named after its title and the day (`….board.json`). The menu at the board's name in the header lists the squad's other boards, and has **New board** and **Delete this board …**. A deleted board goes to the Trash.

**Save as picture in the squad folder** saves the board as a PNG next to the board file.

- If you and the agent changed the same card at the same moment, yours is kept: *… changed the same card just now; your change was kept.*
- If your change could not be written, the board says **Not saved** with **Try again** and **Save a copy …**.
- A file that is not a readable board shows *This board cannot be opened*. Nothing in it is changed or written over.

## Conversation mode {#conversation-mode}

With a board open, you can just talk:

1. Press the microphone in the message field once. It says **Conversation: sends after each pause**.
2. Speak. When the words have stood still for about a second and a half and it is quiet, the sentence goes to the agent by itself.
3. The microphone stays on for the next sentence. Press it again to stop.

When the board closes, nothing more is sent by itself. Without a board open, the microphone dictates as usual: see [Dictation](dictation-and-attachments.md).

## Files on the whiteboard {#files-on-the-whiteboard}

When an agent names a file it has just made in its answer (a web page, a document, a picture, a table, a video), the file opens on the whiteboard beside the chat; not when the window is too narrow for both. Every file preview in the chat also has **Open on the whiteboard**.

- **Web pages** (and SVG) open in a locked-down view: they read only their own folder, and links that leave the page open in your browser. Content from the internet (fonts, images, scripts from other sites) is blocked until you click the network button in the header; another click blocks it again.
- **Markdown** shows as a formatted document.
- **Code and text** show as they are.
- **Everything else** (PDF, images, video, audio, Office and iWork documents, tables) shows through Quick Look.

The board reloads when the agent changes the file. The header has **Reload**, **Show in Finder**, for ordinary documents and media **Open with default app**, and **Close the whiteboard**.
