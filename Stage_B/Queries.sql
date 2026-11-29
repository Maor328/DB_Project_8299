-- Stage B: queries for the Information Systems database (IT help desk and infrastructure)
-- Part 1: 8 SELECT queries (queries 1-4 are written in two forms: "a" and "b")
-- Part 2: 3 DELETE queries
-- Part 3: 3 UPDATE queries
-- Screens (from Stage A): 1 Tickets board, 2 Ticket details, 3 Asset inventory, 4 Software licenses.

-- =====================================================================
-- PART 1: SELECT
-- =====================================================================

-- ---------------------------------------------------------------------
-- Query 1 (screen 1, tickets board - technician workload panel)
-- For every IT technician: number of open tickets and how many of them are critical.
-- Open = any status except Closed (4). Critical = priority 4.
-- Form a: JOIN + GROUP BY
-- ---------------------------------------------------------------------
SELECT p.person_id,
       p.full_name,
       s.staff_type,
       COUNT(t.ticket_id)                              AS open_tickets,
       COUNT(t.ticket_id) FILTER (WHERE t.priority_id = 4) AS critical_open
FROM staff s
JOIN person p              ON p.person_id = s.person_id
LEFT JOIN support_ticket t ON t.assigned_to = s.person_id AND t.status_id <> 4
WHERE s.is_it_technician
GROUP BY p.person_id, p.full_name, s.staff_type
ORDER BY open_tickets DESC, p.person_id
LIMIT 10;

-- Form b: correlated subqueries in the SELECT list
SELECT p.person_id,
       p.full_name,
       s.staff_type,
       (SELECT COUNT(*) FROM support_ticket t
         WHERE t.assigned_to = s.person_id AND t.status_id <> 4)                      AS open_tickets,
       (SELECT COUNT(*) FROM support_ticket t
         WHERE t.assigned_to = s.person_id AND t.status_id <> 4 AND t.priority_id = 4) AS critical_open
FROM staff s
JOIN person p ON p.person_id = s.person_id
WHERE s.is_it_technician
ORDER BY open_tickets DESC, p.person_id
LIMIT 10;

-- ---------------------------------------------------------------------
-- Query 2 (screen 2, ticket details - "tickets with a long history")
-- Tickets that have at least 3 updates, with priority, status, requester and technician names.
-- Form a: IN with a grouped subquery
-- ---------------------------------------------------------------------
SELECT t.ticket_id,
       t.title,
       t.opened_date,
       pr.priority_name,
       st.status_name,
       req.full_name  AS requester,
       tech.full_name AS technician
FROM support_ticket t
JOIN ticket_priority pr ON pr.priority_id = t.priority_id
JOIN ticket_status st   ON st.status_id = t.status_id
JOIN person req         ON req.person_id = t.requester_id
LEFT JOIN person tech   ON tech.person_id = t.assigned_to
WHERE t.ticket_id IN (SELECT u.ticket_id
                      FROM ticket_update u
                      GROUP BY u.ticket_id
                      HAVING COUNT(*) >= 3)
ORDER BY t.opened_date DESC, t.ticket_id
LIMIT 20;

-- Form b: JOIN with a derived table (the grouped subquery is joined instead of filtered with IN)
SELECT t.ticket_id,
       t.title,
       t.opened_date,
       pr.priority_name,
       st.status_name,
       req.full_name  AS requester,
       tech.full_name AS technician
FROM (SELECT ticket_id
      FROM ticket_update
      GROUP BY ticket_id
      HAVING COUNT(*) >= 3) busy
JOIN support_ticket t   ON t.ticket_id = busy.ticket_id
JOIN ticket_priority pr ON pr.priority_id = t.priority_id
JOIN ticket_status st   ON st.status_id = t.status_id
JOIN person req         ON req.person_id = t.requester_id
LEFT JOIN person tech   ON tech.person_id = t.assigned_to
ORDER BY t.opened_date DESC, t.ticket_id
LIMIT 20;

-- ---------------------------------------------------------------------
-- Query 3 (screen 3, asset inventory - "warranties about to expire")
-- Equipment whose warranty ends within the next 365 days and that has NO open ticket
-- with High or Critical priority (priority 3 or 4), with its type and location.
-- Form a: LEFT JOIN ... IS NULL (anti-join)
-- ---------------------------------------------------------------------
SELECT a.asset_id,
       a.serial_number,
       a.model,
       ty.type_name,
       COALESCE(r.building || ' ' || r.room_number, 'No room') AS location,
       a.warranty_end_date,
       a.warranty_end_date - CURRENT_DATE                      AS days_left
