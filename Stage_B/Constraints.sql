-- Stage B: three new constraints added with ALTER TABLE.
-- After each constraint there is a statement that breaks it; it must fail with an error.

-- ---------------------------------------------------------------------
-- Constraint 1: a person cannot be born in the future (or before 1900).
-- ---------------------------------------------------------------------
ALTER TABLE person
    ADD CONSTRAINT chk_person_birth_date
    CHECK (birth_date >= DATE '1900-01-01' AND birth_date <= CURRENT_DATE);

-- Must fail: birth date in the future.
INSERT INTO person (national_id, full_name, email, phone, birth_date)
VALUES ('123456789', 'Future Person', 'future.person@example.com', '0500000000', DATE '2999-01-01');

-- ---------------------------------------------------------------------
-- Constraint 2: a ticket has a closing date if and only if its status is Closed (status 4).
-- ---------------------------------------------------------------------
ALTER TABLE support_ticket
    ADD CONSTRAINT chk_ticket_closed_matches_status
    CHECK ((status_id = 4) = (closed_date IS NOT NULL));

-- Must fail: status Closed without a closing date.
INSERT INTO support_ticket (title, description, opened_date, closed_date, priority_id, status_id, requester_id)
VALUES ('Constraint test', 'Closed ticket without a closing date', CURRENT_DATE, NULL, 1, 4,
        (SELECT MIN(person_id) FROM person));

-- ---------------------------------------------------------------------
-- Constraint 3: the text of a ticket update must have at least 10 characters (no empty or "ok" notes).
-- ---------------------------------------------------------------------
ALTER TABLE ticket_update
    ADD CONSTRAINT chk_update_note_length
    CHECK (CHAR_LENGTH(TRIM(note)) >= 10);

-- Must fail: note is too short.
INSERT INTO ticket_update (ticket_id, update_no, update_date, author_id, note)
VALUES ((SELECT MIN(ticket_id) FROM support_ticket), 999, CURRENT_DATE,
        (SELECT MIN(person_id) FROM person), 'ok');
