-- Stage A: Information Systems unit (IT help desk and infrastructure) of the college
-- Database: PostgreSQL
-- Run order: lookup tables first, then main tables, then tables that depend on them.

-- ===== Lookup (ENUM) tables: key + value =====

-- Types of IT equipment (Laptop, Desktop, Server, Printer, ...)
CREATE TABLE asset_type (
    type_id   INT PRIMARY KEY,
    type_name VARCHAR(40) NOT NULL UNIQUE
);

-- Lifecycle status of equipment (In use, In storage, In repair, Retired)
CREATE TABLE asset_status (
    status_id   INT PRIMARY KEY,
    status_name VARCHAR(40) NOT NULL UNIQUE
);

-- Urgency levels of a support ticket (Low, Medium, High, Critical)
CREATE TABLE ticket_priority (
    priority_id   INT PRIMARY KEY,
    priority_name VARCHAR(40) NOT NULL UNIQUE
);

-- Progress of a support ticket (Open, In progress, Waiting, Closed)
CREATE TABLE ticket_status (
    status_id   INT PRIMARY KEY,
    status_name VARCHAR(40) NOT NULL UNIQUE
);

-- ===== Main entities =====

-- Any person in the college. Shared super-entity, also used by the other college units.
CREATE TABLE person (
    person_id   SERIAL PRIMARY KEY,                -- auto-generated unique id
    national_id VARCHAR(9)   NOT NULL UNIQUE,      -- Israeli ID number, no duplicates
    full_name   VARCHAR(100) NOT NULL,             -- first and last name
    email       VARCHAR(100) NOT NULL UNIQUE,      -- contact email, no duplicates
    phone       VARCHAR(15),                       -- optional phone number
    birth_date  DATE         NOT NULL,             -- DATE attribute: date of birth
    CONSTRAINT chk_person_national_id CHECK (national_id ~ '^[0-9]{9}$'),  -- exactly 9 digits
    CONSTRAINT chk_person_email CHECK (email LIKE '%_@_%._%')              -- basic email format
);

-- Inheritance: a Student is a Person (same key, extra student fields).
CREATE TABLE student (
    person_id       INT PRIMARY KEY REFERENCES person(person_id) ON DELETE CASCADE,  -- same id as person
    enrollment_date DATE        NOT NULL,          -- DATE attribute: when the student enrolled
    study_track     VARCHAR(60) NOT NULL,          -- degree program
    year_of_study   INT         NOT NULL,          -- current study year
    CONSTRAINT chk_student_year CHECK (year_of_study BETWEEN 1 AND 6)  -- realistic year range
);

-- Inheritance: a Staff member is a Person (same key, extra staff fields).
CREATE TABLE staff (
    person_id        INT PRIMARY KEY REFERENCES person(person_id) ON DELETE CASCADE,  -- same id as person
    staff_type       VARCHAR(10) NOT NULL,         -- ADMIN (administrative) or ACADEMIC
    hire_date        DATE        NOT NULL,         -- DATE attribute: start of employment
    is_it_technician BOOLEAN     NOT NULL DEFAULT FALSE,  -- TRUE if can be assigned to tickets
    CONSTRAINT chk_staff_type CHECK (staff_type IN ('ADMIN', 'ACADEMIC'))  -- only the two allowed types
);

-- A room in a building. Shared with other units (logistics, maintenance).
CREATE TABLE room (
    room_id     SERIAL PRIMARY KEY,                -- auto-generated unique id
    building    VARCHAR(50) NOT NULL,              -- building name
    room_number VARCHAR(10) NOT NULL,              -- room number inside the building
    floor       INT         NOT NULL,              -- floor number
    capacity    INT         NOT NULL,              -- number of seats
    CONSTRAINT uq_room UNIQUE (building, room_number),         -- a room number appears once per building
    CONSTRAINT chk_room_floor CHECK (floor BETWEEN -2 AND 12), -- realistic floors
    CONSTRAINT chk_room_capacity CHECK (capacity >= 0)         -- capacity cannot be negative
);