FROM asset a
JOIN asset_type ty ON ty.type_id = a.type_id
LEFT JOIN room r   ON r.room_id = a.room_id
LEFT JOIN support_ticket t
       ON t.asset_id = a.asset_id AND t.status_id <> 4 AND t.priority_id >= 3
WHERE a.warranty_end_date BETWEEN CURRENT_DATE AND CURRENT_DATE + 365
  AND t.ticket_id IS NULL
ORDER BY a.warranty_end_date, a.asset_id;

-- Form b: NOT EXISTS
SELECT a.asset_id,
       a.serial_number,
       a.model,
       ty.type_name,
       COALESCE(r.building || ' ' || r.room_number, 'No room') AS location,
       a.warranty_end_date,
       a.warranty_end_date - CURRENT_DATE                      AS days_left
FROM asset a
JOIN asset_type ty ON ty.type_id = a.type_id
LEFT JOIN room r   ON r.room_id = a.room_id
WHERE a.warranty_end_date BETWEEN CURRENT_DATE AND CURRENT_DATE + 365
  AND NOT EXISTS (SELECT 1
                  FROM support_ticket t
                  WHERE t.asset_id = a.asset_id AND t.status_id <> 4 AND t.priority_id >= 3)
ORDER BY a.warranty_end_date, a.asset_id;

-- ---------------------------------------------------------------------
-- Query 4 (screen 4, software licenses - "licenses to renew")
-- Licenses that expire within the next 365 days and are installed on at least 3 machines,
-- with seats, installed count and free seats.
-- Form a: JOIN + GROUP BY + HAVING
-- ---------------------------------------------------------------------
SELECT l.license_id,
       l.product_name,
       l.vendor,
       l.expiry_date,
       l.seats,
       COUNT(*)           AS installed,
       l.seats - COUNT(*) AS free_seats
FROM software_license l
JOIN license_install i ON i.license_id = l.license_id
WHERE l.expiry_date BETWEEN CURRENT_DATE AND CURRENT_DATE + 365
GROUP BY l.license_id, l.product_name, l.vendor, l.expiry_date, l.seats
HAVING COUNT(*) >= 3
ORDER BY l.expiry_date, l.license_id;

-- Form b: correlated subquery (in the SELECT list and in the WHERE clause), no GROUP BY
SELECT l.license_id,
       l.product_name,
       l.vendor,
       l.expiry_date,
       l.seats,
       (SELECT COUNT(*) FROM license_install i WHERE i.license_id = l.license_id)           AS installed,
       l.seats - (SELECT COUNT(*) FROM license_install i WHERE i.license_id = l.license_id) AS free_seats
FROM software_license l
WHERE l.expiry_date BETWEEN CURRENT_DATE AND CURRENT_DATE + 365
  AND (SELECT COUNT(*) FROM license_install i WHERE i.license_id = l.license_id) >= 3
ORDER BY l.expiry_date, l.license_id;

-- ---------------------------------------------------------------------
-- Query 5 (screen 1, tickets board - monthly statistics)
-- Per year and month: tickets opened, how many of them are closed, critical ones,
-- and the average days to close. Uses the date fields split into year and month.
-- ---------------------------------------------------------------------
SELECT EXTRACT(YEAR  FROM t.opened_date)::INT                   AS year,
       EXTRACT(MONTH FROM t.opened_date)::INT                   AS month,
       COUNT(*)                                                 AS opened,
       COUNT(t.closed_date)                                     AS closed,
       COUNT(*) FILTER (WHERE t.priority_id = 4)                AS critical,
       ROUND(AVG(t.closed_date - t.opened_date), 1)             AS avg_days_to_close
FROM support_ticket t
GROUP BY EXTRACT(YEAR FROM t.opened_date), EXTRACT(MONTH FROM t.opened_date)
ORDER BY year, month;

