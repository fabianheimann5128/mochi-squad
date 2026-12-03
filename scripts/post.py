#!/usr/bin/python3
"""Agent post: messages between the agents of a project.

  post list                      shows the agents that can be reached
  post send <name> <message>     delivers the message; the answer arrives as a new message in the own chat
  post remember [--about-me] <fact>   saves a lasting fact in Mochi Memory (project note, or the note about the user)
  post preview <site folder>     the app serves the site on this Mac, takes screenshots at phone, tablet and desktop
                                 width plus motion sheets of a slow scroll, and checks it; the answer names the
                                 screenshots, the report and the address

Letters land as out-*.json in the session's outbox (MOCHI_OUTBOX). The app collects them and writes the receipt
next to them as out-*.result. The wording of receipts comes from the app, in the user's interface language.
"""
import json
import os
import sys
import time
import uuid
from pathlib import Path

MAX_TEXT = 12000
WAIT_SECONDS = 20
# Rendering three widths and scrolling through a long page takes longer than a message.
PREVIEW_WAIT_SECONDS = 240


def parse(args):
    """Letter from the arguments, or None for wrong usage. The German verbs of earlier versions still work."""
    if args in (["list"], ["liste"]):
        return {"to": "?", "text": ""}
    if len(args) >= 3 and args[0] in ("send", "sende") and " ".join(args[2:]).strip():
        return {"to": args[1], "text": " ".join(args[2:])}
    # Mochi Memory: the app writes the entry into the project's note, or with --about-me into the note about the user.
    if len(args) >= 2 and args[0] == "remember":
        about_me = args[1] == "--about-me"
        text = " ".join(args[2:] if about_me else args[1:]).strip()
        if text:
            return {"to": "@memory-me" if about_me else "@memory", "text": text}
    if len(args) == 2 and args[0] == "preview" and args[1].strip():
        return {"to": "@preview", "text": args[1].strip()}
    return None


def send(box, letter, wait=WAIT_SECONDS):
    name = "out-" + uuid.uuid4().hex
    draft = box / (name + ".tmp")
    draft.write_text(json.dumps(letter, ensure_ascii=False), encoding="utf-8")
    os.replace(draft, box / (name + ".json"))
    receipt = box / (name + ".result")
    deadline = time.monotonic() + wait
    while time.monotonic() < deadline:
        if receipt.is_file():
            answer = receipt.read_text(encoding="utf-8")
            receipt.unlink()
            return answer
        time.sleep(0.25)
    try:
        (box / (name + ".json")).unlink()
        return "Not delivered: Mochi Squad did not collect the message. Try again later."
    except FileNotFoundError:
        return "Mochi Squad collected the message but has not confirmed it yet. Do not send it twice; check the chat later."


def outbox():
    """This session's outbox. The app creates it; only this session's sandbox may write into it."""
    root = (Path.home() / "Library" / "Caches" / "dev.mochisquad.app" / "outbox").resolve()
    box = Path(os.environ.get("MOCHI_OUTBOX", "")).resolve()
    return box if box.parent == root and box.is_dir() else None


def main(argv):
    letter = parse(argv)
    if letter is None:
        raise SystemExit(__doc__)
    if len(letter["text"]) > MAX_TEXT:
        raise SystemExit("Not sent: the message is longer than 12,000 characters. Save the content as a file and send its path.")
    box = outbox()
    if box is None:
        raise SystemExit("Not sent: this session has no outbox.")
    print(send(box, letter, PREVIEW_WAIT_SECONDS if letter["to"] == "@preview" else WAIT_SECONDS))


if __name__ == "__main__":
    main(sys.argv[1:])
