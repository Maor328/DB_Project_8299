-- Method 1: manual INSERT commands.
-- Fills the small lookup (ENUM) tables by hand. Run this file after createTables.sql.

-- Types of IT equipment
INSERT INTO asset_type (type_id, type_name) VALUES
    (1, 'Laptop'),
    (2, 'Desktop'),
    (3, 'Server'),
    (4, 'Printer'),
    (5, 'Projector'),
    (6, 'Network Switch'),
    (7, 'Monitor'),
    (8, 'Tablet');

-- Lifecycle status of equipment
INSERT INTO asset_status (status_id, status_name) VALUES
    (1, 'In use'),
    (2, 'In storage'),
    (3, 'In repair'),
    (4, 'Retired');

-- Urgency levels of a ticket
INSERT INTO ticket_priority (priority_id, priority_name) VALUES
    (1, 'Low'),
    (2, 'Medium'),
    (3, 'High'),
    (4, 'Critical');

-- Progress of a ticket
INSERT INTO ticket_status (status_id, status_name) VALUES
    (1, 'Open'),
    (2, 'In progress'),
    (3, 'Waiting'),
    (4, 'Closed');

COMMIT;
