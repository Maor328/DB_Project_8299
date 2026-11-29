-- Stage B: three indexes. For each one: run time of a query before, create the index, run time after.
-- EXPLAIN ANALYZE runs the query and prints the real execution time ("Execution Time" at the bottom).
-- Run each EXPLAIN a few times and take the typical value (the first run can be slower because of the cache).

DROP INDEX IF EXISTS idx_ticket_opened_date;
DROP INDEX IF EXISTS idx_ticket_assigned_status;
DROP INDEX IF EXISTS idx_update_author;
ANALYZE;

-- ---------------------------------------------------------------------
-- Index 1: tickets by opening date (tickets board: "tickets opened this week").
-- ---------------------------------------------------------------------
-- Before
EXPLAIN ANALYZE
SELECT *
FROM support_ticket
WHERE opened_date BETWEEN DATE '2026-10-01' AND DATE '2026-10-07';

CREATE INDEX idx_ticket_opened_date ON support_ticket (opened_date);
ANALYZE support_ticket;

-- After
EXPLAIN ANALYZE
SELECT *
FROM support_ticket
WHERE opened_date BETWEEN DATE '2026-10-01' AND DATE '2026-10-07';

-- ---------------------------------------------------------------------
-- Index 2: open tickets of one technician (tickets board and technician workload).
-- Two columns: first the technician (equality), then the status.
-- ---------------------------------------------------------------------
-- Before
EXPLAIN ANALYZE
SELECT *
FROM support_ticket
WHERE assigned_to = 1057 AND status_id = 1;

CREATE INDEX idx_ticket_assigned_status ON support_ticket (assigned_to, status_id);
ANALYZE support_ticket;

-- After
EXPLAIN ANALYZE
SELECT *
FROM support_ticket
WHERE assigned_to = 1057 AND status_id = 1;

-- ---------------------------------------------------------------------
-- Index 3: ticket updates written by one person (ticket details: update history by author).
-- The foreign key author_id has no index by default.
-- ---------------------------------------------------------------------
-- Before
EXPLAIN ANALYZE
SELECT *
FROM ticket_update
WHERE author_id = 1005
ORDER BY update_date DESC;

CREATE INDEX idx_update_author ON ticket_update (author_id);
ANALYZE ticket_update;

-- After
EXPLAIN ANALYZE
SELECT *
FROM ticket_update
WHERE author_id = 1005
ORDER BY update_date DESC;
