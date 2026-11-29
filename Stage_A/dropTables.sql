-- Drops all tables. Order matters: tables that depend on others are dropped first.

-- Depends on asset and software_license
DROP TABLE IF EXISTS license_install;
-- Depends on nothing (only referenced by license_install)
DROP TABLE IF EXISTS software_license;
-- Depends on support_ticket and person
DROP TABLE IF EXISTS ticket_update;
-- Depends on person, staff, asset and lookup tables
DROP TABLE IF EXISTS support_ticket;
-- Depends on room and lookup tables
DROP TABLE IF EXISTS asset;
-- Referenced by asset only
DROP TABLE IF EXISTS room;
-- Depends on person
DROP TABLE IF EXISTS staff;
-- Depends on person
DROP TABLE IF EXISTS student;
-- Base of the inheritance, dropped after its children
DROP TABLE IF EXISTS person;
-- Lookup tables are dropped last
DROP TABLE IF EXISTS ticket_status;
DROP TABLE IF EXISTS ticket_priority;
DROP TABLE IF EXISTS asset_status;
DROP TABLE IF EXISTS asset_type;