-- A piece of IT equipment owned by the college.
CREATE TABLE asset (
    asset_id          SERIAL PRIMARY KEY,          -- auto-generated unique id
    serial_number     VARCHAR(40)   NOT NULL UNIQUE,  -- manufacturer serial, no duplicates
    model             VARCHAR(80)   NOT NULL,      -- model name
    type_id           INT           NOT NULL REFERENCES asset_type(type_id),      -- equipment type
    status_id         INT           NOT NULL REFERENCES asset_status(status_id),  -- current status
    room_id           INT           REFERENCES room(room_id) ON DELETE SET NULL, -- location (optional)
    purchase_date     DATE          NOT NULL,      -- DATE attribute: purchase date
    warranty_end_date DATE,                        -- DATE attribute: warranty end (optional)
    price             NUMERIC(10,2) NOT NULL,      -- purchase price
    CONSTRAINT chk_asset_price CHECK (price >= 0),  -- price cannot be negative
    CONSTRAINT chk_asset_warranty CHECK (warranty_end_date IS NULL OR warranty_end_date >= purchase_date)  -- warranty ends after purchase
);

-- A support request opened by a student or staff member.
CREATE TABLE support_ticket (
    ticket_id    SERIAL PRIMARY KEY,               -- auto-generated unique id
    title        VARCHAR(120)  NOT NULL,           -- short summary
    description  VARCHAR(1000) NOT NULL,           -- full problem description
    opened_date  DATE          NOT NULL,           -- DATE attribute: when it was opened
    closed_date  DATE,                             -- DATE attribute: when it was closed (empty if open)
    priority_id  INT           NOT NULL REFERENCES ticket_priority(priority_id),  -- urgency
    status_id    INT           NOT NULL REFERENCES ticket_status(status_id),      -- progress
    requester_id INT           NOT NULL REFERENCES person(person_id),             -- who opened it
    assigned_to  INT           REFERENCES staff(person_id) ON DELETE SET NULL,    -- handling technician (optional)
    asset_id     INT           REFERENCES asset(asset_id) ON DELETE SET NULL,     -- related equipment (optional)
    CONSTRAINT chk_ticket_dates CHECK (closed_date IS NULL OR closed_date >= opened_date)  -- cannot close before opening
);

-- Weak entity: an update on a ticket. Identified by the ticket plus its running number.
CREATE TABLE ticket_update (
    ticket_id   INT           NOT NULL REFERENCES support_ticket(ticket_id) ON DELETE CASCADE,  -- owner ticket, deleted with it
    update_no   INT           NOT NULL,            -- running number inside the ticket (1, 2, 3, ...)
    update_date DATE          NOT NULL,            -- DATE attribute: when the update was written
    author_id   INT           NOT NULL REFERENCES person(person_id),  -- who wrote it
    note        VARCHAR(500)  NOT NULL,            -- update text
    PRIMARY KEY (ticket_id, update_no),            -- composite key makes this a weak entity
    CONSTRAINT chk_update_no CHECK (update_no >= 1)  -- numbering starts at 1
);

-- A software license purchased by the college.
CREATE TABLE software_license (
    license_id    SERIAL PRIMARY KEY,              -- auto-generated unique id
    product_name  VARCHAR(80) NOT NULL,            -- software product
    vendor        VARCHAR(60) NOT NULL,            -- software vendor
    license_key   VARCHAR(40) NOT NULL UNIQUE,     -- license key, no duplicates
    purchase_date DATE        NOT NULL,            -- DATE attribute: purchase date
    expiry_date   DATE        NOT NULL,            -- DATE attribute: expiry date
    seats         INT         NOT NULL,            -- number of allowed installations
    CONSTRAINT chk_license_seats CHECK (seats > 0),                 -- at least one seat
    CONSTRAINT chk_license_dates CHECK (expiry_date >= purchase_date)  -- expires after purchase
);

-- Linking entity for the many-to-many relation: an asset can have many licenses, a license can be on many assets.
CREATE TABLE license_install (
    asset_id     INT  NOT NULL REFERENCES asset(asset_id) ON DELETE CASCADE,                -- the equipment
    license_id   INT  NOT NULL REFERENCES software_license(license_id) ON DELETE CASCADE,   -- the license
    install_date DATE NOT NULL,                    -- DATE attribute: when it was installed
    PRIMARY KEY (asset_id, license_id)             -- each pair appears once
);
