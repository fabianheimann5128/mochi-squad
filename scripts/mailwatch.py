"""Watches an IMAP inbox and reports each new message as one JSON line, the moment it arrives (IMAP IDLE).

For the Mochi app "Job applications": replies to applications show up in seconds, without a model run.
The account and its app password come on the first line of stdin as JSON ({"host", "user", "password"}), never as
arguments or environment, so no other process can read them. Only headers and the first part of the text are read;
nothing is changed in the mailbox (the folder is opened read-only).

Output lines:
    {"ready": true}                      connected and listening
    {"mail": {...}}                      a new message: from, to, subject, date, id, text
    {"error": "..."}                     a problem; the app shows it and the helper tries again later
"""

import email
import email.header
import email.utils
import imaplib
import json
import socket
import ssl
import sys
import time

IDLE_SECONDS = 25 * 60  # servers drop IDLE after about 29 minutes
TEXT_LIMIT = 1500


def say(obj):
    sys.stdout.write(json.dumps(obj, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def decode(value):
    parts = []
    for text, charset in email.header.decode_header(value or ""):
        if isinstance(text, bytes):
            parts.append(text.decode(charset or "utf-8", errors="replace"))
        else:
            parts.append(text)
    return "".join(parts).strip()


def body_text(message):
    """The first plain-text part, short; for bounces the delivery report is text too."""
    for part in message.walk():
        if part.get_content_maintype() == "multipart":
            continue
        kind = part.get_content_type()
        if kind in ("text/plain", "message/delivery-status") or (kind == "text/html" and not part.get_filename()):
            payload = part.get_payload(decode=True) or b""
            text = payload.decode(part.get_content_charset() or "utf-8", errors="replace")
            if kind == "text/html":
                import re
                text = re.sub(r"<[^>]+>", " ", text)
            return " ".join(text.split())[:TEXT_LIMIT]
    return ""


def fetch(conn, uid):
    status, data = conn.uid("FETCH", uid, "(BODY.PEEK[HEADER] BODY.PEEK[TEXT]<0.6000>)")
    if status != "OK" or not data:
        return None
    raw = b"".join(part[1] for part in data if isinstance(part, tuple))
    message = email.message_from_bytes(raw)
    when = email.utils.parsedate_to_datetime(message.get("Date")) if message.get("Date") else None
    return {
        "from": decode(message.get("From")),
        "to": decode(message.get("To")),
        "subject": decode(message.get("Subject")),
        "date": when.isoformat() if when else "",
        "id": (message.get("Message-ID") or "").strip(),
        "text": body_text(message),
    }


def idle(conn, seconds):
    """Waits in IDLE until the server reports a change or the time is up. True when something arrived."""
    tag = conn._new_tag().decode()
    conn.send(f"{tag} IDLE\r\n".encode())
    line = conn.readline()
    if not line.startswith(b"+"):
        raise imaplib.IMAP4.error("IDLE not accepted")
    conn.sock.settimeout(seconds)
    changed = False
    try:
        while True:
            line = conn.readline()
            if not line:
                raise imaplib.IMAP4.abort("connection closed")
            if b"EXISTS" in line or b"RECENT" in line:
                changed = True
                break
    except (socket.timeout, TimeoutError):
        pass
    finally:
        conn.sock.settimeout(None)
        conn.send(b"DONE\r\n")
        while True:
            line = conn.readline()
            if not line or line.startswith(tag.encode()):
                break
    return changed


def newest_uid(conn):
    status, data = conn.uid("SEARCH", None, "ALL")
    uids = data[0].split() if status == "OK" and data and data[0] else []
    return int(uids[-1]) if uids else 0


def watch(account):
    conn = imaplib.IMAP4_SSL(account.get("host") or "imap.gmail.com", 993, ssl_context=ssl.create_default_context())
    conn.login(account["user"], account["password"])
    conn.select("INBOX", readonly=True)
    last = newest_uid(conn)
    say({"ready": True})
    while True:
        changed = idle(conn, IDLE_SECONDS)
        if not changed:
            conn.noop()
            continue
        status, data = conn.uid("SEARCH", None, f"UID {last + 1}:*")
        for uid in (data[0].split() if status == "OK" and data and data[0] else []):
            if int(uid) <= last:
                continue
            mail = fetch(conn, uid)
            last = max(last, int(uid))
            if mail:
                say({"mail": mail})


def main():
    try:
        account = json.loads(sys.stdin.readline())
    except ValueError:
        say({"error": "no account"})
        return 2
    pause = 5
    while True:
        try:
            watch(account)
        except imaplib.IMAP4.error as error:
            text = str(error)
            if "AUTHENTICATIONFAILED" in text or "Invalid credentials" in text or "Application-specific password" in text:
                say({"error": "login"})
                return 1
            say({"error": text[:200]})
        except (OSError, imaplib.IMAP4.abort) as error:
            say({"error": str(error)[:200]})
        time.sleep(pause)
        pause = min(pause * 2, 300)


if __name__ == "__main__":
    sys.exit(main())
