"""Generate realistic mock SevenRooms API reservation data.

Models the SevenRooms API v2_4 `GET /2_4/reservations/export` payload and
writes both raw JSONL (for Snowflake VARIANT / staging ingestion) and flat CSV.
"""

from __future__ import annotations

import csv
import json
import random
import string
import uuid
from datetime import date, datetime, time, timedelta, timezone
from pathlib import Path

SEED = 42
END_DATE = date(2026, 12, 9)
NUM_DAYS = 28  # Last 4 weeks: 2026-11-12 through 2026-12-09
TARGET_RECORDS = 3500

VENUE_GROUP_ID = "ahNzfnNldmVucm9vbXMtc2VjdXJlciILEg9uaWdodGxvb3BfVmVudWUiC3ZlbnVlX2dyb3VwDA"

VENUES = [
    {
        "venue_id": "sr_venue_001",
        "venue_name": "Harbor & Hearth - Downtown",
        "weight": 0.30,
        "avg_check_per_guest": 78.0,
        "seating_areas": [
            ("sa_001_mdr", "Main Dining Room", 0.55),
            ("sa_001_bar", "Bar / Lounge", 0.25),
            ("sa_001_patio", "Heated Patio", 0.12),
            ("sa_001_pdr", "Private Dining", 0.08),
        ],
    },
    {
        "venue_id": "sr_venue_002",
        "venue_name": "Harbor & Hearth - Waterfront",
        "weight": 0.28,
        "avg_check_per_guest": 92.0,
        "seating_areas": [
            ("sa_002_mdr", "Main Dining Room", 0.50),
            ("sa_002_patio", "Waterfront Terrace", 0.22),
            ("sa_002_bar", "Oyster Bar", 0.20),
            ("sa_002_chef", "Chef's Counter", 0.08),
        ],
    },
    {
        "venue_id": "sr_venue_003",
        "venue_name": "Harbor & Hearth - Midtown",
        "weight": 0.24,
        "avg_check_per_guest": 68.0,
        "seating_areas": [
            ("sa_003_mdr", "Main Dining Room", 0.60),
            ("sa_003_bar", "Bar / Lounge", 0.30),
            ("sa_003_pdr", "Private Dining", 0.10),
        ],
    },
    {
        "venue_id": "sr_venue_004",
        "venue_name": "Harbor & Hearth - Westside",
        "weight": 0.18,
        "avg_check_per_guest": 62.0,
        "seating_areas": [
            ("sa_004_mdr", "Main Dining Room", 0.65),
            ("sa_004_patio", "Garden Patio", 0.20),
            ("sa_004_bar", "Bar / Lounge", 0.15),
        ],
    },
]

FIRST_NAMES = [
    "Olivia", "Liam", "Emma", "Noah", "Ava", "Elijah", "Sophia", "Lucas",
    "Mia", "Mason", "Amelia", "Ethan", "Harper", "Logan", "Evelyn", "James",
    "Abigail", "Benjamin", "Emily", "Henry", "Ella", "Sebastian", "Chloe",
    "Jack", "Camila", "Owen", "Aria", "Daniel", "Scarlett", "Mateo", "Nora",
    "Leo", "Grace", "Julian", "Hannah", "Ezra", "Maya", "Wyatt", "Zoe",
    "Caleb", "Priya", "Devon", "Sienna", "Marcus", "Tessa", "Kieran", "Naomi",
]

LAST_NAMES = [
    "Smith", "Johnson", "Williams", "Brown", "Jones", "Garcia", "Miller",
    "Davis", "Rodriguez", "Martinez", "Hernandez", "Lopez", "Gonzalez",
    "Wilson", "Anderson", "Thomas", "Taylor", "Moore", "Jackson", "Martin",
    "Lee", "Perez", "Thompson", "White", "Harris", "Sanchez", "Clark",
    "Ramirez", "Lewis", "Robinson", "Walker", "Young", "Allen", "King",
    "Wright", "Scott", "Torres", "Nguyen", "Hill", "Flores", "Green", "Patel",
    "Kim", "Chen", "Singh", "Kowalski", "O'Connor", "Bouchard",
]

BOOKING_CHANNELS = [
    ("SevenRooms Widget", 0.38),
    ("Google Reserve", 0.22),
    ("Host Stand", 0.14),
    ("Phone", 0.11),
    ("Walk-In", 0.08),
    ("Instagram", 0.04),
    ("Concierge", 0.03),
]

