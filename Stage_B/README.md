# שלב ב' – שאילתות, אילוצים, טרנזקציות ואינדקסים

מערכת: ניהול IT ותשתיות (קריאות שירות, ציוד, רישיונות תוכנה) – PostgreSQL ב-Docker, מסד `project_db`.

קבצי השלב: `Queries.sql`, `Constraints.sql`, `RollbackCommit.sql`, `Index.sql`, `backup2`.

כל שאילתה מופיעה עם הקוד, צילום של ההרצה ושל התוצאה (עד 5 שורות מוצגות בצילום).

## 1. שאילתות SELECT

### שאילתה 1
עומס עבודה של טכנאים: לכל טכנאי IT מספר הקריאות הפתוחות ומתוכן כמה קריטיות (מסך לוח הקריאות). שאילתה כפולה.

**צורה א: JOIN + GROUP BY**

```sql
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
```

![קוד והרצה](screenshots/q1a_code.jpg)

![תוצאה](screenshots/q1a_result.jpg)

**צורה ב: תת-שאילתות מתואמות ברשימת ה-SELECT**

```sql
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
```

![קוד והרצה](screenshots/q1b_code.jpg)

![תוצאה](screenshots/q1b_result.jpg)

**הסבר יעילות:** בצורה א' הטבלאות מחוברות פעם אחת ו-GROUP BY סופר הכול במעבר אחד. בצורה ב' לכל טכנאי מורצות שתי תת-שאילתות נפרדות, כלומר סריקה של קריאות לכל אחת מהן, ולכן בדרך כלל היא איטית יותר. התוצאות זהות. זמני הריצה מופיעים בצילומי המסך (Total query runtime).

### שאילתה 2
קריאות עם לפחות 3 עדכונים, עם עדיפות, סטטוס, מבקש וטכנאי (מסך פרטי קריאה). שאילתה כפולה.

**צורה א: IN עם תת-שאילתה מקובצת**

```sql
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
```

![קוד והרצה](screenshots/q2a_code.jpg)

![תוצאה](screenshots/q2a_result.jpg)

**צורה ב: JOIN עם טבלה נגזרת**

```sql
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
```

![קוד והרצה](screenshots/q2b_code.jpg)

![תוצאה](screenshots/q2b_result.jpg)

**הסבר יעילות:** בצורה א' סינון עם IN, ובצורה ב' אותה קבוצה מחוברת כטבלה נגזרת. PostgreSQL הופך לרוב את שתיהן לתוכנית דומה (semi-join מול join), ולכן ההבדל קטן. התוצאות זהות, וזמני הריצה בצילומים.

### שאילתה 3
ציוד שהאחריות שלו מסתיימת בשנה הקרובה ואין לו קריאה פתוחה בעדיפות גבוהה/קריטית (מסך מלאי ציוד). שאילתה כפולה.

**צורה א: LEFT JOIN ... IS NULL**

```sql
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
```

![קוד והרצה](screenshots/q3a_code.jpg)

![תוצאה](screenshots/q3a_result.jpg)

**צורה ב: NOT EXISTS**

```sql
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
```

![קוד והרצה](screenshots/q3b_code.jpg)

![תוצאה](screenshots/q3b_result.jpg)

**הסבר יעילות:** LEFT JOIN עם IS NULL מחבר את כל הקריאות ואז מסנן החוצה, ו-NOT EXISTS נעצר ברגע שנמצאה קריאה מתאימה אחת (anti-join). התוצאות זהות, וזמני הריצה בצילומים.

### שאילתה 4
רישיונות תוכנה שפוקעים בשנה הקרובה ומותקנים על 3 מחשבים לפחות, עם מושבים תפוסים וחופשיים (מסך רישיונות). שאילתה כפולה.

**צורה א: JOIN + GROUP BY + HAVING**

```sql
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
```

![קוד והרצה](screenshots/q4a_code.jpg)

![תוצאה](screenshots/q4a_result.jpg)

**צורה ב: תת-שאילתה מתואמת**

```sql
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
```

![קוד והרצה](screenshots/q4b_code.jpg)

![תוצאה](screenshots/q4b_result.jpg)

**הסבר יעילות:** צורה א' מקבצת את ההתקנות פעם אחת. צורה ב' מריצה תת-שאילתה מתואמת לכל רישיון, ולכן יקרה יותר כשיש הרבה רישיונות. התוצאות זהות, וזמני הריצה בצילומים.

