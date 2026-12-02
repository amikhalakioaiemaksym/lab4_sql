-- Лабораторна робота. Варіант 17: видача кредитів
SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
USE credit_bank_lab2;

-- ---------------------------------------------------------
-- 1. Найменша й найбільша сума кредиту та ставка (4 стовпці, 1 рядок)
-- ---------------------------------------------------------
SELECT
    MIN(c.amount)      AS `Мін. сума кредиту`,
    MAX(c.amount)      AS `Макс. сума кредиту`,
    MIN(t.annual_rate) AS `Мін. ставка, %`,
    MAX(t.annual_rate) AS `Макс. ставка, %`
FROM credit c
JOIN credit_type t ON t.credit_type_id = c.credit_type_id;

-- ---------------------------------------------------------
-- 2. Кількість кредитів, кредитів із заповненим видом, різних видів
-- ---------------------------------------------------------
SELECT
    COUNT(*)                         AS `Усього кредитів`,
    COUNT(credit_type_id)            AS `Із заповненим видом`,
    COUNT(DISTINCT credit_type_id)   AS `Різних видів`
FROM credit;

SELECT
    COUNT(*)              AS `Усього клієнтів`,
    COUNT(phone)          AS `Із заповненим телефоном`,
    COUNT(DISTINCT phone) AS `Різних телефонів`
FROM client;

-- ---------------------------------------------------------
-- 3. Середня сума, середня ставка та їх відношення
-- ---------------------------------------------------------
SELECT
    ROUND(AVG(c.amount), 2)                     AS `Середня сума`,
    ROUND(AVG(t.annual_rate), 2)                AS `Середня ставка, %`,
    ROUND(AVG(c.amount) / AVG(t.annual_rate), 2) AS `Відношення суми до ставки`
FROM credit c
JOIN credit_type t ON t.credit_type_id = c.credit_type_id;

-- ---------------------------------------------------------
-- 4. Для кожного виду: сума кредитів і найбільша ставка
-- ---------------------------------------------------------
SELECT
    t.name             AS `Вид кредиту`,
    SUM(c.amount)      AS `Сума кредитів`,
    MAX(t.annual_rate) AS `Найбільша ставка, %`
FROM credit c
JOIN credit_type t ON t.credit_type_id = c.credit_type_id
GROUP BY t.credit_type_id, t.name
ORDER BY t.name;

-- ---------------------------------------------------------
-- 5. Кількість кредитів за роком видачі
-- ---------------------------------------------------------
SELECT
    YEAR(issue_date) AS `Рік видачі`,
    COUNT(*)         AS `Кількість кредитів`
FROM credit
GROUP BY YEAR(issue_date)
ORDER BY `Рік видачі`;

-- ---------------------------------------------------------
-- 6. Для кожного виду: кількість і сума кредитів, сума яких у діапазоні.
-- Фільтр WHERE діє до групування (відбираються окремі кредити).
-- ---------------------------------------------------------
SET @min_amount = 50000, @max_amount = 500000;

SELECT
    t.name        AS `Вид кредиту`,
    COUNT(*)      AS `Кількість кредитів`,
    SUM(c.amount) AS `Сума кредитів`
FROM credit c
JOIN credit_type t ON t.credit_type_id = c.credit_type_id
WHERE c.amount BETWEEN @min_amount AND @max_amount
GROUP BY t.credit_type_id, t.name
ORDER BY t.name;

-- ---------------------------------------------------------
-- 7. Для кожного виду: сума кредитів, якщо вона в діапазоні.
-- Фільтр HAVING діє після групування (відбираються групи).
-- ---------------------------------------------------------
SET @min_total = 100000, @max_total = 1000000;

SELECT
    t.name        AS `Вид кредиту`,
    SUM(c.amount) AS `Сума кредитів`
FROM credit c
JOIN credit_type t ON t.credit_type_id = c.credit_type_id
GROUP BY t.credit_type_id, t.name
HAVING SUM(c.amount) BETWEEN @min_total AND @max_total
ORDER BY t.name;

-- ---------------------------------------------------------
-- 8. Сума за кредитами зі ставкою поза діапазоном; групи із сумою
--    більшою за вказану; за спаданням суми
-- ---------------------------------------------------------
SET @rate_from = 13, @rate_to = 18, @min_group_sum = 300000;

SELECT
    t.name        AS `Вид кредиту`,
    SUM(c.amount) AS `Сума кредитів`
FROM credit c
JOIN credit_type t ON t.credit_type_id = c.credit_type_id
WHERE t.annual_rate NOT BETWEEN @rate_from AND @rate_to
GROUP BY t.credit_type_id, t.name
HAVING SUM(c.amount) > @min_group_sum
ORDER BY SUM(c.amount) DESC;

-- ---------------------------------------------------------
-- 9. Для кожного виду: кількість кредитів, загальна сума, кількість
--    погашених із простроченням і їх частка (% від виданих кредитів виду).
-- Погашений із простроченням: сплачено повну суму, а дата останнього
-- платежу пізніша за планову дату повернення (видача + термін у днях).
-- ---------------------------------------------------------
SET @min_share = 20;

SELECT
    t.name                    AS `Вид кредиту`,
    COUNT(*)                  AS `Кількість кредитів`,
    SUM(s.amount)             AS `Загальна сума`,
    SUM(s.repaid_late)        AS `Погашено з простроченням`,
    ROUND(100 * SUM(s.repaid_late) / COUNT(*), 2) AS `Частка, %`
FROM (
    SELECT
        c.credit_id,
        c.credit_type_id,
        c.amount,
        CASE WHEN COALESCE(SUM(r.payment_amount), 0) >= c.amount
              AND MAX(r.payment_date) >
                  DATE_ADD(c.issue_date, INTERVAL ct.term_days DAY)
             THEN 1 ELSE 0 END AS repaid_late
    FROM credit c
    JOIN credit_type ct   ON ct.credit_type_id = c.credit_type_id
    LEFT JOIN repayment r ON r.credit_id = c.credit_id
    GROUP BY c.credit_id, c.credit_type_id, c.amount, c.issue_date, ct.term_days
) AS s
JOIN credit_type t ON t.credit_type_id = s.credit_type_id
GROUP BY t.credit_type_id, t.name
HAVING 100 * SUM(s.repaid_late) / COUNT(*) > @min_share
ORDER BY `Частка, %` DESC;