TAGS_POOL = [
    ("Birthday", 0.18),
    ("Anniversary", 0.12),
    ("Gluten-Free", 0.14),
    ("Nut Allergy", 0.07),
    ("Vegetarian", 0.12),
    ("Window Seat", 0.11),
    ("High Chair", 0.06),
    ("Business Dinner", 0.10),
    ("First Time", 0.10),
]

NOTES_POOL = [
    "Celebrating birthday, complimentary dessert if possible.",
    "Prefers quiet booth away from kitchen.",
    "One guest has a shellfish allergy.",
    "Celebrating 10th anniversary.",
    "Requesting patio heater if chilly.",
    "Business dinner - separate checks requested.",
    "Arriving 10 mins early for drinks at the bar.",
    "Vegetarian tasting menu inquiry.",
    "Regular guest - prefers sparkling water.",
    "Needs accessible seating.",
]

# Day-of-week volume multipliers (Mon=0 .. Sun=6)
DOW_WEIGHTS = {
    0: 0.65,  # Mon
    1: 0.72,  # Tue
    2: 0.85,  # Wed
    3: 0.98,  # Thu
    4: 1.45,  # Fri
    5: 1.60,  # Sat
    6: 1.15,  # Sun
}


def weighted_choice(rng: random.Random, items: list[tuple], weight_idx: int = -1):
    weights = [item[weight_idx] for item in items]
    return rng.choices(items, weights=weights, k=1)[0]


def make_reference_code(rng: random.Random) -> str:
    chars = string.ascii_uppercase + string.digits
    return "SR-" + "".join(rng.choices(chars, k=6))


def build_guest_pool(rng: random.Random, size: int = 1600) -> list[dict]:
    guests = []
    for i in range(size):
        first = rng.choice(FIRST_NAMES)
        last = rng.choice(LAST_NAMES)
        domain = rng.choice(["gmail.com", "icloud.com", "outlook.com", "yahoo.com", "company.io"])
        email = f"{first.lower()}.{last.lower()}{rng.randint(1, 999)}@{domain}" if rng.random() < 0.88 else None
        area = rng.choice(["212", "415", "310", "604", "416", "312", "206", "617"])
        phone = f"+1{area}{rng.randint(200, 999)}{rng.randint(1000, 9999)}" if rng.random() < 0.94 else None
        guests.append(
            {
                "client_id": f"sr_cli_{i + 1:05d}",
                "first_name": first,
                "last_name": last,
                "email": email,
                "phone_number": phone,
                "is_vip": rng.random() < 0.08,
            }
        )
    return guests


def pick_shift_and_time(rng: random.Random, res_date: date) -> tuple[str, str, time]:
    is_weekend = res_date.weekday() >= 5
    if is_weekend:
        shift = rng.choices(["BRUNCH", "DINNER", "LATE_NIGHT"], weights=[0.30, 0.62, 0.08], k=1)[0]
    else:
        shift = rng.choices(["LUNCH", "DINNER", "LATE_NIGHT"], weights=[0.26, 0.68, 0.06], k=1)[0]

    if shift == "BRUNCH":
        hour = rng.choices([10, 11, 12, 13], weights=[0.18, 0.34, 0.32, 0.16], k=1)[0]
        shift_id = "shift_brunch_01"
    elif shift == "LUNCH":
        hour = rng.choices([11, 12, 13, 14], weights=[0.15, 0.45, 0.30, 0.10], k=1)[0]
        shift_id = "shift_lunch_01"
    elif shift == "DINNER":
        hour = rng.choices([17, 18, 19, 20, 21], weights=[0.14, 0.26, 0.32, 0.20, 0.08], k=1)[0]
        shift_id = "shift_dinner_01"
    else:
        hour = rng.choices([21, 22], weights=[0.55, 0.45], k=1)[0]
        shift_id = "shift_latenight_01"

    minute = rng.choice([0, 15, 30, 45])
    return shift, shift_id, time(hour, minute)


