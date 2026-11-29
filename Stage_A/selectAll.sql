-- Shows the full content of every table.

-- Lookup tables
SELECT * FROM asset_type;
SELECT * FROM asset_status;
SELECT * FROM ticket_priority;
SELECT * FROM ticket_status;
-- People and inheritance children
SELECT * FROM person;
SELECT * FROM student;
SELECT * FROM staff;
-- Locations and equipment
SELECT * FROM room;
SELECT * FROM asset;
-- Support tickets and their updates
SELECT * FROM support_ticket;
SELECT * FROM ticket_update;
-- Licenses and installations
SELECT * FROM software_license;
SELECT * FROM license_install;
