"""
Method 3: data import from CSV files.

This script writes the CSV files that are imported into PostgreSQL with COPY (see import_csv.sql):
  asset.csv (600), software_license.csv (500), license_install.csv (1500),
  support_ticket.csv (20000), ticket_update.csv (25000)

It relies on the ids created by Programing/generate_people_rooms.py:
  person ids 1-1500, IT technicians are staff ids 1001-1080, room ids 1-500.

Run:  python generate_csv.py
Uses a fixed random seed, so the output is the same every time.
"""
import csv
import random
from datetime import date, timedelta

random.seed(8299 + 1)
TODAY = date(2026, 11, 29)

def rnd_date(a, b):
    return a + timedelta(days=random.randint(0, max(0, (b - a).days)))

def add_years(d, years):
    try:
        return d.replace(year=d.year + years)
    except ValueError:            # 29 February
        return d.replace(year=d.year + years, day=28)

def write(name, header, rows):
    with open(name, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(header)
        w.writerows(rows)
    print(f"{name}: {len(rows)} rows")

# ---------- asset (600) ----------
MODELS = {
    1: [("Lenovo ThinkPad T14", 4200, "LEN"), ("Dell Latitude 5440", 4800, "DEL"), ("HP EliteBook 840", 5200, "HPE"), ("Apple MacBook Pro 14", 9500, "APL")],
    2: [("Dell OptiPlex 7010", 3900, "DOP"), ("HP ProDesk 400", 3200, "HPD"), ("Lenovo ThinkCentre M70", 3500, "LTC")],
    3: [("Dell PowerEdge R750", 28000, "DPE"), ("HPE ProLiant DL380", 31000, "HPL"), ("Lenovo ThinkSystem SR650", 26000, "LSR")],
    4: [("HP LaserJet Pro M404", 1400, "HLJ"), ("Epson EcoTank L6270", 1100, "EPS"), ("Canon imageRUNNER 2630", 6200, "CAN")],
    5: [("Epson EB-L530U", 7800, "EBP"), ("BenQ LH720", 5600, "BNQ"), ("Optoma ZH510", 6900, "OPT")],
    6: [("Cisco Catalyst 9200L", 15500, "CSC"), ("HPE Aruba 2930F", 9800, "ARB"), ("Ubiquiti UniFi Pro 48", 7200, "UBQ")],
    7: [("Dell P2423D", 1300, "DMN"), ("LG 27UP650", 1700, "LGM"), ("Samsung S27", 1250, "SAM")],
    8: [("Apple iPad 10th gen", 2100, "IPD"), ("Samsung Galaxy Tab S9", 3300, "SGT")],
}
asset_rows, assets = [], {}
used_serials = set()
type_weights = [30, 25, 5, 10, 6, 6, 14, 4]
for aid in range(1, 601):
    t = random.choices(range(1, 9), weights=type_weights)[0]
    model, price, code = random.choice(MODELS[t])
    while True:
        serial = f"{code}-{random.randint(10000, 99999)}-{random.choice('ABCDEFGH')}{random.randint(10, 99)}"
        if serial not in used_serials:
            used_serials.add(serial)
            break
    purchase = rnd_date(date(2018, 1, 1), date(2026, 10, 31))
    warranty = add_years(purchase, random.choice([1, 2, 3, 3, 4, 5])) if random.random() < 0.92 else ""
    status = random.choices([1, 2, 3, 4], weights=[75, 10, 8, 7])[0]
    room = random.randint(1, 500) if random.random() < 0.9 else ""
    price = round(price * random.uniform(0.9, 1.15), 2)
    assets[aid] = purchase
    asset_rows.append([aid, serial, model, t, status, room, purchase, warranty, price])
write("asset.csv", ["asset_id", "serial_number", "model", "type_id", "status_id", "room_id",
                    "purchase_date", "warranty_end_date", "price"], asset_rows)

# ---------- software_license (500) ----------
PRODUCTS = [("Windows 11 Education", "Microsoft"), ("Microsoft 365 Apps", "Microsoft"), ("Adobe Creative Cloud", "Adobe"),
            ("MATLAB", "MathWorks"), ("SPSS Statistics", "IBM"), ("AutoCAD", "Autodesk"), ("Zoom Education", "Zoom"),
            ("Visual Studio Enterprise", "Microsoft"), ("JetBrains All Products", "JetBrains"), ("Mathematica", "Wolfram"),
            ("SolidWorks", "Dassault"), ("Matlab Simulink", "MathWorks"), ("Tableau Desktop", "Salesforce"),
            ("Kaspersky Endpoint Security", "Kaspersky"), ("VMware Workstation", "Broadcom"), ("Oracle Database", "Oracle"),
            ("Ansys", "Ansys"), ("LabVIEW", "NI"), ("Office Professional", "Microsoft"), ("Windows Server", "Microsoft")]
EDITIONS = ["Campus", "Lab", "Department", "Faculty", "Student", "Annual"]
lic_rows, lics = [], {}
used_keys = set()
for lid in range(1, 501):
    product, vendor = random.choice(PRODUCTS)
    name = f"{product} - {random.choice(EDITIONS)} {lid}"
    while True:
        key = "-".join("".join(random.choices("ABCDEFGHJKLMNPQRSTUVWXYZ23456789", k=5)) for _ in range(4))
        if key not in used_keys:
            used_keys.add(key)
            break
    purchase = rnd_date(date(2022, 1, 1), date(2026, 10, 31))
    expiry = add_years(purchase, random.choice([1, 2, 3])) + timedelta(days=random.randint(0, 200))
    seats = random.choice([5, 10, 20, 30, 50, 100, 200, 500])
    lics[lid] = (purchase, expiry)
    lic_rows.append([lid, name, vendor, key, purchase, expiry, seats])
write("software_license.csv", ["license_id", "product_name", "vendor", "license_key",
                               "purchase_date", "expiry_date", "seats"], lic_rows)

# ---------- license_install (1500 unique pairs) ----------
pairs, inst_rows = set(), []
while len(inst_rows) < 1500:
    a, l = random.randint(1, 600), random.randint(1, 500)
    if (a, l) in pairs:
        continue
    start = max(assets[a], lics[l][0])
    end = min(TODAY, lics[l][1])
    if start > end:
        continue
    pairs.add((a, l))
    inst_rows.append([a, l, rnd_date(start, end)])
write("license_install.csv", ["asset_id", "license_id", "install_date"], inst_rows)

# ---------- support_ticket (20000) ----------
ISSUES = [
    ("Cannot connect to Wi-Fi", "The device cannot connect to the campus Wi-Fi network. The connection drops after a few seconds."),
    ("Printer is not working", "The printer shows an error and does not print. Restarting it did not help."),
    ("Computer is very slow", "The computer takes several minutes to start and programs freeze during use."),
    ("Projector shows no image", "The projector turns on but there is no image in the classroom before the lecture."),
    ("Software installation request", "Please install the required software for the course on this device."),
    ("Account locked", "The account is locked after several failed sign-in attempts and the password reset email does not arrive."),
    ("No access to the course website", "Cannot sign in to the learning platform, an error message appears after the login."),
    ("Screen is flickering", "The monitor flickers and sometimes turns black for a few seconds."),
    ("Network cable is not working", "There is no network connection through the wall socket in the room."),
    ("Email problem", "Cannot send or receive email, the mail client keeps asking for the password."),
    ("Broken keyboard", "Several keys on the keyboard do not respond."),
    ("License expired", "The software shows that its license has expired and asks to activate it."),
    ("Request for a new device", "A new device is needed for a new employee, please prepare and deliver it."),
    ("Audio does not work", "No sound comes from the speakers or the headset in the classroom."),
    ("VPN connection fails", "The VPN client cannot connect from outside the campus."),
]
ticket_rows, tickets = [], {}
for tid in range(1, 20001):
    title, desc = random.choice(ISSUES)
    opened = rnd_date(date(2024, 1, 1), date(2026, 11, 28))
    closed_flag = random.random() < 0.62
    if closed_flag:
        closed = min(TODAY, opened + timedelta(days=random.randint(0, 30)))
        status = 4
    else:
        closed = ""
        status = random.choice([1, 2, 3])
    priority = random.choices([1, 2, 3, 4], weights=[30, 40, 22, 8])[0]
    requester = random.randint(1, 1500)
    assigned = random.randint(1001, 1080) if (status != 1 and random.random() < 0.97) or random.random() < 0.3 else ""
    asset = random.randint(1, 600) if random.random() < 0.7 else ""
    tickets[tid] = (opened, closed or TODAY, assigned, requester)
    ticket_rows.append([tid, title, desc, opened, closed, priority, status, requester, assigned, asset])
write("support_ticket.csv", ["ticket_id", "title", "description", "opened_date", "closed_date",
                             "priority_id", "status_id", "requester_id", "assigned_to", "asset_id"], ticket_rows)

# ---------- ticket_update (25000) ----------
NOTES = ["Ticket received and being reviewed.", "Contacted the requester for more details.",
         "Technician scheduled a visit.", "Issue reproduced, working on a fix.",
         "Waiting for a spare part.", "Replaced the faulty component.",
         "Settings were updated remotely.", "Requester confirmed that the issue is solved.",
         "Escalated to the infrastructure team.", "Software was reinstalled.",
         "Device was moved to the workshop.", "Follow-up call made, no answer."]
counts = {t: 1 for t in range(1, 20001)}
for _ in range(5000):
    counts[random.randint(1, 20000)] += 1
upd_rows = []
for tid in range(1, 20001):
    opened, last, assigned, requester = tickets[tid]
    dates = sorted(rnd_date(opened, last) for _ in range(counts[tid]))
    for n, d in enumerate(dates, start=1):
        author = assigned if (assigned != "" and random.random() < 0.8) else requester
        upd_rows.append([tid, n, d, author, random.choice(NOTES)])
write("ticket_update.csv", ["ticket_id", "update_no", "update_date", "author_id", "note"], upd_rows)