-- ---------------------------------------------------------------------
-- Query 6 (screen 1, tickets board - most active requesters)
-- Top 10 people by number of tickets opened, with their role (student or staff),
-- a detail about the role and the date of their latest ticket.
-- ---------------------------------------------------------------------
SELECT p.person_id,
       p.full_name,
       CASE WHEN st.person_id IS NOT NULL THEN 'Student' ELSE 'Staff' END AS role,
       CASE WHEN st.person_id IS NOT NULL THEN 'Year ' || st.year_of_study
            ELSE sf.staff_type END                                       AS role_detail,
       COUNT(*)                                                          AS tickets,
       MAX(t.opened_date)                                                AS last_ticket
FROM support_ticket t
JOIN person p        ON p.person_id = t.requester_id
LEFT JOIN student st ON st.person_id = p.person_id
LEFT JOIN staff sf   ON sf.person_id = p.person_id
GROUP BY p.person_id, p.full_name, st.person_id, st.year_of_study, sf.staff_type
ORDER BY tickets DESC, last_ticket DESC, p.person_id
LIMIT 10;

-- ---------------------------------------------------------------------
-- Query 7 (screen 3, asset inventory - summary by type and building)
-- For every type and building with at least 3 items: item count, total and average price,
-- and the latest purchase date. Equipment without a room is shown as "No room".
-- ---------------------------------------------------------------------
SELECT ty.type_name,
       COALESCE(r.building, 'No room')  AS building,
       COUNT(*)                         AS items,
       SUM(a.price)                     AS total_price,
       ROUND(AVG(a.price), 2)           AS avg_price,
       MAX(a.purchase_date)             AS last_purchase
FROM asset a
JOIN asset_type ty ON ty.type_id = a.type_id
LEFT JOIN room r   ON r.room_id = a.room_id
GROUP BY ty.type_name, COALESCE(r.building, 'No room')
HAVING COUNT(*) >= 3
ORDER BY total_price DESC
LIMIT 15;

-- ---------------------------------------------------------------------
-- Query 8 (screen 2, ticket details - one ticket with everything around it)
-- Full details of ticket 94: priority, status, requester, technician, related equipment
-- with its type and room, and number of updates. The id is the parameter the screen will pass.
-- ---------------------------------------------------------------------
SELECT t.ticket_id,
       t.title,
       t.description,
       t.opened_date,
       t.closed_date,
       pr.priority_name,
       st.status_name,
       req.full_name   AS requester,
       req.email       AS requester_email,
       tech.full_name  AS technician,
       a.model         AS asset_model,
       ty.type_name    AS asset_type,
       r.building || ' ' || r.room_number AS asset_room,
       (SELECT COUNT(*) FROM ticket_update u WHERE u.ticket_id = t.ticket_id) AS updates
FROM support_ticket t
JOIN ticket_priority pr ON pr.priority_id = t.priority_id
JOIN ticket_status st   ON st.status_id = t.status_id
JOIN person req         ON req.person_id = t.requester_id
LEFT JOIN person tech   ON tech.person_id = t.assigned_to
LEFT JOIN asset a       ON a.asset_id = t.asset_id
LEFT JOIN asset_type ty ON ty.type_id = a.type_id
LEFT JOIN room r        ON r.room_id = a.room_id
WHERE t.ticket_id = 94;

-- =====================================================================
-- PART 2: DELETE
-- Each DELETE has a preview SELECT (run it before) and a count check (run it after).
-- =====================================================================

-- ---------------------------------------------------------------------
-- Delete 1: old closed tickets of Low priority that never got a second update.
-- Their updates are removed automatically (ON DELETE CASCADE on ticket_update).
-- ---------------------------------------------------------------------
-- preview
SELECT COUNT(*) AS tickets_to_delete
FROM support_ticket t
WHERE t.status_id = 4
  AND t.closed_date < CURRENT_DATE - INTERVAL '2 years'
  AND t.priority_id = 1
  AND NOT EXISTS (SELECT 1 FROM ticket_update u WHERE u.ticket_id = t.ticket_id AND u.update_no > 1);

DELETE FROM support_ticket t
WHERE t.status_id = 4
  AND t.closed_date < CURRENT_DATE - INTERVAL '2 years'
  AND t.priority_id = 1
  AND NOT EXISTS (SELECT 1 FROM ticket_update u WHERE u.ticket_id = t.ticket_id AND u.update_no > 1);

