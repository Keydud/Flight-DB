#!/usr/bin/env python3
"""Flask backend for the Airport Management System GUI."""

from flask import Flask, render_template, request, jsonify
import pymysql
import pymysql.cursors
from datetime import timedelta

app = Flask(__name__)

DB_CONFIG = dict(
    host="127.0.0.1",
    port=3306,
    user="ryan",
    password="0911",
    database="Airline_Schema",
    cursorclass=pymysql.cursors.DictCursor,
)


def json_time_fix(obj):
    if isinstance(obj, timedelta):
        return str(obj)
    if isinstance(obj, dict):
        return {k: json_time_fix(v) for k, v in obj.items()}
    if isinstance(obj, list):
        return [json_time_fix(v) for v in obj]
    return obj


def get_conn(autocommit=True):
    return pymysql.connect(**DB_CONFIG, autocommit=autocommit)


def call_proc(conn, proc_name, args):
    """Return list of result-sets (each a list of dicts) from a stored procedure."""
    result_sets = []
    with conn.cursor() as cur:
        cur.callproc(proc_name, args)
        while True:
            rows = cur.fetchall()
            if rows:
                result_sets.append(rows)
            if not cur.nextset():
                break
    return result_sets


# Routs for flights


@app.route("/")
def index():
    return render_template("index.html")


@app.route("/api/trip", methods=["POST"])
def api_trip():
    data = request.json
    origin = (data.get("origin") or "").strip().upper()
    dest = (data.get("dest") or "").strip().upper()
    if not origin or not dest:
        return jsonify(error="Origin and destination are required."), 400
    try:
        conn = get_conn()
        rs = call_proc(conn, "sp_trip", [origin, dest])
        conn.close()
        return jsonify(result_sets=json_time_fix(rs))
    except Exception as e:
        return jsonify(error=str(e)), 500


@app.route("/api/flight", methods=["POST"])
def api_flight():
    data = request.json
    raw = data.get("flight_number", "")
    digits = "".join(ch for ch in raw if ch.isdigit())
    date = (data.get("date") or "").strip()
    if not digits:
        return jsonify(error="Flight number must contain digits."), 400
    if not date:
        return jsonify(error="Date is required."), 400
    try:
        conn = get_conn()
        rs = call_proc(conn, "sp_flight_by_number", [int(digits), date])
        conn.close()
        return jsonify(result_sets=json_time_fix(rs))
    except Exception as e:
        return jsonify(error=str(e)), 500


@app.route("/api/utilization", methods=["POST"])
def api_utilization():
    data = request.json
    start = (data.get("start_date") or "").strip()
    end = (data.get("end_date") or "").strip()
    if not start or not end:
        return jsonify(error="Start and end dates are required."), 400
    try:
        conn = get_conn()
        rs = call_proc(conn, "sp_aircraft_utilization", [start, end])
        conn.close()
        return jsonify(result_sets=json_time_fix(rs))
    except Exception as e:
        return jsonify(error=str(e)), 500


@app.route("/api/availability", methods=["POST"])
def api_availability():
    data = request.json
    raw = data.get("flight_number", "")
    digits = "".join(ch for ch in raw if ch.isdigit())
    leg = data.get("leg_number", "")
    date = (data.get("date") or "").strip()
    if not digits or not leg or not date:
        return jsonify(error="Flight number, leg number, and date are required."), 400
    try:
        conn = get_conn()
        rs = call_proc(conn, "sp_seat_availability", [int(digits), int(leg), date])
        conn.close()
        return jsonify(result_sets=json_time_fix(rs))
    except Exception as e:
        return jsonify(error=str(e)), 500


@app.route("/api/book", methods=["POST"])
def api_book():
    data = request.json
    customer_name = (data.get("customer_name") or "").strip()
    phone = (data.get("phone") or "").strip()
    raw_flight = data.get("flight_number") or ""
    leg_no = data.get("leg_number") or ""
    date = (data.get("date") or "").strip()
    seat_no = (data.get("seat_number") or "").strip()
    digits = "".join(ch for ch in raw_flight if ch.isdigit())

    if not all([customer_name, phone, digits, leg_no, date, seat_no]):
        return jsonify(error="All fields are required."), 400

    try:
        conn = get_conn(autocommit=False)
        with conn.cursor() as cur:
            cur.execute("SELECT Customer_ID FROM Customer WHERE Cphone = %s", (phone,))
            customer = cur.fetchone()
            if customer:
                customer_id = customer["Customer_ID"]
            else:
                cur.execute(
                    "INSERT INTO Customer(Customer_name, Cphone) VALUES(%s, %s)",
                    (customer_name, phone),
                )
                customer_id = cur.lastrowid

            cur.execute(
                "INSERT INTO Reservation(Customer_ID) VALUES(%s)", (customer_id,)
            )
            reservation_id = cur.lastrowid

            cur.execute(
                """INSERT INTO Reservation_Leg
                   (Reservation_ID, Instance_Date, Number, Leg_no, Seat_no)
                   VALUES (%s, %s, %s, %s, %s)""",
                (reservation_id, date, int(digits), int(leg_no), seat_no),
            )
        conn.commit()
        conn.close()
        return jsonify(
            message=f"Seat {seat_no} booked successfully! Reservation ID: {reservation_id}"
        )
    except Exception as e:
        try:
            conn.rollback()
            conn.close()
        except Exception:
            pass
        return jsonify(error=str(e)), 500


@app.route("/api/itinerary", methods=["POST"])
def api_itinerary():
    data = request.json
    lookup = (data.get("lookup") or "").strip()
    if not lookup:
        return jsonify(error="Customer name or ID is required."), 400
    try:
        conn = get_conn()
        rs = call_proc(conn, "sp_passenger_itinerary", [lookup])
        conn.close()
        return jsonify(result_sets=json_time_fix(rs))
    except Exception as e:
        return jsonify(error=str(e)), 500


if __name__ == "__main__":
    app.run(debug=True, port=5000)