### שאילתה 5
סטטיסטיקה חודשית (שנה וחודש): כמה קריאות נפתחו, כמה מהן נסגרו, כמה קריטיות וממוצע ימים עד סגירה (EXTRACT). מסך לוח הקריאות.

```sql
SELECT EXTRACT(YEAR  FROM t.opened_date)::INT                   AS year,
       EXTRACT(MONTH FROM t.opened_date)::INT                   AS month,
       COUNT(*)                                                 AS opened,
       COUNT(t.closed_date)                                     AS closed,
       COUNT(*) FILTER (WHERE t.priority_id = 4)                AS critical,
       ROUND(AVG(t.closed_date - t.opened_date), 1)             AS avg_days_to_close
FROM support_ticket t
GROUP BY EXTRACT(YEAR FROM t.opened_date), EXTRACT(MONTH FROM t.opened_date)
ORDER BY year, month;
```

![קוד והרצה](screenshots/q5_code.jpg)

![תוצאה](screenshots/q5_result.jpg)

### שאילתה 6
10 האנשים שפתחו הכי הרבה קריאות, עם התפקיד (סטודנט/איש צוות), פרט על התפקיד ותאריך הקריאה האחרונה שלהם. מסך לוח הקריאות.

```sql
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
```

![קוד והרצה](screenshots/q6_code.jpg)

![תוצאה](screenshots/q6_result.jpg)

### שאילתה 7
סיכום ציוד לפי סוג ובניין (לפחות 3 פריטים): כמות, סך מחירים, מחיר ממוצע ותאריך הרכישה האחרון. מסך מלאי ציוד.

```sql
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
```

![קוד והרצה](screenshots/q7_code.jpg)

![תוצאה](screenshots/q7_result.jpg)

### שאילתה 8
כל הפרטים על קריאה אחת (מספר 94): עדיפות, סטטוס, מבקש, טכנאי, הציוד הקשור (סוג וחדר) ומספר העדכונים. מסך פרטי קריאה.

```sql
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
```

![קוד והרצה](screenshots/q8_code.jpg)

![תוצאה](screenshots/q8_result.jpg)

## 2. שאילתות DELETE

לכל מחיקה: מצב לפני, הרצה (מספר שורות שנמחקו) ומצב אחרי. מחיקות ה-CASCADE/SET NULL נובעות מהגדרות המפתחות הזרים בסכמה.

### DELETE 1
מחיקת קריאות נמוכות שנסגרו לפני יותר משנתיים ויש להן עדכון אחד בלבד (878 שורות).

שאילתת בדיקה (לפני):
```sql
SELECT COUNT(*) AS tickets_to_delete
FROM support_ticket t
WHERE t.status_id = 4
  AND t.closed_date < CURRENT_DATE - INTERVAL '2 years'
  AND t.priority_id = 1
  AND NOT EXISTS (SELECT 1 FROM ticket_update u WHERE u.ticket_id = t.ticket_id AND u.update_no > 1);
```
![לפני](screenshots/delete1_before.jpg)

המחיקה:
```sql
DELETE FROM support_ticket t
WHERE t.status_id = 4
  AND t.closed_date < CURRENT_DATE - INTERVAL '2 years'
  AND t.priority_id = 1
  AND NOT EXISTS (SELECT 1 FROM ticket_update u WHERE u.ticket_id = t.ticket_id AND u.update_no > 1);
```
![הרצה](screenshots/delete1_run.jpg)

מצב אחרי:
![אחרי](screenshots/delete1_after.jpg)

### DELETE 2
מחיקת ציוד בסטטוס 'הוצא משימוש' שהאחריות שלו הסתיימה לפני יותר משנה (או שאין אחריות) ואין עליו קריאה קריטית פתוחה (15 שורות).

שאילתת בדיקה (לפני):
```sql
SELECT a.asset_id, a.serial_number, a.model, a.warranty_end_date
FROM asset a
WHERE a.status_id = 4
  AND (a.warranty_end_date IS NULL OR a.warranty_end_date < CURRENT_DATE - INTERVAL '1 year')
  AND NOT EXISTS (SELECT 1 FROM support_ticket t
                  WHERE t.asset_id = a.asset_id AND t.priority_id = 4 AND t.status_id <> 4)
ORDER BY a.asset_id;
```
![לפני](screenshots/delete2_before.jpg)

