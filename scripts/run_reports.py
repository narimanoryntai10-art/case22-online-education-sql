#!/usr/bin/env python3
"""
CASE 22: Online Education Platform — SQL Verification & Report Runner
Rebuilds SQLite database from schema + seed data, verifies integrity,
executes analytical reports, verifies business functions, and exports
Markdown results to reports/query_results.md.
"""

from __future__ import annotations

import re
import sqlite3
import sys
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parent.parent
SQL_DIR = ROOT_DIR / "sql"
DB_PATH = ROOT_DIR / "database" / "online_education.db"
RESULTS_MD = ROOT_DIR / "reports" / "query_results.md"

MANDATORY_TABLES = [
    "students",
    "instructors",
    "course_categories",
    "courses",
    "course_modules",
    "lessons",
    "enrollments",
    "lesson_progress",
    "quizzes",
    "quiz_questions",
    "quiz_attempts",
    "certificates",
    "payments",
    "reviews",
    "course_discounts",
]


def split_sql_statements(sql_text: str) -> list[str]:
    """Split a SQL script into individual complete statements."""
    statements: list[str] = []
    buffer: list[str] = []
    for line in sql_text.splitlines(keepends=True):
        buffer.append(line)
        candidate = "".join(buffer)
        if sqlite3.complete_statement(candidate):
            stripped = candidate.strip()
            if stripped:
                statements.append(stripped)
            buffer.clear()
    leftover = "".join(buffer).strip()
    if leftover:
        statements.append(leftover)
    return statements


def format_ascii_table(headers: list[str], rows: list[tuple]) -> str:
    """Render query output as a readable monospace table."""
    str_rows = [["" if v is None else str(v) for v in row] for row in rows]
    widths = [len(h) for h in headers]
    for row in str_rows:
        for idx, val in enumerate(row):
            widths[idx] = max(widths[idx], len(val))

    sep = "+-" + "-+-".join("-" * w for w in widths) + "-+"
    header_line = "| " + " | ".join(h.ljust(widths[i]) for i, h in enumerate(headers)) + " |"
    lines = [sep, header_line, sep]
    for row in str_rows:
        lines.append("| " + " | ".join(val.ljust(widths[i]) for i, val in enumerate(row)) + " |")
    lines.append(sep)
    return "\n".join(lines)


def format_markdown_table(headers: list[str], rows: list[tuple]) -> str:
    """Render query output as a GitHub-Flavored Markdown table."""
    header_line = "| " + " | ".join(headers) + " |"
    align_line = "| " + " | ".join("---" for _ in headers) + " |"
    body_lines = [
        "| " + " | ".join("" if v is None else str(v).replace("|", "\\|") for v in row) + " |"
        for row in rows
    ]
    return "\n".join([header_line, align_line, *body_lines])


def run_integrity_checks(conn: sqlite3.Connection, label: str) -> list[tuple[str, int]]:
    """Verify mandatory tables, foreign keys, lesson_progress alignment, and payment math."""
    cur = conn.cursor()

    existing_tables = {
        row[0]
        for row in cur.execute(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'"
        ).fetchall()
    }
    missing = [t for t in MANDATORY_TABLES if t not in existing_tables]
    if missing:
        raise AssertionError(f"[{label}] Missing mandatory tables: {missing}")

    table_counts: list[tuple[str, int]] = []
    for table in MANDATORY_TABLES:
        count = cur.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0]
        if count <= 0:
            raise AssertionError(f"[{label}] Table '{table}' has 0 rows")
        table_counts.append((table, count))

    fk_violations = cur.execute("PRAGMA foreign_key_check").fetchall()
    if fk_violations:
        raise AssertionError(f"[{label}] Foreign key violations found: {fk_violations}")

    cross_course_progress = cur.execute(
        """
        SELECT COUNT(*)
        FROM lesson_progress lp
        JOIN enrollments e ON e.enrollment_id = lp.enrollment_id
        JOIN lessons l ON l.lesson_id = lp.lesson_id
        JOIN course_modules cm ON cm.module_id = l.module_id
        WHERE e.course_id != cm.course_id
        """
    ).fetchone()[0]
    if cross_course_progress != 0:
        raise AssertionError(
            f"[{label}] Found {cross_course_progress} cross-course lesson_progress rows"
        )

    payment_mismatches = cur.execute(
        """
        SELECT COUNT(*)
        FROM payments
        WHERE ROUND(original_amount - discount_amount, 2) != ROUND(final_amount, 2)
        """
    ).fetchone()[0]
    if payment_mismatches != 0:
        raise AssertionError(
            f"[{label}] Found {payment_mismatches} payment arithmetic mismatches"
        )

    return table_counts


