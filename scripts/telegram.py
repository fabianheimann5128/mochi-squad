"""Telegram link for Mochi Squad: a bot the user created themselves, read by long polling.

No server and no public address are needed: this process asks Telegram for new messages (getUpdates) and the app
tells it what to send. Only private chats count, and after pairing only the one account the user confirmed.

Protocol with the app (one JSON object per line):
  app → stdin, first line: the bot token (never written anywhere, never printed)
  stdout: {"ready": true, "bot": "<user name>", "name": "<display name>"}
  stdout: {"start": {"code": "...", "user": <id>, "name": "...", "username": "..."}}   someone pressed Start with a pairing code
  stdout: {"message": {"user": <id>, "text": "..."}}       a text from the allowed account
  stdout: {"file": {"user": <id>, "kind": "voice"|"photo"|"document", "path": "...", "name": "...", "caption": "..."}}
                                                           a voice message, photo or file, downloaded into the app's folder
  stdout: {"fileError": {"user": <id>, "reason": "large" | "network"}}
  stdout: {"button": {"user": <id>, "data": "..."}}        the allowed account pressed a button of a message
  stdout: {"unsupported": {"user": <id>}}                  the allowed account sent something Mochi cannot read
  stdout: {"error": "token" | "network" | "conflict"}
  app → stdin: {"allow": <id or null>}   {"send": "<text>", "to": <id>}   {"folder": "<path>"} where downloads go
  app → stdin: {"ask": "<text>", "buttons": [{"title": "...", "data": "..."}], "to": <id>}   a message with buttons
  app → stdin: {"sendFile": "<path>", "caption": "...", "to": <id>}   a file to the account
When stdin closes (the app quit), the process ends.
"""
import json
import os
import re
import uuid
import sys
import threading
import time
import urllib.error
import urllib.request

API = "https://api.telegram.org/bot{token}/{method}"
CHUNK = 4000
POLL_SECONDS = 50
PAIRING = re.compile(r"/start\s+([A-Za-z0-9_-]{16,64})")
FILE_API = "https://api.telegram.org/file/bot{token}/{path}"
# The Bot API hands out files up to 20 MB.
MAX_DOWNLOAD = 20 * 1024 * 1024
# What the app sends back: at most 25 MB, as the app checks too.
MAX_UPLOAD = 25 * 1024 * 1024
SAFE_EXT = re.compile(r"^\.[A-Za-z0-9]{1,8}$")


def emit(event, out=sys.stdout):
    out.write(json.dumps(event, ensure_ascii=False) + "\n")
    out.flush()


def call(token, method, params=None, timeout=20, opener=urllib.request.urlopen):
    """Calls the Bot API and returns the result, or raises OSError/ValueError. The token only ever goes to Telegram."""
    request = urllib.request.Request(API.format(token=token, method=method), data=json.dumps(params or {}).encode(),
                                     headers={"Content-Type": "application/json"})
    try:
        with opener(request, timeout=timeout) as response:
            body = json.loads(response.read())
    except urllib.error.HTTPError as error:
        # 401: wrong token. 409: another program is polling the same bot.
        raise ValueError({401: "token", 404: "token", 409: "conflict"}.get(error.code, "network")) from None
    if not isinstance(body, dict) or body.get("ok") is not True:
        raise ValueError("network")
    return body.get("result")


