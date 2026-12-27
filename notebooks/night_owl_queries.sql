-- Q1
SELECT COUNT(*) AS delivered_orders
FROM delivered_orders;

-- Q2
SELECT
    city_clean AS city,
    ROUND(SUM(net_gmv), 2) AS net_gmv
FROM delivered_orders
WHERE since_launch = TRUE
GROUP BY city_clean
ORDER BY net_gmv DESC;

-- Q3
SELECT
    COUNT(*) FILTER (WHERE time_band = 'night') AS night_orders,
    COUNT(*) AS total_orders,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE time_band = 'night')
        / COUNT(*),
        2
    ) AS night_share_pct
FROM delivered_orders
WHERE since_launch = TRUE;

-- Q4
SELECT
    time_band,
    COUNT(*) AS total_orders,
    ROUND(AVG(gmv), 2) AS avg_order_value
FROM delivered_orders
WHERE since_launch = TRUE
GROUP BY time_band
ORDER BY time_band;

-- Q5
SELECT
    time_band,
    COUNT(*) AS total_orders,
    COUNT(*) FILTER (
        WHERE delivered_minutes <= promised_minutes
    ) AS on_time_orders,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE delivered_minutes <= promised_minutes
        ) / COUNT(*),
        2
    ) AS on_time_pct
FROM delivered_orders
WHERE since_launch = TRUE
GROUP BY time_band
ORDER BY time_band;

-- Q6
WITH order_margin AS (
    SELECT
        d.time_band,
        0.22 * d.net_gmv + d.delivery_fee
            - 7 - r.rider_cost_per_order AS margin
    FROM delivered_orders d
    JOIN rider_costs r
      ON EXTRACT(HOUR FROM d.created_at_ist) = r.hour
    WHERE d.since_launch = TRUE
),
night_cost AS (
    SELECT
        COUNT(*) * 56 * 2300 AS fixed_cost
    FROM stores
    WHERE night_enabled = TRUE
)
SELECT
    time_band,
    COUNT(*) AS total_orders,
    ROUND(SUM(margin) -
        CASE WHEN time_band = 'night'
             THEN (SELECT fixed_cost FROM night_cost)
             ELSE 0 END, 2
    ) AS total_margin,
    ROUND((SUM(margin) -
        CASE WHEN time_band = 'night'
             THEN (SELECT fixed_cost FROM night_cost)
             ELSE 0 END) / COUNT(*), 2
    ) AS margin_per_order
FROM order_margin
GROUP BY time_band
ORDER BY time_band;

-- Q7
WITH city_margin AS (
    SELECT
        d.city_clean AS city,
        COUNT(*) AS night_orders,
        SUM(
            0.22 * d.net_gmv + d.delivery_fee
            - 7 - r.rider_cost_per_order
        ) AS margin_before_fixed
    FROM delivered_orders d
    JOIN rider_costs r
      ON EXTRACT(HOUR FROM d.created_at_ist) = r.hour
    WHERE d.since_launch = TRUE
      AND d.time_band = 'night'
    GROUP BY d.city_clean
),
city_cost AS (
    SELECT
        city,
        COUNT(*) * 56 * 2300 AS fixed_cost
    FROM stores
    WHERE night_enabled = TRUE
    GROUP BY city
)
SELECT
    m.city,
    m.night_orders,
    c.fixed_cost,
    ROUND(
        (m.margin_before_fixed - c.fixed_cost) / m.night_orders,
        2
    ) AS margin_per_night_order
FROM city_margin m
JOIN city_cost c ON m.city = c.city
ORDER BY margin_per_night_order ASC;

-- Q8
WITH customer_nights AS (
    SELECT
        customer_id,
        COUNT(*) AS night_orders
    FROM delivered_orders
    WHERE since_launch = TRUE
      AND time_band = 'night'
    GROUP BY customer_id
)
SELECT
    COUNT(*) AS night_customers,
    COUNT(*) FILTER (WHERE night_orders >= 2) AS repeat_customers,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE night_orders >= 2)
        / COUNT(*),
        2
    ) AS repeat_rate_pct
FROM customer_nights;

-- Q9
SELECT
    time_band,
    ROUND(SUM(gmv), 2) AS original_gmv,
    ROUND(SUM(gmv - net_gmv), 2) AS refunded_gmv,
    ROUND(
        100.0 * SUM(gmv - net_gmv) / SUM(gmv),
        2
    ) AS refund_rate_pct
FROM delivered_orders
WHERE since_launch = TRUE
GROUP BY time_band
ORDER BY time_band;

-- Q10
SELECT
    COUNT(*) AS raw_rows,
    COUNT(DISTINCT order_id) AS unique_order_ids,
    COUNT(*) - COUNT(DISTINCT order_id) AS duplicate_rows
FROM orders;

-- Q11
SELECT COUNT(*) AS utc_rows
FROM orders
WHERE source_system = 'legacy_pos';

-- Q12
SELECT
    experiment_group,
    COUNT(*) AS assigned_users,
    SUM(night_orders) AS night_orders,
    ROUND(AVG(night_orders), 4) AS orders_per_user
FROM experiment
GROUP BY experiment_group
ORDER BY experiment_group;