def parse_titled_reports(sql_text: str) -> list[tuple[str, str]]:
    """Parse `-- [REPORT: <title>]` sections from 04_analytical_reports.sql."""
    pattern = re.compile(r"^--\s*\[REPORT:\s*(.+?)\]\s*$", re.MULTILINE)
    matches = list(pattern.finditer(sql_text))
    reports: list[tuple[str, str]] = []
    for idx, match in enumerate(matches):
        title = match.group(1).strip()
        start = match.end()
        end = matches[idx + 1].start() if idx + 1 < len(matches) else len(sql_text)
        query = sql_text[start:end].strip()
        if query:
            reports.append((title, query))
    return reports


def main() -> int:
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    RESULTS_MD.parent.mkdir(parents=True, exist_ok=True)

    if DB_PATH.exists():
        DB_PATH.unlink()

    schema_sql = (SQL_DIR / "01_schema.sql").read_text(encoding="utf-8")
    seed_sql = (SQL_DIR / "02_seed_data.sql").read_text(encoding="utf-8")
    biz_sql = (SQL_DIR / "03_business_functions.sql").read_text(encoding="utf-8")
    reports_sql = (SQL_DIR / "04_analytical_reports.sql").read_text(encoding="utf-8")

    conn = sqlite3.connect(DB_PATH)
    try:
        conn.execute("PRAGMA foreign_keys = ON;")
        conn.executescript(schema_sql)
        conn.executescript(seed_sql)
        conn.execute("PRAGMA foreign_keys = ON;")

        table_counts = run_integrity_checks(conn, "Seeded DB")

        print("=== CASE 22: ONLINE EDUCATION PLATFORM ===")
        print(f"Database rebuilt: {DB_PATH}")
        print("\n--- 15 Mandatory Tables Row Counts ---")
        print(format_ascii_table(["table_name", "row_count"], table_counts))

        md_sections: list[str] = [
            "# Case 22 — SQL Есептер мен Тексеру Нәтижелері",
            "",
            "Бұл файл `scripts/run_reports.py` арқылы SQLite дерекқорында нақты орындалған сұраныстардың нәтижелерін қамтиды.",
            "",
            "## 1. 15 міндетті кестенің жазба саны және деректер бүтіндігі",
            "",
            "- `PRAGMA foreign_key_check`: **0 қате**",
            "- Курсаралық `lesson_progress` сәйкессіздігі: **0 қате**",
            "- Төлем арифметикасы (`original_amount - discount_amount = final_amount`): **0 қате**",
            "",
            format_markdown_table(["Кесте атауы", "Жазба саны"], table_counts),
            "",
            "## 2. Аналитикалық есептер нәтижелері",
            "",
        ]

        reports = parse_titled_reports(reports_sql)
        if not reports:
            raise RuntimeError("No titled reports found in sql/04_analytical_reports.sql")

        for title, query in reports:
            cur = conn.execute(query)
            headers = [desc[0] for desc in cur.description]
            rows = cur.fetchall()
            if not rows:
                raise AssertionError(f"Report '{title}' returned 0 rows")

            print(f"\n--- {title} ---")
            print(format_ascii_table(headers, rows))

            md_sections.append(f"### {title}")
            md_sections.append("")
            md_sections.append(format_markdown_table(headers, rows))
            md_sections.append("")

        # Verify 03_business_functions.sql against an in-memory copy of the seeded DB
        mem_conn = sqlite3.connect(":memory:")
        try:
            conn.backup(mem_conn)
            mem_conn.execute("PRAGMA foreign_keys = ON;")
            last_headers: list[str] = []
            last_rows: list[tuple] = []
            for stmt in split_sql_statements(biz_sql):
                cur = mem_conn.execute(stmt)
                if cur.description is not None:
                    last_headers = [desc[0] for desc in cur.description]
                    last_rows = cur.fetchall()

            biz_counts = run_integrity_checks(mem_conn, "Business Functions Test DB")
            if not last_rows:
                raise AssertionError("03_business_functions.sql verification SELECT returned 0 rows")

            print("\n--- Business Functions Workflow Verification (03_business_functions.sql) ---")
            print(format_ascii_table(last_headers, last_rows))
            print(f"Post-workflow integrity check passed ({len(biz_counts)} tables verified).")

            md_sections.extend(
                [
                    "## 3. Бизнес функцияларды транзакциялық тексеру (`03_business_functions.sql`)",
                    "",
                    "Барлық 5 бизнес функция (курс дайындау, видеосабақ қосу, төлем + жеңілдік, тест бағалау, сертификат беру) оқшауланған транзакцияда тексеріліп, `PRAGMA foreign_key_check` сәтті өтті:",
                    "",
                    format_markdown_table(last_headers, last_rows),
                    "",
                ]
            )
        finally:
            mem_conn.close()

        RESULTS_MD.write_text("\n".join(md_sections), encoding="utf-8")
        print(f"\nMarkdown results exported to: {RESULTS_MD}")
        return 0
    finally:
        conn.close()


if __name__ == "__main__":
    sys.exit(main())
