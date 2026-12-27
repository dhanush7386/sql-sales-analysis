"""Load the BrightCart SQL files and print each analysis question."""

import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parent
SQL_DIR = ROOT / "sql"
DB_PATH = ROOT / "brightcart.db"


def load_script(connection: sqlite3.Connection, filename: str) -> None:
    script = (SQL_DIR / filename).read_text(encoding="utf-8")
    connection.executescript(script)


def question_blocks(sql_text: str) -> list[tuple[str, str]]:
    blocks: list[tuple[str, list[str]]] = []
    title = ""
    lines: list[str] = []

    def save() -> None:
        statement = "\n".join(lines).strip().rstrip(";").strip()
        if title and statement:
            blocks.append((title, statement))

    for line in sql_text.splitlines():
        if line.startswith("-- Q"):
            save()
            title = line[2:].strip()
            lines = []
        elif line.startswith("--"):
            continue
        else:
            lines.append(line)
    save()
    return blocks


def format_value(value: object, header: str) -> str:
    if value is None:
        return ""
    if isinstance(value, float):
        if header.endswith("_pct"):
            return f"{value:.1f}"
        return f"{value:.2f}"
    return str(value)


def print_rows(cursor: sqlite3.Cursor) -> None:
    rows = cursor.fetchall()
    headers = [description[0] for description in cursor.description or []]
    if not headers:
        return

    string_rows = [[format_value(value, headers[index]) for index, value in enumerate(row)] for row in rows]
    widths = [
        max(len(header), *(len(row[index]) for row in string_rows)) if string_rows else len(header)
        for index, header in enumerate(headers)
    ]

    def format_row(values: list[str]) -> str:
        return " | ".join(value.ljust(widths[index]) for index, value in enumerate(values))

    print(format_row(headers))
    print("-+-".join("-" * width for width in widths))
    for row in string_rows:
        print(format_row(row))
    print(f"({len(rows)} row{'s' if len(rows) != 1 else ''})")


def main() -> None:
    if DB_PATH.exists():
        DB_PATH.unlink()

    connection = sqlite3.connect(DB_PATH)
    connection.execute("PRAGMA foreign_keys = ON")
    load_script(connection, "01_schema.sql")
    load_script(connection, "02_seed.sql")

    print("BrightCart sales analysis")
    print("Database:", DB_PATH.name)
    print()

    analysis = (SQL_DIR / "03_analysis.sql").read_text(encoding="utf-8")
    for title, statement in question_blocks(analysis):
        print(title)
        print_rows(connection.execute(statement))
        print()

    connection.close()


if __name__ == "__main__":
    main()
