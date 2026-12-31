-- Extra analysis: where the hours between pickup and closing are spent (MySQL 8.0)
USE carrybee;

-- @stage
-- Each log row lasts until the next log row of the same order (LEAD).
-- Hours are averaged over all on-time or late orders, so the stages add up
-- to the average hours per order.
WITH timeline AS (
    SELECT order_id, current_status, log_creation_time,
           LEAD(log_creation_time) OVER (PARTITION BY order_id ORDER BY id) AS next_time
    FROM order_logs
),
timing AS (
    SELECT order_id,
           IF(TIMESTAMPDIFF(SECOND, order_pickup_date, order_delivery_date)
              > IF(pickup_city = delivery_city, 24, 48) * 3600, 1, 0) AS is_late
    FROM orders
)
SELECT t.current_status AS stage,
       ROUND(SUM(IF(g.is_late = 0, TIMESTAMPDIFF(SECOND, t.log_creation_time, t.next_time), 0)) / 3600
             / (SELECT SUM(is_late = 0) FROM timing), 1) AS on_time_hours,
       ROUND(SUM(IF(g.is_late = 1, TIMESTAMPDIFF(SECOND, t.log_creation_time, t.next_time), 0)) / 3600
             / (SELECT SUM(is_late = 1) FROM timing), 1) AS late_hours
FROM timeline AS t
JOIN timing AS g ON g.order_id = t.order_id
WHERE t.current_status IN ('Picked', 'In Transit', 'Hold', 'On the way to delivery')
GROUP BY t.current_status
ORDER BY FIELD(t.current_status, 'Picked', 'In Transit', 'Hold', 'On the way to delivery');

-- @hold
-- How many late orders would have been on time without their hold hours.
WITH timeline AS (
    SELECT order_id, current_status, log_creation_time,
           LEAD(log_creation_time) OVER (PARTITION BY order_id ORDER BY id) AS next_time
    FROM order_logs
),
held AS (
    SELECT order_id, SUM(TIMESTAMPDIFF(SECOND, log_creation_time, next_time)) AS hold_seconds
    FROM timeline
    WHERE current_status = 'Hold'
    GROUP BY order_id
),
age AS (
    SELECT h.order_id, h.hold_seconds,
           TIMESTAMPDIFF(SECOND, o.order_pickup_date, o.order_delivery_date) AS age_seconds,
           IF(o.pickup_city = o.delivery_city, 24, 48) * 3600                AS limit_seconds
    FROM held AS h
    JOIN orders AS o ON o.order_id = h.order_id
)
SELECT COUNT(*)                                                                    AS held_orders,
       ROUND(AVG(hold_seconds) / 3600, 1)                                          AS avg_hold_hours,
       SUM(age_seconds > limit_seconds)                                            AS late_held_orders,
       SUM(age_seconds > limit_seconds AND age_seconds - hold_seconds <= limit_seconds) AS on_time_without_hold
FROM age;

-- @band
-- Success rate by the number of hours an order took.
SELECT CASE WHEN hours_taken <= 12 THEN '0-12 h'  WHEN hours_taken <= 24 THEN '12-24 h'
            WHEN hours_taken <= 36 THEN '24-36 h' WHEN hours_taken <= 48 THEN '36-48 h'
            WHEN hours_taken <= 72 THEN '48-72 h' ELSE 'Over 72 h' END AS time_band,
       COUNT(*)                                                        AS orders,
       ROUND(100 * AVG(order_status = 'Delivery'), 1)                  AS success_rate_pct
FROM (SELECT order_status,
             TIMESTAMPDIFF(SECOND, order_pickup_date, order_delivery_date) / 3600 AS hours_taken
      FROM orders) AS t
GROUP BY time_band
ORDER BY MIN(hours_taken);
