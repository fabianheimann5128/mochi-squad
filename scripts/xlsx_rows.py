"""Reads the first table of an .xlsx file and prints its rows as JSON, for the apps' import.

Only the standard library: an .xlsx is a zip of XML files. Cells are returned as text by column header; links that
are HYPERLINK formulas come back as their URL, dates as ISO strings. Nothing is written anywhere.

    python3 xlsx_rows.py <file.xlsx> [sheet name]  →  {"headers": [...], "rows": [{header: value}]}
"""

import datetime
import json
import re
import sys
import zipfile
import xml.etree.ElementTree as ET

M = "{http://schemas.openxmlformats.org/spreadsheetml/2006/main}"
R = "{http://schemas.openxmlformats.org/officeDocument/2006/relationships}"
MAX_BYTES = 40 * 1024 * 1024
MAX_ROWS = 20_000
LINK = re.compile(r'HYPERLINK\("([^"]+)"')


def column(ref):
    letters = re.match(r"[A-Z]+", ref).group()
    number = 0
    for char in letters:
        number = number * 26 + ord(char) - 64
    return number


def sheet_path(book, name):
    """The worksheet file of the named sheet, or of the first one."""
    workbook = ET.fromstring(book.read("xl/workbook.xml"))
    rels = ET.fromstring(book.read("xl/_rels/workbook.xml.rels"))
    targets = {rel.get("Id"): rel.get("Target") for rel in rels}
    sheets = list(workbook.iter(M + "sheet"))
    chosen = next((s for s in sheets if s.get("name") == name), sheets[0] if sheets else None)
    if chosen is None:
        raise ValueError("no sheet")
    target = targets[chosen.get(R + "id")].lstrip("/")
    return target if target.startswith("xl/") else "xl/" + target


def date_columns(book, sheet):
    """Styles whose number format is a date: their numbers are Excel serial days."""
    try:
        styles = ET.fromstring(book.read("xl/styles.xml"))
    except KeyError:
        return set()
    custom = {f.get("numFmtId"): f.get("formatCode", "") for f in styles.iter(M + "numFmt")}
    xfs = styles.find(M + "cellXfs")
    dated = set()
    for index, xf in enumerate(list(xfs) if xfs is not None else []):
        fmt = xf.get("numFmtId", "0")
        code = custom.get(fmt, "")
        if fmt in {"14", "15", "16", "17", "22"} or (code and re.search(r"[dy]", code.lower()) and "0.0" not in code):
            dated.add(str(index))
    return dated


def read(path, name=None):
    with zipfile.ZipFile(path) as book:
        if sum(i.file_size for i in book.infolist()) > MAX_BYTES:
            raise ValueError("file too large")
        shared = []
        if "xl/sharedStrings.xml" in book.namelist():
            for item in ET.fromstring(book.read("xl/sharedStrings.xml")).findall(M + "si"):
                shared.append("".join(t.text or "" for t in item.iter(M + "t")))
        dated = date_columns(book, None)
        grid = []
        for row in ET.fromstring(book.read(sheet_path(book, name))).iter(M + "row"):
            cells = {}
            for cell in row.findall(M + "c"):
                kind, value, formula = cell.get("t"), cell.find(M + "v"), cell.find(M + "f")
                text = ""
                if formula is not None and formula.text and LINK.search(formula.text):
                    text = LINK.search(formula.text).group(1)
                elif kind == "inlineStr":
                    text = "".join(t.text or "" for t in cell.iter(M + "t"))
                elif value is not None and value.text is not None:
                    text = shared[int(value.text)] if kind == "s" else value.text
                    if kind not in ("s", "str", "b") and cell.get("s") in dated:
                        try:
                            moment = datetime.datetime(1899, 12, 30) + datetime.timedelta(days=float(text))
                            text = moment.replace(microsecond=0).isoformat()
                        except (ValueError, OverflowError):
                            pass
                cells[column(cell.get("r"))] = text.strip()
            grid.append(cells)
            if len(grid) > MAX_ROWS:
                break
    # The header row: the first with at least five filled cells.
    start = next((i for i, cells in enumerate(grid) if sum(1 for v in cells.values() if v) >= 5), None)
    if start is None:
        return {"headers": [], "rows": []}
    header = grid[start]
    headers = [header[c] for c in sorted(header) if header[c]]
    rows = []
    for cells in grid[start + 1:]:
        record = {header[c]: cells.get(c, "") for c in sorted(header) if header[c]}
        if sum(1 for v in record.values() if v) >= 2:
            rows.append(record)
    return {"headers": headers, "rows": rows}


def main(argv):
    if not argv:
        print(json.dumps({"error": "usage: xlsx_rows.py <file.xlsx> [sheet]"}))
        return 2
    try:
        print(json.dumps(read(argv[0], argv[1] if len(argv) > 1 else None), ensure_ascii=False))
    except (OSError, KeyError, ValueError, zipfile.BadZipFile, ET.ParseError) as error:
        print(json.dumps({"error": str(error)[:200]}))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
