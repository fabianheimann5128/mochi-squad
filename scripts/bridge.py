"""Local MCP server for the coordinators. The app owns projects, agents and sessions; this process only
translates between MCP over HTTP (127.0.0.1, random port, bearer token) and the app (stdin/stdout).

Every coordinator session gets its own token, so the app knows which session is calling and judges a request by
that session's rights, not by anyone else's.

Protocol with the app:
  argv:   an optional port to listen on again after a restart (any free port otherwise)
  stdout: {"ready": true, "port": <port>}
  app → stdin: {"grant": "<token>", "caller": "<session id>"}   a session may call from now on
  app → stdin: {"revoke": "<token>"}                            the session ended
  stdout: {"id": "...", "tool": "...", "args": {...}, "caller": "<session id>"}   tool call
  app → stdin: {"id": "...", "result": {...}}                   answer
"""
import hmac
import json
import queue
import sys
import threading
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

MAX_BODY = 128_000
MAX_ARG = 24_000
MIN_TOKEN = 32
ANSWER_TIMEOUT = 90


def tool(name, description, *fields):
    return name, {"name": name, "description": description, "inputSchema": {
        "type": "object", "additionalProperties": False, "required": [f[0] for f in fields],
        "properties": {key: {"type": "string", "description": text} for key, text in fields}}}