המחיקה:
```sql
DELETE FROM asset a
WHERE a.status_id = 4
  AND (a.warranty_end_date IS NULL OR a.warranty_end_date < CURRENT_DATE - INTERVAL '1 year')
  AND NOT EXISTS (SELECT 1 FROM support_ticket t
                  WHERE t.asset_id = a.asset_id AND t.priority_id = 4 AND t.status_id <> 4);
```
![הרצה](screenshots/delete2_run.jpg)

מצב אחרי:
![אחרי](screenshots/delete2_after.jpg)

### DELETE 3
מחיקת רישיונות שפג תוקפם ולא הותקנו אף פעם (18 שורות).

שאילתת בדיקה (לפני):
```sql
SELECT l.license_id, l.product_name, l.vendor, l.expiry_date, l.seats
FROM software_license l
WHERE l.expiry_date < CURRENT_DATE
  AND NOT EXISTS (SELECT 1 FROM license_install i WHERE i.license_id = l.license_id)
ORDER BY l.license_id;
```
![לפני](screenshots/delete3_before.jpg)

המחיקה:
```sql
DELETE FROM software_license l
WHERE l.expiry_date < CURRENT_DATE
  AND NOT EXISTS (SELECT 1 FROM license_install i WHERE i.license_id = l.license_id);
```
![הרצה](screenshots/delete3_run.jpg)

מצב אחרי:
![אחרי](screenshots/delete3_after.jpg)

## 3. שאילתות UPDATE

### UPDATE 1
העלאת עדיפות לקריטית לקריאות High פתוחות שנפתחו לפני יותר משנה ולא טופלו (304 שורות).

מצב לפני:
![לפני](screenshots/update1_before.jpg)

העדכון:
```sql
UPDATE support_ticket t
SET priority_id = 4
WHERE t.status_id = 1
  AND t.priority_id = 3
  AND t.opened_date < CURRENT_DATE - INTERVAL '1 year'
  AND NOT EXISTS (SELECT 1 FROM ticket_update u WHERE u.ticket_id = t.ticket_id AND u.update_no > 1);
```
![הרצה](screenshots/update1_run.jpg)

מצב אחרי:
![אחרי](screenshots/update1_after.jpg)

### UPDATE 2
שיוך קריאות קריטיות פתוחות שאינן משויכות לטכנאי עם הכי מעט קריאות פתוחות (346 שורות).

מצב לפני:
![לפני](screenshots/update2_before.jpg)

העדכון:
```sql
UPDATE support_ticket
SET assigned_to = (SELECT s.person_id
                   FROM staff s
                   LEFT JOIN support_ticket o ON o.assigned_to = s.person_id AND o.status_id <> 4
                   WHERE s.is_it_technician
                   GROUP BY s.person_id
                   ORDER BY COUNT(o.ticket_id), s.person_id
                   LIMIT 1)
WHERE assigned_to IS NULL AND priority_id = 4 AND status_id <> 4;
```
![הרצה](screenshots/update2_run.jpg)

מצב אחרי:
![אחרי](screenshots/update2_after.jpg)

### UPDATE 3
סימון ציוד ישן במחסן (נרכש לפני יותר מ-5 שנים, אחריות הסתיימה לפני יותר משנה) כמוצא משימוש (23 שורות).

מצב לפני:
![לפני](screenshots/update3_before.jpg)

העדכון:
```sql
UPDATE asset
SET status_id = 4
WHERE status_id = 2
  AND purchase_date < CURRENT_DATE - INTERVAL '5 years'
  AND warranty_end_date < CURRENT_DATE - INTERVAL '1 year';
```
![הרצה](screenshots/update3_run.jpg)

מצב אחרי:
![אחרי](screenshots/update3_after.jpg)

## 4. Rollback ו-Commit

### Rollback
העלאת מחיר של כל השרתים ב-10% בתוך טרנזקציה, בדיקה שהשינוי נראה בתוך הטרנזקציה, ואז ROLLBACK והחזרה למצב המקורי (סכום המחירים: 649,607.57 → 714,568.35 → 649,607.57).

```sql
BEGIN;
UPDATE asset SET price = ROUND(price * 1.10, 2) WHERE type_id = 3;
-- SELECT SUM(price) ... (בתוך הטרנזקציה)
ROLLBACK;
```

![לפני](screenshots/rollback1_before.jpg)

![BEGIN והעדכון](screenshots/rollback2_update_in_tx.jpg)

![בתוך הטרנזקציה](screenshots/rollback3_inside_tx.jpg)

![ROLLBACK](screenshots/rollback4_rollback.jpg)

![אחרי ה-ROLLBACK](screenshots/rollback5_after.jpg)


