# Data Dictionary

Each table is listed with its purpose, its fields and its relationships.
PK = primary key, FK = foreign key, UQ = unique, NN = not null.

## Lookup (ENUM) tables
Simple key + value tables. They are not counted as system entities.

| Table | Purpose | Fields |
|---|---|---|
| asset_type | Kinds of IT equipment (Laptop, Server, Printer, ...) | type_id (PK), type_name (UQ, NN) |
| asset_status | Lifecycle status of equipment (In use, In storage, In repair, Retired) | status_id (PK), status_name (UQ, NN) |
| ticket_priority | Urgency of a ticket (Low, Medium, High, Critical) | priority_id (PK), priority_name (UQ, NN) |
| ticket_status | Progress of a ticket (Open, In progress, Waiting, Closed) | status_id (PK), status_name (UQ, NN) |

## person
**Purpose:** any person in the college. Shared super-entity, also used by other units.

| Field | Type | Notes |
|---|---|---|
| person_id | SERIAL | PK |
| national_id | VARCHAR(9) | UQ, NN, exactly 9 digits |
| full_name | VARCHAR(100) | NN |
| email | VARCHAR(100) | UQ, NN, basic email format |
| phone | VARCHAR(15) | optional |
| birth_date | DATE | NN |

**Relationships:** parent of `student` and `staff` (inheritance). Referenced by `support_ticket.requester_id` and `ticket_update.author_id`.

## student
**Purpose:** a person who studies at the college (inherits from `person`).

| Field | Type | Notes |
|---|---|---|
| person_id | INT | PK and FK to person |
| enrollment_date | DATE | NN |
| study_track | VARCHAR(60) | NN |
| year_of_study | INT | NN, between 1 and 6 |

## staff
**Purpose:** an employee of the college (inherits from `person`).

| Field | Type | Notes |
|---|---|---|
| person_id | INT | PK and FK to person |
| staff_type | VARCHAR(10) | NN, ADMIN or ACADEMIC |
| hire_date | DATE | NN |
| is_it_technician | BOOLEAN | NN, default FALSE. TRUE means can be assigned to tickets |

**Relationships:** referenced by `support_ticket.assigned_to`.

## room
**Purpose:** a room in a building. Shared with other units.

| Field | Type | Notes |
|---|---|---|
| room_id | SERIAL | PK |
| building | VARCHAR(50) | NN |
| room_number | VARCHAR(10) | NN. (building, room_number) is unique |
| floor | INT | NN, between -2 and 12 |
| capacity | INT | NN, at least 0 |

**Relationships:** one room holds many assets.

## asset
**Purpose:** a piece of IT equipment.

| Field | Type | Notes |
|---|---|---|
| asset_id | SERIAL | PK |
| serial_number | VARCHAR(40) | UQ, NN |
| model | VARCHAR(80) | NN |
| type_id | INT | FK to asset_type, NN |
| status_id | INT | FK to asset_status, NN |
| room_id | INT | FK to room, optional |
| purchase_date | DATE | NN |
| warranty_end_date | DATE | optional, not before purchase_date |
| price | NUMERIC(10,2) | NN, at least 0 |

**Relationships:** many assets to one room, type and status. Related to tickets (optional) and to licenses (many-to-many through `license_install`).

## support_ticket
**Purpose:** a support request opened by a student or staff member.

| Field | Type | Notes |
|---|---|---|
| ticket_id | SERIAL | PK |
| title | VARCHAR(120) | NN |
| description | VARCHAR(1000) | NN |
| opened_date | DATE | NN |
| closed_date | DATE | optional, not before opened_date |
| priority_id | INT | FK to ticket_priority, NN |
| status_id | INT | FK to ticket_status, NN |
| requester_id | INT | FK to person, NN |
| assigned_to | INT | FK to staff, optional |
| asset_id | INT | FK to asset, optional |

## ticket_update (weak entity)
**Purpose:** a single update on a ticket. It cannot exist without its ticket.

| Field | Type | Notes |
|---|---|---|
| ticket_id | INT | part of PK, FK to support_ticket, deleted with the ticket |
| update_no | INT | part of PK, running number from 1 |
| update_date | DATE | NN |
| author_id | INT | FK to person, NN |
| note | VARCHAR(500) | NN |

## software_license
**Purpose:** a software license bought by the college.

| Field | Type | Notes |
|---|---|---|
| license_id | SERIAL | PK |
| product_name | VARCHAR(80) | NN |
| vendor | VARCHAR(60) | NN |
| license_key | VARCHAR(40) | UQ, NN |
| purchase_date | DATE | NN |
| expiry_date | DATE | NN, not before purchase_date |
| seats | INT | NN, greater than 0 |

## license_install (linking entity, many-to-many)
**Purpose:** records that a license is installed on an asset, and when.

| Field | Type | Notes |
|---|---|---|
| asset_id | INT | part of PK, FK to asset |
| license_id | INT | part of PK, FK to software_license |
| install_date | DATE | NN |

## Relationships summary

| Relationship | Type |
|---|---|
| person to student / staff | Inheritance (ISA) |
| room to asset | One to many |
| asset_type, asset_status to asset | One to many |
| person (requester) to support_ticket | One to many |
| staff (technician) to support_ticket | One to many, optional |
| asset to support_ticket | One to many, optional |
| ticket_priority, ticket_status to support_ticket | One to many |
| support_ticket to ticket_update | One to many, weak entity |
| person (author) to ticket_update | One to many |
| asset to software_license | Many to many, through license_install |