PROJECT = ("project", "Exact project path returned by list_projects.")
TOOLS = dict([
    tool("list_projects", "List the project folders registered in Mochi Squad."),
    tool("overview", "Read-only status of every project: agents, what they work on, open sessions and routines."),
    tool("list_agents", "List the named agents of one project.", PROJECT),
    tool("start_named_agent", "Give a permanent agent the user set up an assignment. It continues its open session or starts a new one.",
         PROJECT, ("agent", "Agent id from list_agents."), ("task", "The assignment, written for the agent.")),
    tool("list_models", "List the models a helper or agent can run on, per program, with their ids."),
    tool("start_helper", "Start a helper for one piece of work, or send a helper of that role back to work. The helper works "
         "in the project's folder with your skills and the memory, in a session of its own; the user sees it working. You are "
         "told when it has finished, with its report. Use it for anything larger than a quick answer and for work a skill "
         "describes. The helper knows nothing of your chat: the task must say everything it needs.",
         PROJECT, ("role", "What the helper is, in two or three words, e.g. 'Web designer', 'Researcher', 'Copywriter'. The same role again continues with the same helper."),
         ("task", "The complete assignment: goal, facts, files, the skill to read, what the finished result looks like."),
         ("model", "Model id from list_models, or 'default'. A strong model for design, writing and hard thinking; a fast one for simple or bulk work.")),
    tool("create_agent", "Create a permanent named agent in a project, only when the user explicitly asks for one (for work you hand out yourself, use start_helper). Ask the user first for "
         "anything unclear (name, role, model). Full access only when the user asks for it: the user then confirms it in "
         "the app, and until then the agent works with 'edit'. Computer use stays with the user. It introduces itself in "
         "the team chat.",
         PROJECT, ("name", "Short first name, unique in the project."), ("job", "Role in a few words, e.g. 'Copywriter'."),
         ("instructions", "What the agent takes care of and how it works, written for the agent."),
         ("model", "Model id from list_models, or 'default'."), ("access", "'edit' (may change files in the project), 'read', or 'full' (no sandbox, no questions; only when the user asks for it, and the user confirms it in the app).")),
    tool("list_jobs", "List live agent sessions with their state."),
    tool("list_chats", "List saved chats of a project.", PROJECT),
    tool("read_chat", "Read the recent messages of a saved chat.", PROJECT, ("chat", "Chat id from list_chats.")),
    tool("show_in_app", "Open a place in the Mochi Squad app on the user's Mac while you explain it: settings, skills, memory, "
         "watchers, services, marketplace, running_tasks, glossary or tour. Use it when the user asks where something is or "
         "how to change it; it changes nothing by itself.",
         ("place", "One of: settings, skills, memory, watchers, services, marketplace, running_tasks, glossary, tour.")),
    tool("open_whiteboard", "Open a new whiteboard beside the chat on the user's Mac and draw on it while you talk: mind maps, "
         "flows, rings around a centre, step plans, columns, dashboards with numbers and charts. Use it when the user asks for "
         "a whiteboard or when a picture would explain better than text. The board is made in the given squad (an unknown path "
         "is refused) and the app shows that squad's chat beside it. Returns the board's file and a status that says whether the "
         "user really sees it (open, open-in-background, not-visible, not-shown); write it as described in the guide's section Whiteboard.", PROJECT, ("title", "A short title for the board.")),
    tool("propose_setting", "Suggest a change of a setting when the user asks for it or it would clearly help. The user sees what "
         "changes (worded by the app) with Apply and No; nothing changes before Apply. App settings: language (en/de), dictation "
         "(en/de), online_dictation (on/off), stay_awake (on/off), when_plan_used_up (ask/auto/off). "
         "Agent settings (give the agent): provider (claude/codex), model (an id from list_models), effort (auto or a level), "
         "access (read/edit), job, instructions, character. Full access and computer use are the user's own decision.",
         PROJECT, ("setting", "The setting's name from the list."), ("value", "The new value."),
         ("agent", "The agent's id from list_agents or its name; '-' for an app setting."),
         ("reason", "Why, in one short sentence for the user.")),
    tool("propose_watcher", "When the user asks you to keep an eye on something ('tell me when the price falls below 200 €', "
         "'when a customer mails, draft a reply'), propose a watcher: a check at an interval that reports only when the "
         "condition is met. The user sees your sentence as a card and starts it or not; nothing runs before. Prefer 60 "
         "minutes or more, it saves the user's plan. A watcher never sends, buys, publishes or deletes on its own; replies "
         "are drafts the user approves. Mails only through services the user connected.",
         PROJECT, ("sentence", "One plain sentence for the user, e.g. 'I check the lamp's price every 2 hours and tell you once it is below 200 €.'"),
         ("condition", "The condition in plain words, checkable by looking, e.g. 'The price on <link> is below 200 €'."),
         ("task", "What to look at, and what to do once the condition is met (report, write a draft and ask)."),
         ("minutes", "Minutes between two checks: 15, 30, 60, 120, 240, 480 or 1440."),
         ("web", "'yes' if checking needs the internet, otherwise 'no'.")),
    tool("applications_overview", "The Mochi app 'Job applications', if the user installed it: numbers, the sending plan and the "
         "latest applications with stage, company, role and dates. Read it before answering questions about applications."),
    tool("applications_record", "Add or update one job application in the Mochi app 'Job applications' after it was sent or when "
         "a reply came in. The same key updates the same entry, so nothing is doubled.",
         ("company", "Company name."), ("role", "Job title or 'Initiative application: <field>'."),
         ("stage", "draft, sent, received, talking, offer, rejected, bounced or withdrawn."),
         ("key", "A stable id: the Gmail message id of the sent mail, or another id; '-' if there is none."),
         ("details", "JSON object with any of: posting, website, email, contact, channel, source, location, category, resume, "
          "cover_letter, proof (link to the sent mail), next_step, note, sent (ISO date). '{}' when there is nothing more.")),
    tool("applications_plan", "Change the sending plan of the Mochi app 'Job applications' when the user asks. '-' keeps a value. "
         "Nothing is sent while active is 'no'. Pausing and changes while paused apply at once. Switching sending on, or sending "
         "more while it is on, only shows the user a card: they confirm it with a click in the app on their Mac, never from a "
         "messenger or the phone. Tell the user in one sentence what changed or that they have to confirm it in the app.",
         ("active", "'yes', 'no' or '-'."), ("minutes", "Minutes between two applications (5–1440) or '-'."),
         ("from_hour", "First hour of the day that sends, 0–23, or '-'."), ("until_hour", "Last hour that still sends, 0–23, or '-'."),
         ("days", "Days as numbers 1=Mon … 7=Sun, comma separated ('1,2,3,4,5'), 'all', or '-'."),
         ("daily_limit", "At most this many applications a day, 1–30, or '-'.")),
    tool("finance_overview", "The Mochi app 'Finance', if the user installed it: a month's income, spending and what is left, "
         "spending by category and payee, the last 12 months, subscriptions with next payments and cancellation deadlines, "
         "receipts to check. Read it before answering questions about money.",
         ("month", "The month as YYYY-MM, or '-' for the current month.")),
    tool("finance_search", "Bookings of the Mochi app 'Finance' that match, with their sums: for questions like 'what did I "
         "spend on eating out in November'. '-' leaves a filter out.",
         ("words", "Words in the title or note (a payee such as 'Rewe'), or '-'."),
         ("category", "A category such as dining, groceries, media, salary, or '-'."),
         ("from_date", "First day, YYYY-MM-DD, or '-'."), ("to_date", "Last day, YYYY-MM-DD, or '-'.")),
    tool("finance_record", "Add, change or remove a booking or a subscription in the Mochi app 'Finance' when the user tells "
         "you. A booking with the same key (from finance_search) is changed, not doubled. Say in one sentence what changed.",
         ("kind", "'income', 'expense' or 'subscription'."), ("title", "Payee or name, short (e.g. 'Netflix')."),
         ("amount", "The amount, e.g. '13.99', or '-' when changing something else."),
         ("details", "JSON object with any of: date (YYYY-MM-DD), category, currency, note, key (to change a booking), "
          "recurring / interval (monthly, yearly, …), next (next payment date), cancel_by, active ('no' = cancelled), "
          "delete ('yes' removes it). '{}' when there is nothing more.")),
    tool("shopping_overview", "The Mochi app 'Shopping', if the user installed it: the watchlist with current and lowest prices, "
         "target prices and alerts, the price-check schedule and the latest searches. Read it before answering questions about "
         "the user's shopping."),
    tool("shopping_save_search", "Save a finished product search in the Mochi app 'Shopping', so the user sees the options there. "
         "Only prices you read on the merchant's own page count as checked. Never with affiliate or tracking links.",
         ("query", "What the user is looking for, in their words, e.g. 'Noise-cancelling headphones under 250 €'."),
         ("note", "What you assumed or were told (budget, by when, must-haves), one or two sentences; '-' if nothing."),
         ("offers", "JSON array, the best option first, up to 5. Each: title, merchant, price (number), shipping (number, 0 = free), "
          "currency ('EUR'), delivery ('Tue, 9 Dec' or '2–3 days'), link (plain product page), image (picture URL), reason (one "
          "sentence why), checked (true if you read the price on the merchant's page), coupon (code), coupon_saving (number), "
          "coupon_state ('works' or 'failed' only if you really tried it, else 'untested').")),
    tool("shopping_watch", "Put a product on the watchlist of the Mochi app 'Shopping', or change one: a new price, a target price "
         "('tell me below 200 €'), a back-in-stock alert, bought, or remove. The link is the key: the same link updates the same entry.",
         ("link", "The product page (plain, without affiliate or tracking parameters)."),
         ("title", "The product's name, or '-' to keep it."),
         ("details", "JSON object with any of: merchant, price (number, without shipping), shipping (number), currency, image (URL), "
          "in_stock (true/false), target_price (number, or null to clear), stock_alert (true/false), bought (true/false), "
          "remove (true), note. '{}' when there is nothing more.")),
])


