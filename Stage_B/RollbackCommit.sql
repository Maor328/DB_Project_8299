-- Stage B: demonstration of ROLLBACK and COMMIT.
-- Run each part in one session (in pgAdmin: select the part and run it together).

-- =====================================================================
-- Part A: ROLLBACK. A 10% price increase of all servers (type 3) is cancelled.
-- =====================================================================

-- State before
SELECT COUNT(*) AS servers, SUM(price) AS total_price FROM asset WHERE type_id = 3;
SELECT asset_id, model, price FROM asset WHERE type_id = 3 ORDER BY asset_id LIMIT 5;

BEGIN;

UPDATE asset SET price = ROUND(price * 1.10, 2) WHERE type_id = 3;

-- State after the update, inside the transaction (prices are higher)
SELECT COUNT(*) AS servers, SUM(price) AS total_price FROM asset WHERE type_id = 3;
SELECT asset_id, model, price FROM asset WHERE type_id = 3 ORDER BY asset_id LIMIT 5;

ROLLBACK;

-- State after ROLLBACK (same as the state before)
SELECT COUNT(*) AS servers, SUM(price) AS total_price FROM asset WHERE type_id = 3;
SELECT asset_id, model, price FROM asset WHERE type_id = 3 ORDER BY asset_id LIMIT 5;

-- =====================================================================
-- Part B: COMMIT. The Oracle licenses get 10 more seats and the change is saved.
-- =====================================================================

-- State before
SELECT license_id, product_name, vendor, seats FROM software_license WHERE vendor = 'Oracle' ORDER BY license_id LIMIT 5;

BEGIN;

UPDATE software_license SET seats = seats + 10 WHERE vendor = 'Oracle';

-- State after the update, inside the transaction
SELECT license_id, product_name, vendor, seats FROM software_license WHERE vendor = 'Oracle' ORDER BY license_id LIMIT 5;

COMMIT;

-- State after COMMIT (the change stays)
SELECT license_id, product_name, vendor, seats FROM software_license WHERE vendor = 'Oracle' ORDER BY license_id LIMIT 5;

-- Optional cleanup, to return the data to its original state after the demonstration:
-- UPDATE software_license SET seats = seats - 10 WHERE vendor = 'Oracle';
