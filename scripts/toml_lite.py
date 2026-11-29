"""Just enough TOML to change Codex's config.toml without ever breaking it (Python 3.9 has no tomllib).

parse() reads the structure of a TOML document: tables, array tables, dotted keys, inline tables, arrays and
strings, with TOML's rules on what may be defined twice. Other values (numbers, dates, booleans) are checked against
TOML's grammar and kept as their text. Where TOML's rules are subtle, it errs on the side of refusing: a file it refuses is left as it is.
string() writes a basic string TOML accepts for any text.
"""
import re

BARE = re.compile(r"[A-Za-z0-9_-]+")
SCALAR = re.compile(r"[0-9A-Za-z+\-_.:]+")
DATE_TIME = re.compile(r"\d{4}-\d{2}-\d{2}[ ]\d{2}:")
# What an unquoted value may be (TOML 1.0): a boolean, an integer, a float, a date, a time or both.
_DEC = r"[+-]?(?:0|[1-9](?:_?[0-9])*)"
_FRACTION = r"\.[0-9](?:_?[0-9])*"
_EXPONENT = r"[eE][+-]?[0-9](?:_?[0-9])*"
_TIME = r"[0-9]{2}:[0-9]{2}:[0-9]{2}(?:\.[0-9]+)?"
_DATE = r"[0-9]{4}-[0-9]{2}-[0-9]{2}"
VALUE = re.compile("|".join((
    r"true|false",
    _DEC,
    r"0x[0-9A-Fa-f](?:_?[0-9A-Fa-f])*|0o[0-7](?:_?[0-7])*|0b[01](?:_?[01])*",
    _DEC + "(?:" + _FRACTION + "(?:" + _EXPONENT + ")?|" + _EXPONENT + ")",
    r"[+-]?(?:inf|nan)",
    _DATE + "(?:[Tt ]" + _TIME + "(?:[Zz]|[+-][0-9]{2}:[0-9]{2})?)?",
    _TIME,
)))
ESCAPES = {"b": "\b", "t": "\t", "n": "\n", "f": "\f", "r": "\r", '"': '"', "\\": "\\", "e": "\x1b"}


class Error(ValueError):
    pass


class Table(dict):
    """A table and how it came about: "implicit" (only as part of a header), "header", "dotted" or "inline"."""

    def __init__(self, kind):
        super().__init__()
        self.kind = kind


def string(text):
    """A TOML basic string for any text: quotes, backslashes and control characters escaped, everything else (also
    emoji) written as it is. Text that is no valid Unicode (lone surrogates) cannot be written and raises Error."""
    out = []
    for char in str(text):
        code = ord(char)
        if 0xD800 <= code <= 0xDFFF:
            raise Error("not a Unicode scalar value")
        if char in '"\\':
            out.append("\\" + char)
        elif char in "\b\t\n\f\r":
            out.append({"\b": "\\b", "\t": "\\t", "\n": "\\n", "\f": "\\f", "\r": "\\r"}[char])
        elif code < 0x20 or code == 0x7F:
            out.append("\\u%04X" % code)
        else:
            out.append(char)
    return '"' + "".join(out) + '"'


def plain(value):
    """The parsed document as ordinary dicts and lists."""
    if isinstance(value, dict):
        return {key: plain(item) for key, item in value.items()}
    if isinstance(value, list):
        return [plain(item) for item in value]
    return value


def parse(text):
    return _Parser(text).document()