def valid_arguments(name, args):
    """Only known tools with exactly the required, non-empty text arguments."""
    schema = TOOLS.get(name, {}).get("inputSchema") if isinstance(name, str) else None
    return bool(schema) and isinstance(args, dict) and set(args) == set(schema["required"]) and all(
        isinstance(v, str) and v.strip() and len(v) <= MAX_ARG and "\x00" not in v for v in args.values())


class Relay:
    """Passes tool calls on to the app and waits for the matching answer. Also keeps the tokens the app granted."""

    def __init__(self, out):
        self.out = out
        self.lock = threading.Lock()
        self.waiting = {}
        self.grants = {}

    def caller(self, header):
        """Session id behind an Authorization header, or None. Every token is compared in constant time."""
        given, found = header.encode(), None
        with self.lock:
            grants = list(self.grants.items())
        for token, caller in grants:
            if hmac.compare_digest(given, b"Bearer " + token.encode()):
                found = caller
        return found

    def call(self, name, args, caller="", timeout=ANSWER_TIMEOUT):
        ident = uuid.uuid4().hex
        box = queue.Queue(maxsize=1)
        with self.lock:
            self.waiting[ident] = box
            self.out.write(json.dumps({"id": ident, "tool": name, "args": args, "caller": caller}) + "\n")
            self.out.flush()
        try:
            return box.get(timeout=timeout)
        except queue.Empty:
            return {"error": "Mochi Squad did not answer in time. Check list_jobs before retrying."}
        finally:
            with self.lock:
                self.waiting.pop(ident, None)

    def answer(self, line):
        """Handle one line from the app: a grant, a revocation or an answer. Faulty lines are ignored."""
        try:
            message = json.loads(line)
            if isinstance(message, dict) and "grant" in message:
                token, caller = message["grant"], message.get("caller")
                if not (isinstance(token, str) and len(token) >= MIN_TOKEN and isinstance(caller, str) and caller):
                    return False
                with self.lock:
                    self.grants[token] = caller
                return True
            if isinstance(message, dict) and "revoke" in message:
                with self.lock:
                    return self.grants.pop(message["revoke"], None) is not None
            ident, result = message["id"], message["result"]
        except (ValueError, KeyError, TypeError):
            return False
        with self.lock:
            box = self.waiting.get(ident)
        if box is None:
            return False
        try:
            box.put_nowait(result if isinstance(result, dict) else {"error": "Invalid answer"})
        except queue.Full:
            return False
        return True