### Commit
הוספת 10 מושבים לרישיונות Oracle בטרנזקציה ו-COMMIT (סך המושבים: 1,955 → 2,085). השינוי נשאר גם אחרי סיום הטרנזקציה. לאחר ההדגמה הוחזר ידנית למצב המקורי (`seats - 10`).

```sql
BEGIN;
UPDATE software_license SET seats = seats + 10 WHERE vendor = 'Oracle';
COMMIT;
```

![לפני](screenshots/commit1_before.jpg)

![BEGIN, UPDATE ו-COMMIT](screenshots/commit2_commit.jpg)

![אחרי ה-COMMIT](screenshots/commit3_after.jpg)

## 5. אילוצים (ALTER TABLE)

לכל אילוץ: פקודת ה-ALTER, וניסיון הכנסה שמפר אותו ומחזיר שגיאה.

### אילוץ 1
אין תאריך לידה בעתיד או לפני 1900 (`person`).

```sql
ALTER TABLE person ADD CONSTRAINT chk_person_birth_date
  CHECK (birth_date >= DATE '1900-01-01' AND birth_date <= CURRENT_DATE);
```
![ALTER](screenshots/constraint1_alter.jpg)
![הפרת האילוץ – שגיאה](screenshots/constraint1_violation.jpg)

### אילוץ 2
קריאה סגורה (סטטוס 4) אם ורק אם יש לה תאריך סגירה (`support_ticket`).

```sql
ALTER TABLE support_ticket ADD CONSTRAINT chk_ticket_closed_matches_status
  CHECK ((status_id = 4) = (closed_date IS NOT NULL));
```
![ALTER](screenshots/constraint2_alter.jpg)
![הפרת האילוץ – שגיאה](screenshots/constraint2_violation.jpg)

### אילוץ 3
הערת עדכון חייבת להכיל לפחות 10 תווים (`ticket_update`).

```sql
ALTER TABLE ticket_update ADD CONSTRAINT chk_update_note_length
  CHECK (CHAR_LENGTH(TRIM(note)) >= 10);
```
![ALTER](screenshots/constraint3_alter.jpg)
![הפרת האילוץ – שגיאה](screenshots/constraint3_violation.jpg)

אחרי שחזור המסד הורצו שלושת ה-ALTER מחדש כדי שהאילוצים יופיעו בגיבוי:

![ALTER](screenshots/constraints_reapplied.jpg)
![אימות](screenshots/constraints_verify.jpg)

## 6. אינדקסים

בכל אינדקס: `EXPLAIN ANALYZE` לפני, יצירת האינדקס, ו-`EXPLAIN ANALYZE` אחרי. הזמנים מתוך שורת Execution Time (ריצה חמה, אחרי הריצה הראשונה).

### אינדקס 1
`idx_ticket_opened_date` על `support_ticket(opened_date)` – קריאות שנפתחו בשבוע מסוים.

זמן ריצה: **1.102 ms → 0.152 ms**. Seq Scan → Bitmap Index Scan. במקום לעבור על כל 19,122 הקריאות קוראים רק את הטווח הרלוונטי.

לפני:
![לפני](screenshots/index1_before.jpg)

יצירה:
![יצירה](screenshots/index1_create.jpg)

אחרי:
![אחרי](screenshots/index1_after.jpg)

### אינדקס 2
`idx_ticket_assigned_status` על `support_ticket(assigned_to, status_id)` – קריאות פתוחות של טכנאי.

זמן ריצה: **1.464 ms → 0.068 ms**. Seq Scan → Bitmap Index Scan. אינדקס דו-עמודתי מתאים לתנאי השוויון על שתי העמודות.

לפני:
![לפני](screenshots/index2_before.jpg)

יצירה:
![יצירה](screenshots/index2_create.jpg)

אחרי:
![אחרי](screenshots/index2_after.jpg)

### אינדקס 3
`idx_update_author` על `ticket_update(author_id)` – עדכונים של כותב מסוים (מפתח זר ללא אינדקס).

זמן ריצה: **1.284 ms → 0.260 ms**. Seq Scan → Bitmap Index Scan; המיון לפי update_date נשאר אבל על מעט שורות.

לפני:
![לפני](screenshots/index3_before.jpg)

יצירה:
![יצירה](screenshots/index3_create.jpg)

אחרי:
![אחרי](screenshots/index3_after.jpg)

## גיבוי

`backup2` – גיבוי של `project_db` אחרי כל שינויי שלב ב' (כולל האילוצים והאינדקסים).
