-- CarryBee delivery analysis: data checks and six answers (MySQL 8.0)
USE carrybee;

-- @check
-- Data check: repeated business records and blank values.
-- The primary keys already reject repeated IDs, so this looks for two orders
-- with the same customer, route and pickup time, and for empty text fields.
SELECT (SELECT COUNT(*) FROM orders)                                   AS orders_loaded,
       (SELECT COUNT(*) FROM order_logs)                               AS logs_loaded,
       (SELECT COUNT(*)
        FROM (SELECT 1
              FROM orders
              GROUP BY customer_id, pickup_city, delivery_city, order_pickup_date
              HAVING COUNT(*) > 1) AS d)                               AS repeated_orders,
       (SELECT COUNT(*) FROM orders
        WHERE TRIM(order_status) = '' OR TRIM(pickup_city) = ''
           OR TRIM(delivery_city) = '')                                AS blank_order_fields,
       (SELECT COUNT(*) FROM orders
        WHERE order_delivery_date < order_pickup_date)                 AS closed_before_pickup;

-- @q1
-- Q1. Delivery performance: success rate, average daily return ratio, SLA breaches.
-- MySQL treats a true condition as 1, so AVG(condition) is a share of rows.
WITH order_age AS (
    SELECT order_status,
           DATE(order_delivery_date)                                        AS delivery_day,
           TIMESTAMPDIFF(SECOND, order_pickup_date, order_delivery_date)    AS age_seconds,
           IF(pickup_city = delivery_city, 24, 48) * 3600                   AS limit_seconds
    FROM orders
),
daily AS (
    SELECT delivery_day, AVG(order_status = 'Return') AS return_ratio
    FROM order_age
    GROUP BY delivery_day
)
SELECT COUNT(*)                                                             AS total_orders,
       SUM(order_status = 'Delivery')                                       AS delivered_orders,
       ROUND(100 * AVG(order_status = 'Delivery'), 2)                       AS success_rate_pct,
       (SELECT ROUND(100 * AVG(return_ratio), 2) FROM daily)                AS avg_daily_return_ratio_pct,
       SUM(age_seconds > limit_seconds)                                     AS sla_breached_orders,
       SUM(age_seconds > limit_seconds AND limit_seconds = 24 * 3600)       AS breached_same_city,
       SUM(age_seconds > limit_seconds AND limit_seconds = 48 * 3600)       AS breached_different_city
FROM order_age;

-- @q2
-- Q2. Customers with more than one order in the latest seven-day period.
-- "Placed" covers every order, whatever its final status.
-- The period is the 7 x 24 hours that end at the latest order_delivery_date.
WITH recent AS (
    SELECT customer_id, COUNT(*) AS order_count
    FROM orders
    WHERE order_delivery_date > (SELECT MAX(order_delivery_date) FROM orders) - INTERVAL 7 DAY
    GROUP BY customer_id
    HAVING COUNT(*) > 1
)
SELECT customer_id,
       order_count,
       COUNT(*) OVER () AS repeat_customers
FROM recent
ORDER BY order_count DESC, customer_id;

-- @q3
-- Q3. Customers whose delivery city differs from their registered city.
-- The city is the last part of "Area, Zone, City". TRIM removes the space before it.
-- One row per customer, with all their other delivery cities in one column.
WITH registered AS (
    SELECT id AS customer_id, TRIM(SUBSTRING_INDEX(address, ',', -1)) AS registered_city
    FROM customers
)
SELECT r.customer_id,
       r.registered_city,
       GROUP_CONCAT(DISTINCT o.delivery_city ORDER BY o.delivery_city SEPARATOR ', ') AS delivery_city,
       COUNT(*) OVER () AS mismatch_customers
FROM registered AS r
JOIN orders AS o ON o.customer_id = r.customer_id
WHERE o.delivery_city <> r.registered_city
GROUP BY r.customer_id, r.registered_city
ORDER BY r.customer_id;

-- @q4
-- Q4. Top three delivery men in each delivery city, keeping ties at third place.
-- RANK gives equal counts the same position and keeps everyone up to position 3.
WITH delivered AS (
    SELECT o.delivery_city, d.id AS delivery_man_id, d.name AS delivery_man_name,
           COUNT(*) AS delivered_orders
    FROM orders AS o
    JOIN delivery_men AS d ON d.id = o.delivery_man_id
    WHERE o.order_status = 'Delivery'
    GROUP BY o.delivery_city, d.id, d.name
),
ranked AS (
    SELECT delivered.*,
           RANK() OVER (PARTITION BY delivery_city ORDER BY delivered_orders DESC) AS position_in_city
    FROM delivered
)
SELECT delivery_city, position_in_city, delivery_man_id, delivery_man_name, delivered_orders
FROM ranked
WHERE position_in_city <= 3
ORDER BY delivery_city, position_in_city, delivery_man_id;

-- @q5
-- Q5. Delivery men with tenure over 30 days and return ratio over 20%.
-- Tenure counts calendar days up to the latest order_delivery_date.
SELECT d.id                                                                    AS delivery_man_id,
       d.name                                                                  AS delivery_man_name,
       d.working_area,
       DATEDIFF((SELECT MAX(order_delivery_date) FROM orders), d.joining_date) AS tenure_days,
       COUNT(*)                                                                AS total_orders,
       SUM(o.order_status = 'Return')                                          AS returned_orders,
       ROUND(100 * SUM(o.order_status = 'Return') / COUNT(*), 2)               AS return_ratio_pct
FROM delivery_men AS d
JOIN orders AS o ON o.delivery_man_id = d.id
GROUP BY d.id, d.name, d.working_area, d.joining_date
HAVING tenure_days > 30
   AND SUM(o.order_status = 'Return') / COUNT(*) > 0.20
ORDER BY return_ratio_pct DESC, d.id;

-- @q6
-- Q6. Orders with a City Change event in the logs.
-- The event is a 'Hold' row whose description holds the old city, new city and reason.
SELECT o.order_id,
       SUBSTRING_INDEX(l.description, 'Reason: ', -1)                                      AS city_change_reason,
       o.order_status                                                                      AS final_status,
       ROUND(TIMESTAMPDIFF(SECOND, o.order_pickup_date, o.order_delivery_date) / 3600, 2)  AS aging_hours,
       IF(TIMESTAMPDIFF(SECOND, o.order_pickup_date, o.order_delivery_date)
          > IF(o.pickup_city = o.delivery_city, 24, 48) * 3600, 'Yes', 'No')               AS sla_breached
FROM order_logs AS l
JOIN orders AS o ON o.order_id = l.order_id
WHERE l.description LIKE '%City Change%'
ORDER BY o.order_id;

-- @q6sum
-- Q6 total. DISTINCT protects the count if an order ever has two City Change rows.
SELECT COUNT(DISTINCT o.order_id)                                                   AS city_change_orders,
       COUNT(DISTINCT CASE WHEN o.order_status = 'Return' THEN o.order_id END)      AS returned_orders
FROM order_logs AS l
JOIN orders AS o ON o.order_id = l.order_id
WHERE l.description LIKE '%City Change%';