def handle_rpc(call, relay, caller=""):
    """JSON-RPC message → (HTTP status, answer or None)."""
    if not isinstance(call, dict) or call.get("jsonrpc") != "2.0":
        return 400, None
    method, reply = call.get("method"), {"jsonrpc": "2.0", "id": call.get("id")}
    if isinstance(method, str) and method.startswith("notifications/") and "id" not in call:
        return 202, None
    if method == "initialize":
        reply["result"] = {"protocolVersion": "2025-03-26", "capabilities": {"tools": {}},
                           "serverInfo": {"name": "mochi", "version": "1.0"}}
    elif method == "ping":
        reply["result"] = {}
    elif method == "tools/list":
        reply["result"] = {"tools": list(TOOLS.values())}
    elif method == "tools/call":
        params = call.get("params") if isinstance(call.get("params"), dict) else {}
        name, args = params.get("name"), params.get("arguments", {})
        answer = relay.call(name, args, caller) if valid_arguments(name, args) else {"error": "Invalid tool arguments"}
        reply["result"] = {"content": [{"type": "text", "text": json.dumps(answer, ensure_ascii=False)}],
                           "isError": "error" in answer}
    else:
        reply["error"] = {"code": -32601, "message": "Method not found"}
    return 200, reply


class Handler(BaseHTTPRequestHandler):
    timeout = 15

    def log_message(self, *args):
        pass

    def send(self, status, payload=None):
        data = b"" if payload is None else json.dumps(payload).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        self.send(405)

    def do_POST(self):
        port = self.server.server_address[1]
        # No browser (Origin) and no foreign host name (DNS rebinding); tokens are compared in constant time.
        if self.path != "/mcp":
            return self.send(404)
        if self.headers.get("Host") not in {f"127.0.0.1:{port}", f"localhost:{port}"} or self.headers.get("Origin"):
            return self.send(403)
        caller = self.server.relay.caller(self.headers.get("Authorization", ""))
        if caller is None:
            return self.send(401)
        try:
            length = int(self.headers.get("Content-Length", ""))
        except ValueError:
            return self.send(411)
        if not 0 < length <= MAX_BODY:
            return self.send(413)
        try:
            call = json.loads(self.rfile.read(length))
        except ValueError:
            return self.send(400)
        status, reply = handle_rpc(call, self.server.relay, caller)
        self.send(status, reply)


def listen(port=0):
    """Binds to the wanted port, or to any free one if it is taken (or none is wanted)."""
    if port:
        try:
            return ThreadingHTTPServer(("127.0.0.1", port), Handler)
        except OSError:
            pass
    return ThreadingHTTPServer(("127.0.0.1", 0), Handler)


def serve(inp=sys.stdin, out=sys.stdout, port=0):
    server = listen(port)
    server.daemon_threads = True
    server.relay = Relay(out)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    out.write(json.dumps({"ready": True, "port": server.server_address[1]}) + "\n")
    out.flush()
    try:
        for line in inp:
            server.relay.answer(line)
    finally:
        server.shutdown()
        server.server_close()


def main():
    # After a restart the app asks for the port of the first start, which running sessions still use.
    wanted = sys.argv[1] if len(sys.argv) > 1 else ""
    serve(port=int(wanted) if wanted.isdigit() and 1024 < int(wanted) < 65536 else 0)


if __name__ == "__main__":
    main()