def chunks(text, size=CHUNK):
    """Splits a long text at line breaks where possible; Telegram takes at most 4096 characters per message."""
    parts = []
    while len(text) > size:
        cut = text.rfind("\n", size // 2, size)
        cut = cut if cut > 0 else size
        parts.append(text[:cut])
        text = text[cut:].lstrip("\n")
    return parts + ([text] if text else [])


def attachment(message):
    """(kind, file_id, name, size) of a voice message, photo or file in a message, or None."""
    for key in ("voice", "audio"):
        item = message.get(key)
        if isinstance(item, dict) and isinstance(item.get("file_id"), str):
            return "voice", item["file_id"], str(item.get("file_name") or "voice.ogg"), item.get("file_size") or 0
    photos = message.get("photo")
    if isinstance(photos, list) and photos:
        fitting = [p for p in photos if isinstance(p, dict) and isinstance(p.get("file_id"), str) and (p.get("file_size") or 0) <= MAX_DOWNLOAD]
        if fitting:
            best = max(fitting, key=lambda p: (p.get("width") or 0) * (p.get("height") or 0))
            return "photo", best["file_id"], "photo.jpg", best.get("file_size") or 0
    for key in ("document", "video"):
        item = message.get(key)
        if isinstance(item, dict) and isinstance(item.get("file_id"), str):
            return "document", item["file_id"], str(item.get("file_name") or (key + ".mp4")), item.get("file_size") or 0
    return None


def classify(update, allowed):
    """What an update means for the app: ("start", …), ("message", …), ("media", …), ("button", …), ("unsupported", …)
    or None to ignore it. Only the paired account counts for anything but the pairing itself."""
    query = update.get("callback_query") if isinstance(update, dict) else None
    if isinstance(query, dict):
        sender = query.get("from") or {}
        data = query.get("data")
        if allowed is not None and sender.get("id") == allowed and isinstance(data, str) and len(data) <= 64:
            return "button", {"user": allowed, "data": data, "query": str(query.get("id") or "")}
        return None
    message = update.get("message") if isinstance(update, dict) else None
    if not isinstance(message, dict):
        return None
    sender, chat = message.get("from") or {}, message.get("chat") or {}
    user = sender.get("id")
    # Private chats only: in a group, anyone could talk to the bot.
    if not isinstance(user, int) or chat.get("type") != "private" or chat.get("id") != user or sender.get("is_bot"):
        return None
    text = message.get("text") if isinstance(message.get("text"), str) else ""
    pairing = PAIRING.fullmatch(text.strip())
    if pairing:
        name = " ".join(str(x) for x in (sender.get("first_name"), sender.get("last_name")) if x)[:200]
        return "start", {"code": pairing[1], "user": user, "name": name, "username": str(sender.get("username") or "")[:64]}
    if allowed is None or user != allowed:
        return None
    if text.strip() and not text.startswith("/start"):
        return "message", {"user": user, "text": text[:16000]}
    found = attachment(message)
    if found and not text:
        kind, file_id, name, size = found
        caption = message.get("caption") if isinstance(message.get("caption"), str) else ""
        return "media", {"user": user, "kind": kind, "file_id": file_id, "name": name[:120], "size": size, "caption": caption[:4000]}
    return ("unsupported", {"user": user}) if not text else None


def multipart(fields, file_field, file_name, data):
    """A multipart/form-data body for one file upload."""
    boundary = "mochi" + uuid.uuid4().hex
    parts = []
    for key, value in fields.items():
        parts.append(f"--{boundary}\r\nContent-Disposition: form-data; name=\"{key}\"\r\n\r\n{value}\r\n".encode())
    safe = re.sub(r'[\r\n"\\]', "_", file_name)[:120] or "file"
    parts.append(f"--{boundary}\r\nContent-Disposition: form-data; name=\"{file_field}\"; filename=\"{safe}\"\r\n"
                 f"Content-Type: application/octet-stream\r\n\r\n".encode() + data + b"\r\n")
    parts.append(f"--{boundary}--\r\n".encode())
    return b"".join(parts), "multipart/form-data; boundary=" + boundary


class Link:
    def __init__(self, token, out=sys.stdout, opener=urllib.request.urlopen):
        self.token, self.out, self.opener = token, out, opener
        self.allowed = None
        self.folder = None
        self.lock = threading.Lock()

    def download(self, media):
        """Fetches a voice message, photo or file of the paired account into the app's folder (never elsewhere)."""
        with self.lock:
            folder = self.folder
        user = media["user"]
        if not folder or (media.get("size") or 0) > MAX_DOWNLOAD:
            emit({"fileError": {"user": user, "reason": "large" if folder else "network"}}, self.out)
            return
        try:
            info = call(self.token, "getFile", {"file_id": media["file_id"]}, opener=self.opener)
            path = info.get("file_path") if isinstance(info, dict) else None
            if not isinstance(path, str) or ".." in path or (info.get("file_size") or 0) > MAX_DOWNLOAD:
                raise ValueError("network")
            with self.opener(FILE_API.format(token=self.token, path=path), timeout=60) as response:
                data = response.read(MAX_DOWNLOAD + 1)
            if len(data) > MAX_DOWNLOAD:
                emit({"fileError": {"user": user, "reason": "large"}}, self.out)
                return
        except (OSError, ValueError):
            emit({"fileError": {"user": user, "reason": "network"}}, self.out)
            return
        ext = os.path.splitext(media["name"])[1] or os.path.splitext(path)[1]
        target = os.path.join(folder, uuid.uuid4().hex + (ext if SAFE_EXT.match(ext or "") else ""))
        fd = os.open(target, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
        with os.fdopen(fd, "wb") as handle:
            handle.write(data)
        emit({"file": {"user": user, "kind": media["kind"], "path": target, "name": media["name"], "caption": media.get("caption", "")}}, self.out)

    def upload(self, path, caption, allowed):
        """Sends a file the app picked; photos as photos, everything else as a document."""
        try:
            size = os.path.getsize(path)
            if not os.path.isfile(path) or size < 1 or size > MAX_UPLOAD:
                raise OSError("size")
            with open(path, "rb") as handle:
                data = handle.read(MAX_UPLOAD + 1)
            photo = os.path.splitext(path)[1].lower() in (".jpg", ".jpeg", ".png") and size <= 10 * 1024 * 1024
            body, kind = multipart({"chat_id": str(allowed), "caption": caption[:1000]}, "photo" if photo else "document",
                                   os.path.basename(path), data)
            request = urllib.request.Request(API.format(token=self.token, method="sendPhoto" if photo else "sendDocument"),
                                             data=body, headers={"Content-Type": kind})
            with self.opener(request, timeout=120) as response:
                if json.loads(response.read()).get("ok") is not True:
                    raise ValueError("network")
        except (OSError, ValueError):
            emit({"error": "network"}, self.out)

    def command(self, line):
        """One line from the app."""
        try:
            command = json.loads(line)
        except ValueError:
            return
        if not isinstance(command, dict):
            return
        if "allow" in command:
            with self.lock:
                self.allowed = command["allow"] if isinstance(command["allow"], int) else None
        elif isinstance(command.get("folder"), str) and os.path.isabs(command["folder"]):
            with self.lock:
                self.folder = command["folder"]
        elif isinstance(command.get("ask"), str) and isinstance(command.get("buttons"), list) and isinstance(command.get("to"), int):
            with self.lock:
                allowed = self.allowed
            if command["to"] != allowed:
                return
            rows = [[{"text": str(b.get("title"))[:60], "callback_data": str(b.get("data"))[:64]}]
                    for b in command["buttons"][:6] if isinstance(b, dict) and b.get("title") and b.get("data")]
            try:
                call(self.token, "sendMessage", {"chat_id": allowed, "text": chunks(command["ask"])[0] if command["ask"] else "…",
                                                 "disable_web_page_preview": True, "reply_markup": {"inline_keyboard": rows}},
                     opener=self.opener)
            except (OSError, ValueError):
                emit({"error": "network"}, self.out)
        elif isinstance(command.get("sendFile"), str) and isinstance(command.get("to"), int):
            with self.lock:
                allowed = self.allowed
            if command["to"] != allowed:
                return
            caption = command.get("caption") if isinstance(command.get("caption"), str) else ""
            threading.Thread(target=self.upload, args=(command["sendFile"], caption, allowed), daemon=True).start()
        elif isinstance(command.get("send"), str) and isinstance(command.get("to"), int):
            with self.lock:
                allowed = self.allowed
            # Answers go to the paired account only, whatever the caller asks for.
            if command["to"] != allowed:
                return
            for part in chunks(command["send"]):
                try:
                    call(self.token, "sendMessage", {"chat_id": allowed, "text": part, "disable_web_page_preview": True})
                except (OSError, ValueError):
                    emit({"error": "network"}, self.out)
                    break

    def poll(self):
        offset, pause = None, 1
        while True:
            try:
                updates = call(self.token, "getUpdates", {"timeout": POLL_SECONDS, "offset": offset,
                                                          "allowed_updates": ["message", "callback_query"]},
                               timeout=POLL_SECONDS + 15, opener=self.opener)
                pause = 1
            except ValueError as error:
                emit({"error": str(error)}, self.out)
                if str(error) == "token":
                    return
                time.sleep(min(pause, 60))
                pause *= 2
                continue
            except OSError:
                time.sleep(min(pause, 60))
                pause *= 2
                continue
            for update in updates if isinstance(updates, list) else []:
                if isinstance(update, dict) and isinstance(update.get("update_id"), int):
                    offset = update["update_id"] + 1
                with self.lock:
                    allowed = self.allowed
                event = classify(update, allowed)
                if not event:
                    continue
                if event[0] == "media":
                    # Downloads run beside the polling, so a large file does not hold up the next message.
                    threading.Thread(target=self.download, args=(event[1],), daemon=True).start()
                elif event[0] == "button":
                    try:
                        call(self.token, "answerCallbackQuery", {"callback_query_id": event[1].pop("query")}, opener=self.opener)
                    except (OSError, ValueError):
                        event[1].pop("query", None)
                    emit({"button": event[1]}, self.out)
                else:
                    emit({event[0]: event[1]}, self.out)


def main():
    token = sys.stdin.readline().strip()
    if not re.fullmatch(r"\d{5,15}:[A-Za-z0-9_-]{30,60}", token):
        emit({"error": "token"})
        return
    me, pause, told = None, 2, False
    while me is None:
        try:
            me = call(token, "getMe")
            # A webhook left over from another tool would keep getUpdates from working.
            call(token, "deleteWebhook", {"drop_pending_updates": False})
        except (OSError, ValueError) as error:
            reason = str(error) if isinstance(error, ValueError) else "network"
            if reason == "token":
                emit({"error": "token"})
                return
            # No network at launch, or Telegram is down: say so once and keep trying.
            me = None
            if not told:
                emit({"error": reason})
                told = True
            time.sleep(min(pause, 60))
            pause *= 2
    emit({"ready": True, "bot": str(me.get("username") or ""), "name": str(me.get("first_name") or "")})
    link = Link(token)
    threading.Thread(target=link.poll, daemon=True).start()
    for line in sys.stdin:
        link.command(line)


if __name__ == "__main__":
    main()