def generate_reservations() -> list[dict]:
    rng = random.Random(SEED)
    guests = build_guest_pool(rng, size=1600)
    guest_weights = [1.0 / ((i + 5) ** 0.65) for i in range(len(guests))]

    start_date = END_DATE - timedelta(days=NUM_DAYS - 1)
    dates = [start_date + timedelta(days=d) for d in range(NUM_DAYS)]
    date_weights = [DOW_WEIGHTS[d.weekday()] for d in dates]
    total_w = sum(date_weights)
    daily_counts = [max(1, round(TARGET_RECORDS * w / total_w)) for w in date_weights]

    records: list[dict] = []
    venue_weights = [v["weight"] for v in VENUES]

    for res_date, count in zip(dates, daily_counts):
        for _ in range(count):
            venue = rng.choices(VENUES, weights=venue_weights, k=1)[0]
            seating_area_id, seating_area_name, _ = weighted_choice(rng, venue["seating_areas"])
            guest = rng.choices(guests, weights=guest_weights, k=1)[0]
            shift_cat, shift_id, arr_t = pick_shift_and_time(rng, res_date)

            channel, _ = weighted_choice(rng, BOOKING_CHANNELS)
            reservation_type = "WALK_IN" if channel == "Walk-In" else "RESERVATION"

            party_size = rng.choices(
                [1, 2, 3, 4, 5, 6, 7, 8, 10],
                weights=[0.05, 0.42, 0.14, 0.22, 0.06, 0.06, 0.02, 0.02, 0.01],
                k=1,
            )[0]
            duration = 75 if party_size <= 2 and shift_cat == "LUNCH" else (
                90 if party_size <= 2 else (120 if party_size <= 5 else 150)
            )

            arrival_dt = datetime.combine(res_date, arr_t, tzinfo=timezone.utc)

            if reservation_type == "WALK_IN":
                created_dt = arrival_dt - timedelta(minutes=rng.randint(1, 15))
            else:
                lead_hours = rng.choices(
                    [rng.randint(1, 12), rng.randint(13, 72), rng.randint(73, 240), rng.randint(241, 600)],
                    weights=[0.20, 0.35, 0.30, 0.15],
                    k=1,
                )[0]
                created_dt = arrival_dt - timedelta(hours=lead_hours)

            if res_date == END_DATE and arr_t.hour >= 19:
                status = rng.choices(["BOOKED", "SEATED", "CANCELED"], weights=[0.55, 0.35, 0.10], k=1)[0]
            elif reservation_type == "WALK_IN":
                status = "COMPLETE"
            else:
                status = rng.choices(
                    ["COMPLETE", "CANCELED", "NO_SHOW"],
                    weights=[0.85, 0.11, 0.04],
                    k=1,
                )[0]

            status_simple_map = {
                "COMPLETE": "Complete",
                "BOOKED": "Booked",
                "SEATED": "Seated",
                "CANCELED": "Canceled",
                "NO_SHOW": "No Show",
            }

            seated_dt = None
            left_dt = None
            deleted_dt = None
            table_numbers: list[str] = []
            total_net = None
            total_tip = None
            total_payment = None
            pos_ticket_id = None
            rating = None

            if status in ("COMPLETE", "SEATED"):
                seat_offset = rng.randint(-5, 18)
                seated_dt = arrival_dt + timedelta(minutes=seat_offset)
                num_tables = 1 if party_size <= 4 else (2 if party_size <= 8 else 3)
                base_tbl = rng.randint(1, 45)
                table_numbers = [str(base_tbl + t) for t in range(num_tables)]

            if status == "COMPLETE":
                actual_dur = max(35, duration + rng.randint(-20, 35))
                left_dt = seated_dt + timedelta(minutes=actual_dur)
                shift_mult = {"LUNCH": 0.65, "BRUNCH": 0.72, "DINNER": 1.0, "LATE_NIGHT": 0.58}[shift_cat]
                vip_mult = 1.25 if guest["is_vip"] else 1.0
                per_guest = venue["avg_check_per_guest"] * shift_mult * vip_mult * rng.uniform(0.70, 1.40)
                total_net = round(per_guest * party_size, 2)
                tip_pct = rng.uniform(0.15, 0.25)
                total_tip = round(total_net * tip_pct, 2)
                tax = round(total_net * 0.085, 2)
                total_payment = round(total_net + tax + total_tip, 2)
                pos_ticket_id = f"chk_{rng.randint(100000, 999999)}"
                if rng.random() < 0.22:
                    rating = rng.choices([1, 2, 3, 4, 5], weights=[0.02, 0.03, 0.08, 0.27, 0.60], k=1)[0]
                updated_dt = left_dt + timedelta(minutes=rng.randint(1, 10))
            elif status == "CANCELED":
                cancel_before = rng.randint(1, max(2, int((arrival_dt - created_dt).total_seconds() // 3600)))
                deleted_dt = max(created_dt + timedelta(minutes=5), arrival_dt - timedelta(hours=cancel_before))
                updated_dt = deleted_dt
            elif status == "NO_SHOW":
                updated_dt = arrival_dt + timedelta(minutes=rng.randint(20, 45))
            elif status == "SEATED":
                updated_dt = seated_dt
            else:
                updated_dt = created_dt

            tags: list[str] = []
            if guest["is_vip"]:
                tags.append("VIP")
            if rng.random() < 0.25:
                tag_name, _ = weighted_choice(rng, TAGS_POOL)
                if tag_name not in tags:
                    tags.append(tag_name)
            notes = rng.choice(NOTES_POOL) if rng.random() < 0.16 else None
            min_price = float(party_size * 50) if seating_area_name == "Private Dining" else None

            records.append(
                {
                    "id": f"sr_res_{uuid.UUID(int=rng.getrandbits(128)).hex[:16]}",
                    "reference_code": make_reference_code(rng),
                    "venue_id": venue["venue_id"],
                    "venue_name": venue["venue_name"],
                    "venue_group_id": VENUE_GROUP_ID,
                    "venue_seating_area_id": seating_area_id,
                    "venue_seating_area_name": seating_area_name,
                    "client_id": guest["client_id"],
                    "first_name": guest["first_name"],
                    "last_name": guest["last_name"],
                    "email": guest["email"],
                    "phone_number": guest["phone_number"],
                    "date": res_date.isoformat(),
                    "arrival_time": arr_t.strftime("%H:%M:%S"),
                    "duration": duration,
                    "max_guests": party_size,
                    "seated_time": seated_dt.isoformat() if seated_dt else None,
                    "left_time": left_dt.isoformat() if left_dt else None,
                    "status": status,
                    "status_simple": status_simple_map[status],
                    "shift_category": shift_cat,
                    "shift_persistent_id": shift_id,
                    "table_numbers": table_numbers,
                    "booked_by": channel,
                    "reservation_type": reservation_type,
                    "is_vip": guest["is_vip"],
                    "tags": tags,
                    "notes": notes,
                    "min_price": min_price,
                    "total_net_payment": total_net,
                    "total_tip": total_tip,
                    "total_payment": total_payment,
                    "pos_ticket_id": pos_ticket_id,
                    "rating": rating,
                    "created": created_dt.isoformat(),
                    "updated": updated_dt.isoformat(),
                    "deleted": deleted_dt.isoformat() if deleted_dt else None,
                }
            )

    records.sort(key=lambda r: (r["date"], r["arrival_time"], r["venue_id"]))
    return records


def main() -> None:
    out_dir = Path("data/raw")
    out_dir.mkdir(parents=True, exist_ok=True)

    records = generate_reservations()

    jsonl_path = out_dir / "sevenrooms_reservations.jsonl"
    with jsonl_path.open("w", encoding="utf-8") as f:
        for rec in records:
            f.write(json.dumps(rec) + "\n")

    csv_paths = [
        out_dir / "sevenrooms_reservations.csv",
        Path("seeds") / "sevenrooms_reservations.csv",
    ]
    fieldnames = list(records[0].keys())
    for csv_path in csv_paths:
        csv_path.parent.mkdir(parents=True, exist_ok=True)
        with csv_path.open("w", encoding="utf-8", newline="") as f:
            writer = csv.DictWriter(f, fieldnames=fieldnames)
            writer.writeheader()
            for rec in records:
                row = dict(rec)
                row["table_numbers"] = json.dumps(row["table_numbers"])
                row["tags"] = json.dumps(row["tags"])
                writer.writerow(row)

    print(f"Generated {len(records)} reservations ({records[0]['date']} to {records[-1]['date']})")
    print(f"  JSONL: {jsonl_path}")
    for csv_path in csv_paths:
        print(f"  CSV:   {csv_path}")


if __name__ == "__main__":
    main()
