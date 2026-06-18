#!/usr/bin/env python3
"""Milestone 2 host application for the Airport Management System."""

from __future__ import annotations

import argparse
import re
import shlex
import sys
from dataclasses import dataclass
from datetime import datetime
from typing import Any, Iterable

import pymysql


@dataclass
class DbConfig:
    host: str
    port: int
    user: str
    password: str
    database: str


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Airport Milestone 2 CLI host application"
    )
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=3306)
    parser.add_argument("--user", required=True)
    parser.add_argument("--password", default="")
    parser.add_argument("--database", default="Airline_Schema")
    return parser.parse_args()


def format_rows(rows: Iterable[dict[str, Any]]) -> str:
    rows = list(rows)
    if not rows:
        return "(no rows)"

    headers = list(rows[0].keys())
    widths = {h: len(h) for h in headers}
    for row in rows:
        for h in headers:
            widths[h] = max(widths[h], len("" if row[h] is None else str(row[h])))

    header_line = " | ".join(h.ljust(widths[h]) for h in headers)
    sep_line = "-+-".join("-" * widths[h] for h in headers)
    body = []
    for row in rows:
        body.append(
            " | ".join(
                ("" if row[h] is None else str(row[h])).ljust(widths[h]) for h in headers
            )
        )
    return "\n".join([header_line, sep_line, *body])


def call_proc(
    conn: pymysql.Connection, proc_name: str, args: list[Any]
) -> list[list[dict[str, Any]]]:
    with conn.cursor(pymysql.cursors.DictCursor) as cur:
        cur.callproc(proc_name, args)
        results: list[list[dict[str, Any]]] = []
        while True:
            rows = list(cur.fetchall())
            if rows:
                results.append(rows)
            if not cur.nextset():
                break
        return results


def normalize_flight_number(raw: str) -> int:
    # Accept inputs like 3478 or "AA3478".
    digits = "".join(ch for ch in raw if ch.isdigit())
    if not digits:
        raise ValueError("Flight number must contain digits (e.g., 3478 or AA3478).")
    return int(digits)


def parse_call(raw: str) -> tuple[str, list[str]]:
    text = raw.strip()
    if text.endswith(";"):
        text = text[:-1].strip()

    match = re.fullmatch(r"([A-Za-z_][A-Za-z0-9_]*)\((.*)\)", text)
    if not match:
        parts = shlex.split(text)
        if not parts:
            raise ValueError("Empty command.")
        return parts[0].lower(), parts[1:]

    cmd = match.group(1).lower()
    args_blob = match.group(2).strip()
    if not args_blob:
        return cmd, []

    lexer = shlex.shlex(args_blob, posix=True)
    lexer.whitespace = ","
    lexer.whitespace_split = True
    lexer.commenters = ""
    args = [token.strip() for token in lexer if token.strip()]
    return cmd, args


def print_help() -> None:
    help_text = """
Commands (function-style or space-separated both supported):
  trip("DFW","SFO");
  trip DFW SFO

  flight("AA1049");
  flight 1049

  utilization("2025-10-01","2025-12-31");
  utilization 2025-10-01 2025-12-31

  availability(1049,1,"2025-10-01");
  availability 1049 1 2025-10-01

  mytrips("Alice");
  mytrips 12

  help
  quit
"""
    print(help_text.strip())


def require_date(text: str) -> str:
    datetime.strptime(text, "%Y-%m-%d")
    return text


def main() -> int:
    args = parse_args()
    cfg = DbConfig(
        host=args.host,
        port=args.port,
        user=args.user,
        password=args.password,
        database=args.database,
    )

    try:
        conn = pymysql.connect(
            host=cfg.host,
            port=cfg.port,
            user=cfg.user,
            password=cfg.password,
            database=cfg.database,
            autocommit=True,
            cursorclass=pymysql.cursors.DictCursor,
        )
    except Exception as exc:  # pylint: disable=broad-except
        print(f"Database connection failed: {exc}", file=sys.stderr)
        return 1

    print("Connected. Type 'help' for commands, 'quit' to exit.")
    print("Examples: trip(\"DFW\",\"SFO\");  flight(\"AA1049\");")

    try:
        while True:
            try:
                raw = input("prompt> ").strip()
            except EOFError:
                print()
                break

            if not raw:
                continue
            if raw.lower() in {"quit", "exit"}:
                break
            if raw.lower() == "help":
                print_help()
                continue

            try:
                cmd, vals = parse_call(raw)
                if cmd == "trip":
                    if len(vals) != 2:
                        raise ValueError("trip requires exactly 2 args: from, to")
                    result_sets = call_proc(conn, "sp_trip", [vals[0], vals[1]])
                elif cmd == "flight":
                    if len(vals) != 1:
                        raise ValueError("flight requires exactly 1 arg: flight number")
                    result_sets = call_proc(
                        conn,
                        "sp_flight_by_number",
                        [normalize_flight_number(vals[0])],
                    )
                elif cmd in {"utilization", "aircraft_utilization"}:
                    if len(vals) != 2:
                        raise ValueError(
                            "utilization requires exactly 2 args: start_date, end_date"
                        )
                    result_sets = call_proc(
                        conn,
                        "sp_aircraft_utilization",
                        [require_date(vals[0]), require_date(vals[1])],
                    )
                elif cmd in {"availability", "seat_availability"}:
                    if len(vals) != 3:
                        raise ValueError(
                            "availability requires exactly 3 args: flight_no, leg_no, date"
                        )
                    result_sets = call_proc(
                        conn,
                        "sp_seat_availability",
                        [
                            normalize_flight_number(vals[0]),
                            int(vals[1]),
                            require_date(vals[2]),
                        ],
                    )
                elif cmd in {"mytrips", "passenger", "itinerary"}:
                    if len(vals) != 1:
                        raise ValueError("mytrips requires exactly 1 arg: name or id")
                    result_sets = call_proc(conn, "sp_passenger_itinerary", [vals[0]])
                else:
                    raise ValueError(f"Unknown command: {cmd}")

                if not result_sets:
                    print("(no rows)")
                    continue

                for idx, rs in enumerate(result_sets, start=1):
                    if len(result_sets) > 1:
                        print(f"\nResult set {idx}:")
                    print(format_rows(rs))
            except Exception as exc:  # pylint: disable=broad-except
                print(f"Error: {exc}")
    finally:
        conn.close()

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
