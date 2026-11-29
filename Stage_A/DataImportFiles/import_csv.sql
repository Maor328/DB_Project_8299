-- Method 3: import data from CSV files with COPY.
-- The folder Stage_A/DataImportFiles is mounted in the database container as /import (see docker-compose.yml).
-- Run this file in the pgAdmin Query Tool after Programing/insert_people_rooms.sql.
-- Empty values in the CSV become NULL.

COPY asset (asset_id, serial_number, model, type_id, status_id, room_id, purchase_date, warranty_end_date, price)
    FROM '/import/asset.csv' WITH (FORMAT csv, HEADER true);

COPY software_license (license_id, product_name, vendor, license_key, purchase_date, expiry_date, seats)
    FROM '/import/software_license.csv' WITH (FORMAT csv, HEADER true);

COPY license_install (asset_id, license_id, install_date)
    FROM '/import/license_install.csv' WITH (FORMAT csv, HEADER true);

COPY support_ticket (ticket_id, title, description, opened_date, closed_date, priority_id, status_id, requester_id, assigned_to, asset_id)
    FROM '/import/support_ticket.csv' WITH (FORMAT csv, HEADER true);

COPY ticket_update (ticket_id, update_no, update_date, author_id, note)
    FROM '/import/ticket_update.csv' WITH (FORMAT csv, HEADER true);

-- Keep the auto-increment counters after the ids that were loaded
SELECT setval(pg_get_serial_sequence('asset', 'asset_id'), 600);
SELECT setval(pg_get_serial_sequence('software_license', 'license_id'), 500);
SELECT setval(pg_get_serial_sequence('support_ticket', 'ticket_id'), 20000);
