// WhatsApp link for Mochi Squad. Runs as a linked device of the user's own WhatsApp account, like WhatsApp Web,
// through the unofficial Baileys library. It reads and writes one chat only: "Message yourself". Every other
// chat, group and status is ignored and never leaves this process.
//
//   node bridge.mjs <auth-folder>
//
// Protocol with the app (one JSON object per line):
//   stdout: {"qr": "<text for the QR code>"}                 scan in WhatsApp › Linked Devices
//   stdout: {"state": "connecting" | "open" | "logged_out", "number": "<own number>"}
//   stdout: {"message": {"id": "...", "text": "..."}}        the user wrote in "Message yourself"
//   stdout: {"file": {"id": "...", "kind": "voice"|"photo"|"document", "path": "...", "name": "...", "caption": "..."}}
//                                                            a voice message, photo or file, saved into the app's folder
//   stdout: {"fileError": {"reason": "large" | "network"}}   "large": more than MAX_FILE (25 MiB)
//   stdout: {"unsupported": true}                            the user sent something Mochi cannot read
//   stdout: {"error": "..."}                                 short reason without personal data
//   stdin:  {"send": "<text>"}  {"logout": true}  {"folder": "<path>"}  {"sendFile": "<path>", "caption": "..."}
// When stdin closes (the app quit), the process ends.
import { randomUUID } from 'node:crypto';
import { open, readFile, stat, unlink } from 'node:fs/promises';
import { basename, extname, isAbsolute, join } from 'node:path';
import { createInterface } from 'node:readline';
import makeWASocket, { DisconnectReason, downloadMediaMessage, fetchLatestBaileysVersion, fetchLatestWaWebVersion, jidNormalizedUser, normalizeMessageContent, useMultiFileAuthState } from '@whiskeysockets/baileys';

const authFolder = process.argv[2];
if (!authFolder) {
  console.error('usage: node bridge.mjs <auth-folder>');
  process.exit(64);
}

const CHUNK = 4000;
/** Largest file taken in or sent out, as the app checks too. */
const MAX_FILE = 25 * 1024 * 1024;
/** Downloads at the same time, and how many more may wait. */
const DOWNLOADS = 2;
const WAITING = 8;
let active = 0;
const queue = [];
/** Ids of incoming messages already handled in this run: a message delivered again is taken once (the app keeps
 * them across restarts too). */
const taken = new Set();
/** Where downloads go: a folder of the app's own, set by the app. */
let folder = null;
const emit = (event) => process.stdout.write(JSON.stringify(event) + '\n');
const silent = { level: 'silent', child: () => silent, trace() {}, debug() {}, info() {}, warn() {}, error() {}, fatal() {} };
const startedAt = Math.floor(Date.now() / 1000);
/** Ids of messages this process sent, so that an echo is never read as a message from the user. */
const sent = new Set();

const { state, saveCreds } = await useMultiFileAuthState(authFolder);
let socket;
let retries = 0;
let stopping = false;
/** WhatsApp turns away a client whose version is too old (405), and the version built into the library ages within
 * weeks: no code was ever shown. So the current WhatsApp Web version is asked for at every start (and again after a
 * 405); the library's own list and its built-in version are the fallbacks. */
let version;
let outdated = 0;
/** A usable version: exactly three whole numbers, none negative, each fitting the uint32 fields WhatsApp's client
 * payload carries them in, the first at least 1. Anything else is ignored and the next source (in the end the
 * library's built-in version) is used. */
function validVersion(value) {
  return Array.isArray(value) && value.length === 3
    && value.every((part) => Number.isSafeInteger(part) && part >= 0 && part <= 0xFFFFFFFF) && value[0] >= 1;
}
async function currentVersion() {
  for (const ask of [() => fetchLatestWaWebVersion({}), () => fetchLatestBaileysVersion()]) {
    try {
      const found = await ask();
      if (validVersion(found?.version)) return [...found.version];
    } catch {}
  }
  return undefined;
}
version = await currentVersion();