class _Parser:
    def __init__(self, text):
        self.text = text[1:] if text.startswith("﻿") else text
        self.i = 0

    # Characters

    def peek(self, offset=0):
        index = self.i + offset
        return self.text[index] if index < len(self.text) else ""

    def fail(self, why):
        line = self.text.count("\n", 0, self.i) + 1
        raise Error(f"line {line}: {why}")

    def spaces(self):
        while self.peek() in (" ", "\t") and self.peek():
            self.i += 1

    def comment(self):
        if self.peek() == "#":
            while self.peek() and self.peek() not in "\r\n":
                self.i += 1

    def end_of_line(self):
        """After a header or key/value: only spaces and a comment until the line ends."""
        self.spaces()
        self.comment()
        if self.peek() == "\r" and self.peek(1) == "\n":
            self.i += 2
        elif self.peek() == "\n":
            self.i += 1
        elif self.peek():
            self.fail("unexpected text at the end of the line")

    def blank(self):
        """Spaces, newlines and comments, as allowed inside arrays."""
        while True:
            self.spaces()
            self.comment()
            if self.peek() in ("\n", "\r") and self.peek():
                self.i += 1
            else:
                return

    # Structure

    def document(self):
        root = Table("header")
        current = root
        while self.i < len(self.text):
            self.spaces()
            char = self.peek()
            if char in ("", "#", "\n", "\r"):
                self.end_of_line()
                continue
            if char == "[":
                current = self.header(root)
            else:
                self.pair(current)
            self.end_of_line()
        return root

    def header(self, root):
        array = self.peek(1) == "["
        self.i += 2 if array else 1
        self.spaces()
        keys = self.key()
        self.spaces()
        closing = "]]" if array else "]"
        if self.text[self.i:self.i + len(closing)] != closing:
            self.fail("header not closed")
        self.i += len(closing)
        table = root
        for part in keys[:-1]:
            child = table.get(part)
            if child is None:
                child = table[part] = Table("implicit")
            elif isinstance(child, list) and getattr(child, "tables", False):
                child = child[-1]
            elif not isinstance(child, Table) or child.kind in ("dotted", "inline"):
                self.fail("header reopens a value or a closed table")
            table = child
        last = keys[-1]
        existing = table.get(last)
        if array:
            if existing is None:
                existing = table[last] = _ArrayOfTables()
            elif not isinstance(existing, _ArrayOfTables):
                self.fail("array of tables over another value")
            fresh = Table("header")
            existing.append(fresh)
            return fresh
        if existing is None:
            existing = table[last] = Table("header")
        elif isinstance(existing, Table) and existing.kind == "implicit":
            existing.kind = "header"
        else:
            self.fail("table defined twice")
        return existing

    def pair(self, table):
        keys = self.key()
        self.spaces()
        if self.peek() != "=":
            self.fail("expected =")
        self.i += 1
        self.spaces()
        value = self.value()
        for part in keys[:-1]:
            child = table.get(part)
            if child is None:
                child = table[part] = Table("dotted")
            elif not isinstance(child, Table) or child.kind != "dotted":
                self.fail("dotted key extends a value or a table defined elsewhere")
            table = child
        if keys[-1] in table:
            self.fail("key defined twice")
        table[keys[-1]] = value

    def key(self):
        parts = [self.simple_key()]
        while True:
            self.spaces()
            if self.peek() != ".":
                return parts
            self.i += 1
            self.spaces()
            parts.append(self.simple_key())

    def simple_key(self):
        char = self.peek()
        if char == '"':
            if self.text.startswith('"""', self.i):
                self.fail("multi-line string as a key")
            return self.basic()
        if char == "'":
            if self.text.startswith("'''", self.i):
                self.fail("multi-line string as a key")
            return self.literal()
        match = BARE.match(self.text, self.i)
        if not match:
            self.fail("expected a key")
        self.i = match.end()
        return match.group()

    # Values

    def value(self):
        char = self.peek()
        if char == '"':
            return self.multi_basic() if self.text.startswith('"""', self.i) else self.basic()
        if char == "'":
            return self.multi_literal() if self.text.startswith("'''", self.i) else self.literal()
        if char == "[":
            return self.array()
        if char == "{":
            return self.inline()
        match = DATE_TIME.match(self.text, self.i)
        end = self.i + 10 if match else self.i
        found = SCALAR.match(self.text, end + (1 if match else 0))
        if not found:
            self.fail("expected a value")
        raw = self.text[self.i:found.end()]
        # A word that is no TOML value ("maybe") makes the whole file invalid: it is refused, and so left as it is.
        if not VALUE.fullmatch(raw):
            self.fail("not a valid value: " + raw[:40])
        self.i = found.end()
        return raw

    def basic(self):
        self.i += 1
        out = []
        while True:
            char = self.peek()
            if char == "":
                self.fail("string not closed")
            if char in "\r\n":
                self.fail("line break in a string")
            self.i += 1
            if char == '"':
                return "".join(out)
            if char == "\\":
                out.append(self.escape())
            else:
                self.control(char)
                out.append(char)

    def multi_basic(self):
        self.i += 3
        if self.peek() == "\n":
            self.i += 1
        elif self.peek() == "\r" and self.peek(1) == "\n":
            self.i += 2
        out = []
        while True:
            if self.text.startswith('"""', self.i):
                # Up to two quotes may stand right before the closing three.
                extra = 0
                while extra < 2 and self.text.startswith('"', self.i + 3 + extra):
                    extra += 1
                out.append('"' * extra)
                self.i += 3 + extra
                return "".join(out)
            char = self.peek()
            if char == "":
                self.fail("string not closed")
            self.i += 1
            if char == "\\":
                rest = self.i
                while rest < len(self.text) and self.text[rest] in " \t":
                    rest += 1
                if rest < len(self.text) and self.text[rest] in "\r\n":
                    # A backslash at the end of a line joins it with the next text.
                    self.i = rest
                    while self.peek() in (" ", "\t", "\r", "\n") and self.peek():
                        self.i += 1
                    continue
                out.append(self.escape())
            elif char in "\r\n":
                out.append(char)
            else:
                self.control(char)
                out.append(char)

    def literal(self):
        self.i += 1
        end = self.text.find("'", self.i)
        if end < 0 or any(c in "\r\n" for c in self.text[self.i:end]):
            self.fail("string not closed")
        value = self.text[self.i:end]
        for char in value:
            self.control(char)
        self.i = end + 1
        return value

    def multi_literal(self):
        self.i += 3
        if self.peek() == "\n":
            self.i += 1
        elif self.peek() == "\r" and self.peek(1) == "\n":
            self.i += 2
        end = self.text.find("'''", self.i)
        if end < 0:
            self.fail("string not closed")
        run = 3
        while self.text.startswith("'", end + run):
            run += 1
        if run > 5:
            self.fail("too many quotes")
        # Up to two quotes right before the closing three belong to the text.
        value = self.text[self.i:end + run - 3]
        for char in value:
            if char not in "\r\n":
                self.control(char)
        self.i = end + run
        return value

    def control(self, char):
        code = ord(char)
        if (code < 0x20 and char != "\t") or code == 0x7F:
            self.fail("control character in a string")

    def escape(self):
        code = self.peek()
        self.i += 1
        if code in ESCAPES:
            return ESCAPES[code]
        width = {"u": 4, "U": 8, "x": 2}.get(code)
        digits = self.text[self.i:self.i + (width or 0)]
        if not width or len(digits) != width or not all(c in "0123456789abcdefABCDEF" for c in digits):
            self.fail("invalid escape")
        number = int(digits, 16)
        if 0xD800 <= number <= 0xDFFF or number > 0x10FFFF:
            self.fail("escape is not a Unicode scalar value")
        self.i += width
        return chr(number)

    def array(self):
        self.i += 1
        items = []
        while True:
            self.blank()
            if self.peek() == "]":
                self.i += 1
                return items
            items.append(self.value())
            self.blank()
            if self.peek() == ",":
                self.i += 1
            elif self.peek() == "]":
                self.i += 1
                return items
            else:
                self.fail("expected , or ] in an array")

    def inline(self):
        self.i += 1
        table = Table("dotted")
        self.spaces()
        if self.peek() == "}":
            self.i += 1
            table.kind = "inline"
            return table
        while True:
            self.spaces()
            self.pair(table)
            self.spaces()
            if self.peek() == ",":
                self.i += 1
            elif self.peek() == "}":
                self.i += 1
                _close(table)
                return table
            else:
                self.fail("expected , or } in an inline table")


class _ArrayOfTables(list):
    tables = True


def _close(table):
    """An inline table and the tables its dotted keys made are complete: nothing may be added later."""
    table.kind = "inline"
    for value in table.values():
        if isinstance(value, Table):
            _close(value)