-- ---------------------------------------------------------------------
-- Delete 2: retired equipment whose warranty ended more than a year ago (or has none)
-- and that has no open Critical ticket. Related tickets keep existing (asset_id becomes NULL),
-- license installations are removed (ON DELETE CASCADE).
-- ---------------------------------------------------------------------
-- preview
SELECT a.asset_id, a.serial_number, a.model, a.warranty_end_date
FROM asset a
WHERE a.status_id = 4
  AND (a.warranty_end_date IS NULL OR a.warranty_end_date < CURRENT_DATE - INTERVAL '1 year')
  AND NOT EXISTS (SELECT 1 FROM support_ticket t
                  WHERE t.asset_id = a.asset_id AND t.priority_id = 4 AND t.status_id <> 4)
ORDER BY a.asset_id;

DELETE FROM asset a
WHERE a.status_id = 4
  AND (a.warranty_end_date IS NULL OR a.warranty_end_date < CURRENT_DATE - INTERVAL '1 year')
  AND NOT EXISTS (SELECT 1 FROM support_ticket t
                  WHERE t.asset_id = a.asset_id AND t.priority_id = 4 AND t.status_id <> 4);

-- ---------------------------------------------------------------------
-- Delete 3: licenses that already expired and were never installed anywhere.
-- ---------------------------------------------------------------------
-- preview
SELECT l.license_id, l.product_name, l.vendor, l.expiry_date, l.seats
FROM software_license l
WHERE l.expiry_date < CURRENT_DATE
  AND NOT EXISTS (SELECT 1 FROM license_install i WHERE i.license_id = l.license_id)
ORDER BY l.license_id;

DELETE FROM software_license l
WHERE l.expiry_date < CURRENT_DATE
  AND NOT EXISTS (SELECT 1 FROM license_install i WHERE i.license_id = l.license_id);

-- =====================================================================
-- PART 3: UPDATE
-- =====================================================================

-- ---------------------------------------------------------------------
-- Update 1: escalate neglected tickets. Open tickets of High priority that were opened
-- more than a year ago and still have only their first update become Critical.
-- ---------------------------------------------------------------------
-- preview
SELECT t.ticket_id, t.title, t.opened_date, t.priority_id
FROM support_ticket t
WHERE t.status_id = 1
  AND t.priority_id = 3
  AND t.opened_date < CURRENT_DATE - INTERVAL '1 year'
  AND NOT EXISTS (SELECT 1 FROM ticket_update u WHERE u.ticket_id = t.ticket_id AND u.update_no > 1)
ORDER BY t.ticket_id
LIMIT 10;

UPDATE support_ticket t
SET priority_id = 4
WHERE t.status_id = 1
  AND t.priority_id = 3
  AND t.opened_date < CURRENT_DATE - INTERVAL '1 year'
  AND NOT EXISTS (SELECT 1 FROM ticket_update u WHERE u.ticket_id = t.ticket_id AND u.update_no > 1);

-- ---------------------------------------------------------------------
-- Update 2: assign every unassigned open Critical ticket to the technician
-- who currently has the fewest open tickets.
-- ---------------------------------------------------------------------
-- preview
SELECT COUNT(*) AS unassigned_critical
FROM support_ticket
WHERE assigned_to IS NULL AND priority_id = 4 AND status_id <> 4;

UPDATE support_ticket
SET assigned_to = (SELECT s.person_id
                   FROM staff s
                   LEFT JOIN support_ticket o ON o.assigned_to = s.person_id AND o.status_id <> 4
                   WHERE s.is_it_technician
                   GROUP BY s.person_id
                   ORDER BY COUNT(o.ticket_id), s.person_id
                   LIMIT 1)
WHERE assigned_to IS NULL AND priority_id = 4 AND status_id <> 4;

-- ---------------------------------------------------------------------
-- Update 3: retire old equipment. Equipment in storage, bought more than 5 years ago,
-- whose warranty ended more than a year ago, becomes "Retired" (status 4).
-- ---------------------------------------------------------------------
-- preview
SELECT a.asset_id, a.serial_number, a.model, a.purchase_date, a.warranty_end_date, a.status_id
FROM asset a
WHERE a.status_id = 2
  AND a.purchase_date < CURRENT_DATE - INTERVAL '5 years'
  AND a.warranty_end_date < CURRENT_DATE - INTERVAL '1 year'
ORDER BY a.asset_id
LIMIT 10;

UPDATE asset
SET status_id = 4
WHERE status_id = 2
  AND purchase_date < CURRENT_DATE - INTERVAL '5 years'
  AND warranty_end_date < CURRENT_DATE - INTERVAL '1 year';