const ownJids = () => [state.creds.me?.id, state.creds.me?.lid].filter(Boolean).map((jid) => jidNormalizedUser(jid));
const ownNumber = () => (state.creds.me?.id ?? '').split(':')[0].split('@')[0];

function connect() {
  const current = makeWASocket({
    auth: state,
    ...(version ? { version } : {}),
    logger: silent,
    browser: ['Mochi Squad', 'Chrome', '1.0'],
    syncFullHistory: false,
    shouldSyncHistoryMessage: () => false,
    markOnlineOnConnect: false,
    emitOwnEvents: false,
    getMessage: async () => undefined,
    connectTimeoutMs: 30_000,
    qrTimeout: 60_000,
    // Everything but the own chat is dropped before it is even decrypted.
    shouldIgnoreJid: (jid) => !ownJids().includes(jidNormalizedUser(jid)),
  });
  socket = current;
  current.ev.on('creds.update', saveCreds);
  current.ev.on('connection.update', (update) => {
    if (socket !== current) return;
    if (update.qr) emit({ qr: update.qr });
    if (update.connection === 'open') {
      retries = 0;
      outdated = 0;
      emit({ state: 'open', number: ownNumber() });
    }
    if (update.connection === 'close') {
      const code = update.lastDisconnect?.error?.output?.statusCode;
      if (code === DisconnectReason.loggedOut) {
        emit({ state: 'logged_out' });
        process.exit(0);
      }
      if (stopping) return;
      if (code === 405) {
        // Turned away as too old: ask for the current version once more; after a few tries say so instead of
        // showing "connecting" forever.
        if (++outdated > 3) { emit({ error: 'outdated' }); process.exit(3); }
        emit({ state: 'connecting' });
        currentVersion().then((found) => { if (found) version = found; setTimeout(connect, 1000 * outdated); });
        return;
      }
      // Right after scanning the code WhatsApp asks for one restart; other drops are retried with a growing pause.
      emit({ state: 'connecting' });
      setTimeout(connect, code === DisconnectReason.restartRequired ? 0 : Math.min(30_000, 1000 * 2 ** retries++));
    }
  });
  current.ev.on('messages.upsert', (event) => {
    if (socket !== current || event.requestId) return;
    for (const message of event.messages) {
      const { key } = message;
      if (!key?.fromMe || key.participant || !key.id || sent.has(key.id)) continue;
      if (!ownJids().includes(jidNormalizedUser(key.remoteJid ?? ''))) continue;
      // Nothing from before this start: old messages would otherwise be answered again.
      if (Number(message.messageTimestamp ?? 0) < startedAt - 30) continue;
      if (taken.has(key.id)) continue;
      taken.add(key.id);
      if (taken.size > 2000) taken.delete(taken.values().next().value);
      const content = normalizeMessageContent(message.message);
      if (!content || content.protocolMessage || content.reactionMessage) continue;
      const text = content.conversation ?? content.extendedTextMessage?.text;
      if (typeof text === 'string' && text.trim()) { emit({ message: { id: key.id, text } }); continue; }
      const media = attachment(content);
      if (media) save(message, media).catch(() => emit({ fileError: { reason: 'network' } }));
      else emit({ unsupported: true });
    }
  });
}

/** Kind, name, size and caption of a voice message, photo or file, or null. */
function attachment(content) {
  if (content.audioMessage) return { kind: 'voice', name: 'voice.ogg', size: Number(content.audioMessage.fileLength ?? 0), caption: '' };
  if (content.imageMessage) return { kind: 'photo', name: 'photo.jpg', size: Number(content.imageMessage.fileLength ?? 0), caption: content.imageMessage.caption ?? '' };
  const doc = content.documentMessage ?? content.documentWithCaptionMessage?.message?.documentMessage;
  if (doc) return { kind: 'document', name: basename(doc.fileName ?? 'file'), size: Number(doc.fileLength ?? 0), caption: doc.caption ?? '' };
  if (content.videoMessage) return { kind: 'document', name: 'video.mp4', size: Number(content.videoMessage.fileLength ?? 0), caption: content.videoMessage.caption ?? '' };
  return null;
}

