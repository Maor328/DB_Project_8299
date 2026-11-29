"""Builds ERD_full.erdplus (ERDPlus import file) for the IT support system.
Run: python generate_erd.py   then import ERD_full.erdplus in ERDPlus (Diagrams -> Import)."""
import json, math, uuid, sys

SWAP = len(sys.argv) > 1 and sys.argv[1] == "swap"   # flips where cardinalities are stored
nodes, edges = [], []
ids = {}
uid = lambda: str(uuid.uuid4())

def add_attrs(parent_id, names):
    n = len(names)
    rx, ry = 240, 140
    for i, (name, types) in enumerate(names):
        a = -math.pi / 2 + 2 * math.pi * i / n
        aid = uid()
        nodes.append({"id": aid, "parentId": parent_id, "type": "Attribute",
                      "position": {"x": round(rx * math.cos(a)), "y": round(ry * math.sin(a))},
                      "data": {"label": name, "types": {t: True for t in types}, "isSelected": False, "isConnectable": False},
                      "measured": {"width": 100, "height": 50}})
        edges.append({"id": uid(), "type": "Attribute", "source": parent_id, "target": aid})

def entity(key, label, x, y, attrs, etype="Regular"):
    eid = uid(); ids[key] = eid
    nodes.append({"id": eid, "type": "Entity", "position": {"x": x, "y": y},
                  "data": {"label": label, "type": etype, "isConnectable": False, "isSelected": False},
                  "measured": {"width": 100, "height": 50}})
    add_attrs(eid, attrs)
    return eid

def subtype(parent_key, key, label, dx, dy, attrs):
    pid = ids[parent_key]; sid = uid(); ids[key] = sid
    data = {"label": label, "isConnectable": False, "type": "Regular", "parentId": pid, "isSelected": False}
    nodes.append({"id": sid, "type": "Entity", "position": {"x": dx, "y": dy}, "parentId": pid,
                  "data": dict(data), "measured": {"width": 100, "height": 50}})
    edges.append({"id": f"{pid}->{sid}", "type": "Supertype", "source": pid, "target": sid, "data": dict(data)})
    add_attrs(sid, attrs)

def rel(label, a, b, ca, cb, x, y, attrs=()):
    rid = uid(); A, B = ids[a], ids[b]
    d = lambda c: {"minCardinality": c[0], "maxCardinality": c[1]}
    sa, sb = (cb, ca) if SWAP else (ca, cb)
    nodes.append({"id": rid, "type": "Relationship", "position": {"x": x, "y": y},
                  "data": {"label": label, "sourceEntityDetails": {"id": A, **d(sa)},
                           "targetEntityDetails": {"id": B, **d(sb)}, "isSelected": False, "isConnectable": True},
                  "measured": {"width": 100, "height": 50}})
    for eid, c in ((A, sa), (B, sb)):
        edges.append({"id": f"{rid}->{eid};{A}->{B}", "type": "Relationship", "source": rid, "target": eid,
                      "data": {"id": f"{rid}->{eid}", **d(c)}})
    add_attrs(rid, [(n, []) for n in attrs]) if attrs else None

U, O = ["Unique"], ["Optional"]
M0N, M1, O1, O0N = ("Optional", "Many"), ("Mandatory", "One"), ("Optional", "One"), ("Optional", "Many")

entity("person", "person", 0, 560, [("person_id", U), ("national_id", []), ("full_name", []), ("email", []), ("phone", O), ("birth_date", [])], "Supertype")
subtype("person", "student", "student", -380, 400, [("enrollment_date", []), ("study_track", []), ("year_of_study", [])])
subtype("person", "staff", "staff", 380, 400, [("staff_type", []), ("hire_date", []), ("is_it_technician", [])])
entity("ticket", "support_ticket", 1520, 560, [("ticket_id", U), ("title", []), ("description", []), ("opened_date", []), ("closed_date", O)])
entity("priority", "ticket_priority", 1140, 80, [("priority_id", U), ("priority_name", [])])
entity("tstatus", "ticket_status", 1900, 80, [("status_id", U), ("status_name", [])])
entity("update", "ticket_update", 1520, 1120, [("update_no", U), ("update_date", []), ("note", [])], "Weak")
entity("asset", "asset", 2660, 560, [("asset_id", U), ("serial_number", []), ("model", []), ("purchase_date", []), ("warranty_end_date", O), ("price", [])])
entity("atype", "asset_type", 2280, 80, [("type_id", U), ("type_name", [])])
entity("astatus", "asset_status", 3040, 80, [("status_id", U), ("status_name", [])])
entity("room", "room", 3420, 560, [("room_id", U), ("building", []), ("room_number", []), ("floor", []), ("capacity", [])])
entity("license", "software_license", 3040, 1120, [("license_id", U), ("product_name", []), ("vendor", []), ("license_key", []), ("purchase_date", []), ("expiry_date", []), ("seats", [])])

# person/staff absolute positions for diamonds: staff at (380, 960)
rel("requests", "person", "ticket", O0N, M1, 710, 560)
rel("handles", "staff", "ticket", O0N, O1, 900, 735)
rel("writes", "person", "update", O0N, M1, 710, 850)
rel("has", "ticket", "update", O0N, M1, 1470, 860)
rel("ranks", "priority", "ticket", O0N, M1, 1320, 300)
rel("tracks", "tstatus", "ticket", O0N, M1, 1710, 300)
rel("relates to", "asset", "ticket", O0N, O1, 2040, 560)
rel("classifies", "atype", "asset", O0N, M1, 2420, 300)
rel("describes", "astatus", "asset", O0N, M1, 2850, 300)
rel("holds", "room", "asset", O0N, O1, 3030, 560)
rel("installed on", "asset", "license", O0N, O0N, 2800, 860, ["install_date"])

out = {"diagramType": 1,
       "data": {"nodes": nodes, "edges": edges, "viewport": {"x": 100, "y": 100, "zoom": 0.2}},
       "name": "ERD_full" + ("_swap" if SWAP else ""),
       "folder": {"name": "Diagrams", "folderType": 1, "depth": 0, "id": 506482}}
fn = "ERD_full_swap.erdplus" if SWAP else "ERD_full.erdplus"
json.dump(out, open(fn, "w"), indent=1)
print(fn, len(nodes), "nodes", len(edges), "edges")
