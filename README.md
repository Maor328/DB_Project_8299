# DB_Project_8299

## Cover
- **Submitted by:** Maor Drori
- **System:** College (Lev Academic Center, JCT)
- **Unit:** Information Systems (IT help desk and infrastructure)
- **Stage:** A, design, build, data population and backup

## Table of contents
1. [Introduction](#introduction)
2. [Screens](#screens)
3. [ERD and DSD](#erd-and-dsd)
4. [Data population](#data-population)
5. [Backup and restore](#backup-and-restore)

## Introduction
This unit manages the IT department of the college. It stores people (students and staff), rooms, IT equipment, support tickets with their updates, and software licenses with the equipment they are installed on.

Main functionality: opening and tracking support tickets, managing the equipment inventory and warranties, and tracking software licenses, their expiry dates and where they are installed.

The full description is in [Stage_A/specification.md](Stage_A/specification.md).

## Screens
Prototype built in Google AI Studio: https://ai.studio/apps/15d498a3-84aa-45a0-821b-640714ddc801

### 1. Tickets board
![Tickets board](Stage_A/screenshots/screen1_tickets_board.jpg)

### 2. Ticket details
![Ticket details](Stage_A/screenshots/screen2_ticket_details.jpg)

### 3. Asset inventory
![Asset inventory](Stage_A/screenshots/screen3_asset_inventory.jpg)

### 4. Software licenses
![Software licenses](Stage_A/screenshots/screen4_software_licenses.jpg)

## ERD and DSD

### ERD
The ERD is drawn in ERDPlus (`Stage_A/ERD_Stage_A.erdplus`, image below). It uses crow's foot notation. `person` is a supertype with the subtypes `student` and `staff` (inheritance), and `ticket_update` is a weak entity. Foreign keys are not drawn as attributes, because the relationships show them. `(O)` marks an optional attribute and an underlined name marks a key.

![ERD](Stage_A/screenshots/ERD.png)

The same model as a text diagram:

```mermaid
erDiagram
    PERSON ||--o| STUDENT : "is a"
    PERSON ||--o| STAFF : "is a"
    PERSON ||--o{ SUPPORT_TICKET : "requests"
    PERSON ||--o{ TICKET_UPDATE : "writes"
    STAFF ||--o{ SUPPORT_TICKET : "handles"
    ROOM ||--o{ ASSET : "holds"
    ASSET_TYPE ||--o{ ASSET : "classifies"
    ASSET_STATUS ||--o{ ASSET : "describes"
    ASSET ||--o{ SUPPORT_TICKET : "relates to"
    TICKET_PRIORITY ||--o{ SUPPORT_TICKET : "ranks"
    TICKET_STATUS ||--o{ SUPPORT_TICKET : "tracks"
    SUPPORT_TICKET ||--|{ TICKET_UPDATE : "has"
    ASSET ||--o{ LICENSE_INSTALL : "has"
    SOFTWARE_LICENSE ||--o{ LICENSE_INSTALL : "installed through"
```

### DSD (relational schema)
ERDPlus converted the ERD into this relational schema (image below). The ERDPlus files are `Stage_A/ERD_Stage_A.erdplus` (ERD) and `Stage_A/DSD_Stage_A.erdplus` (DSD); both can be opened with Import in ERDPlus.

![DSD](Stage_A/screenshots/DSD.png)

Two naming differences between the ERDPlus image and the database: ERDPlus names the two foreign keys of `support_ticket` that point to a person automatically (`person_id`), and in the database they are `requester_id` and `assigned_to`. In `ticket_update` the key is the pair (`ticket_id`, `update_no`), as in the list below.

Primary keys are underlined in ERDPlus; here they are marked PK. Foreign keys are marked FK.

- person(**person_id** PK, national_id, full_name, email, phone, birth_date)
- student(**person_id** PK FK person, enrollment_date, study_track, year_of_study)
- staff(**person_id** PK FK person, staff_type, hire_date, is_it_technician)
- room(**room_id** PK, building, room_number, floor, capacity)
- asset_type(**type_id** PK, type_name)
- asset_status(**status_id** PK, status_name)
- ticket_priority(**priority_id** PK, priority_name)
- ticket_status(**status_id** PK, status_name)
- asset(**asset_id** PK, serial_number, model, type_id FK, status_id FK, room_id FK, purchase_date, warranty_end_date, price)
- support_ticket(**ticket_id** PK, title, description, opened_date, closed_date, priority_id FK, status_id FK, requester_id FK person, assigned_to FK staff, asset_id FK)
- ticket_update(**ticket_id** PK FK support_ticket, **update_no** PK, update_date, author_id FK person, note)
- software_license(**license_id** PK, product_name, vendor, license_key, purchase_date, expiry_date, seats)
- license_install(**asset_id** PK FK asset, **license_id** PK FK software_license, install_date)

The full data dictionary (purpose, fields and relationships of every table) is in [Stage_A/data_dictionary.md](Stage_A/data_dictionary.md).

### Design decisions
- **Inheritance (person, student, staff):** students and staff share ID, name, email and phone, so these are kept once in `person`. Each child table adds only its own fields. This also matches the shared model used by the other college units, which makes the Stage C integration easier.
- **Weak entity (ticket_update):** an update has no meaning without its ticket, so its key is the ticket plus a running number, and it is deleted together with the ticket.
- **Many-to-many (asset and software_license):** one asset has many licenses and one license is installed on many assets. The linking table `license_install` also stores the installation date.
- **Lookup tables:** type, status and priority values are kept in small key-value tables instead of free text, so values stay consistent and can be changed in one place.
- **Optional links on a ticket:** `assigned_to` and `asset_id` can be empty, because a new ticket is not yet assigned, and some tickets are not about a specific device.
- **Constraints in the schema:** dates must be in a logical order (closed after opened, warranty after purchase, expiry after purchase), prices and seats cannot be negative, and ID numbers must have 9 digits.

### Normalization (3NF)
- **1NF:** every field holds a single value, and every table has a primary key.
- **2NF:** in tables with a composite key (`ticket_update`, `license_install`) every non-key field depends on the whole key. `note`, `author_id` and `update_date` belong to a specific update, and `install_date` belongs to a specific asset-license pair.
- **3NF:** no non-key field depends on another non-key field. Descriptive values such as asset type, asset status, ticket status and priority are moved to their own tables, and room details are kept only in `room`.

## Data population
Three methods were used. All scripts are in `Stage_A`. Run order after `createTables.sql`: `insertTables.sql`, `Programing/insert_people_rooms.sql`, `DataImportFiles/import_csv.sql`.

| # | Method | Files | Tables |
|---|--------|-------|--------|
| 1 | Manual SQL `INSERT` statements | `ManualInsert/insertTables.sql` (copy also in `Stage_A/insertTables.sql`) | asset_type, asset_status, ticket_priority, ticket_status |
| 2 | Python program that generates SQL `INSERT` statements | `Programing/generate_people_rooms.py` -> `Programing/insert_people_rooms.sql` | person, student, staff, room |
| 3 | CSV files imported with `COPY` | `DataImportFiles/generate_csv.py` -> `*.csv`, `DataImportFiles/import_csv.sql` | asset, software_license, license_install, support_ticket, ticket_update |

Screenshots of running each method:

**Method 1 - manual INSERT** (`ManualInsert/insertTables.sql`)

![Method 1](Stage_A/screenshots/method1_manual_insert.jpg)

**Method 2 - Python generated INSERTs** (`Programing/`)

![Method 2](Stage_A/screenshots/method2_python.jpg)

**Method 3 - CSV + COPY** (`DataImportFiles/`)

![Method 3](Stage_A/screenshots/method3_csv_copy.jpg)

The Python programs use fixed random seeds, so the data is the same on every run. Dates are generated consistently (for example, a ticket is never closed before it is opened).

Row counts in the database:

| Table | Rows |
|-------|------|
| person | 1,500 |
| student | 1,000 |
| staff | 500 |
| room | 500 |
| asset | 600 |
| software_license | 500 |
| license_install | 1,500 |
| support_ticket | 20,000 |
| ticket_update | 25,000 |

The four small lookup tables (asset_type, asset_status, ticket_priority, ticket_status) hold 4-8 rows each because they only list fixed values.

![Row counts](Stage_A/screenshots/data_row_counts.png)

## Backup and restore
Both backups are in `Stage_A/backups`, named `backup_2026-11-29`.

1. **pgAdmin Backup tool** (Custom format): `backup_2026-11-29.backup`.
2. **Command line** (plain SQL, `pg_dump`): `backup_2026-11-29.sql`
   `docker exec postgres-db pg_dump -U admin -d project_db -F p -f /backups/backup_2026-11-29.sql`

Screenshot of the backup files:

![Backup files](Stage_A/screenshots/backup_files.png)

Restore (tested on a new empty database, `restore_test`):
```
docker exec postgres-db psql -U admin -d postgres -c "CREATE DATABASE restore_test;"
docker exec postgres-db psql -U admin -d restore_test -f /backups/backup_2026-11-29.sql
```
The restore loaded all tables (for example `COPY 20000` for support_ticket and `COPY 25000` for ticket_update).

Screenshot of the restored database `restore_test` (row counts in every table match `project_db`):

![Restore check](Stage_A/screenshots/restore_check.jpg)