/** Downloads into the app's folder under a random name; never anywhere else, never more than MAX_FILE. The file is
 * streamed to disk and the download stops as soon as it grows past MAX_FILE, also when WhatsApp gave no size; at most
 * DOWNLOADS run at once, and at most WAITING more wait for their turn. */
async function save(message, media) {
  if (!folder) return emit({ fileError: { reason: 'network' } });
  if (media.size > MAX_FILE) return emit({ fileError: { reason: 'large' } });
  if (active >= DOWNLOADS && queue.length >= WAITING) return emit({ fileError: { reason: 'network' } });
  await turn();
  try {
    const stream = await downloadMediaMessage(message, 'stream', {});
    const ext = extname(media.name);
    const target = join(folder, randomUUID().replaceAll('-', '') + (/^\.[A-Za-z0-9]{1,8}$/.test(ext) ? ext : ''));
    const written = await capped(stream, target, MAX_FILE);
    if (written === null) return emit({ fileError: { reason: 'large' } });
    emit({ file: { id: message.key.id, kind: media.kind, path: target, name: media.name.slice(0, 120), caption: media.caption.slice(0, 4000) } });
  } finally {
    active -= 1;
    queue.shift()?.();
  }
}

/** Waits until fewer than DOWNLOADS run. */
function turn() {
  if (active < DOWNLOADS) { active += 1; return Promise.resolve(); }
  return new Promise((resolve) => queue.push(() => { active += 1; resolve(); }));
}

/** Writes the stream into a new private file; the byte count, or null (and no file) once it passes `limit`. */
async function capped(stream, target, limit) {
  const handle = await open(target, 'wx', 0o600);
  let size = 0;
  let ok = false;
  try {
    for await (const chunk of stream) {
      size += chunk.length;
      if (size > limit) break;
      await handle.write(chunk);
    }
    ok = size <= limit;
  } finally {
    await handle.close();
    if (!ok) {
      stream.destroy?.();
      await unlink(target).catch(() => {});
    }
  }
  return ok ? size : null;
}

/** Sends a file the app picked into the own chat: pictures as pictures, the rest as documents. */
async function sendFile(path, caption) {
  const [jid] = ownJids();
  if (!socket || !jid) return emit({ error: 'not_connected' });
  const info = await stat(path);
  if (!info.isFile() || info.size < 1 || info.size > MAX_FILE) return emit({ error: 'send_failed' });
  const data = await readFile(path);
  const picture = ['.jpg', '.jpeg', '.png'].includes(extname(path).toLowerCase());
  const content = picture ? { image: data, caption } : { document: data, fileName: basename(path), mimetype: 'application/octet-stream', caption };
  const result = await socket.sendMessage(jid, content);
  if (result?.key?.id) sent.add(result.key.id);
}

async function send(text) {
  const [jid] = ownJids();
  if (!socket || !jid) return emit({ error: 'not_connected' });
  for (let start = 0; start < text.length; start += CHUNK) {
    const result = await socket.sendMessage(jid, { text: text.slice(start, start + CHUNK) });
    if (result?.key?.id) sent.add(result.key.id);
    if (sent.size > 2000) sent.delete(sent.values().next().value);
  }
}

const lines = createInterface({ input: process.stdin });
lines.on('line', (line) => {
  let command;
  try { command = JSON.parse(line); } catch { return; }
  if (typeof command?.send === 'string' && command.send) send(command.send).catch(() => emit({ error: 'send_failed' }));
  else if (typeof command?.folder === 'string' && isAbsolute(command.folder)) folder = command.folder;
  else if (typeof command?.sendFile === 'string' && isAbsolute(command.sendFile)) {
    sendFile(command.sendFile, typeof command.caption === 'string' ? command.caption.slice(0, 1000) : '').catch(() => emit({ error: 'send_failed' }));
  }
  else if (command?.logout) {
    stopping = true;
    Promise.resolve(socket?.logout()).catch(() => {}).finally(() => { emit({ state: 'logged_out' }); process.exit(0); });
  }
});
lines.on('close', () => { stopping = true; socket?.end(undefined); process.exit(0); });

connect();
