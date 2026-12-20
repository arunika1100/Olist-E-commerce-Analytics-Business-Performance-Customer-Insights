CREATE OR REPLACE VIEW vw_delivery_review_analysis AS
SELECT
    CASE
        WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
        THEN 'Late Delivery'
        ELSE 'On-Time Delivery'
    END AS delivery_status,

    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(r.review_id) AS total_reviews,
    ROUND(AVG(r.review_score), 2) AS average_review_score

FROM orders o
JOIN reviews r
    ON o.order_id = r.order_id

WHERE o.order_status = 'delivered'
AND o.order_delivered_customer_date IS NOT NULL
AND o.order_estimated_delivery_date IS NOT NULL

GROUP BY delivery_status;

SELECT * FROM vw_delivery_review_analysis;

CREATE OR REPLACE VIEW vw_monthly_revenue AS
SELECT
    DATE_TRUNC('month', o.order_purchase_timestamp)::date AS month,
    ROUND(SUM(p.payment_value), 2) AS total_revenue,
    COUNT(DISTINCT o.order_id) AS total_orders
FROM orders o
JOIN payments p
    ON o.order_id = p.order_id
GROUP BY month
ORDER BY month;

SELECT * FROM vw_monthly_revenue;

CREATE OR REPLACE VIEW vw_category_performance AS
SELECT
    ct.product_category_name_english AS category,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    ROUND(SUM(oi.price), 2) AS total_sales,
    ROUND(AVG(oi.price), 2) AS average_product_price
FROM order_items oi
JOIN products p
    ON oi.product_id = p.product_id
JOIN product_category_name_translation ct
    ON p.product_category_name = ct.product_category_name
GROUP BY ct.product_category_name_english;

SELECT *
FROM vw_category_performance
ORDER BY total_sales DESC;

CREATE OR REPLACE VIEW vw_customer_retention AS
WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS order_count
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
)
SELECT
    COUNT(*) AS total_customers,
    COUNT(CASE WHEN order_count > 1 THEN 1 END) AS repeat_customers,
    COUNT(CASE WHEN order_count = 1 THEN 1 END) AS one_time_customers,
    ROUND(
        COUNT(CASE WHEN order_count > 1 THEN 1 END) * 100.0
        / COUNT(*), 2
    ) AS repeat_customer_rate
FROM customer_orders;

SELECT * FROM vw_customer_retention;

CREATE OR REPLACE VIEW vw_seller_performance AS
SELECT
    oi.seller_id,
    s.seller_city,
    s.seller_state,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    COUNT(*) AS total_products_sold,
    ROUND(SUM(oi.price), 2) AS total_sales,
    ROUND(AVG(oi.price), 2) AS average_product_price
FROM order_items oi
JOIN sellers s
    ON oi.seller_id = s.seller_id
GROUP BY
    oi.seller_id,
    s.seller_city,
    s.seller_state;

	SELECT *
FROM vw_seller_performance
ORDER BY total_sales DESC
LIMIT 10;

CREATE OR REPLACE VIEW vw_delivery_performance AS
SELECT
    COUNT(*) AS total_delivered_orders,

    COUNT(CASE
        WHEN order_delivered_customer_date > order_estimated_delivery_date
        THEN 1
    END) AS late_orders,

    COUNT(CASE
        WHEN order_delivered_customer_date <= order_estimated_delivery_date
        THEN 1
    END) AS on_time_orders,

    ROUND(
        AVG(EXTRACT(EPOCH FROM (
            order_delivered_customer_date - order_purchase_timestamp
        )) / 86400)::numeric, 2
    ) AS average_delivery_days,

    ROUND(
        COUNT(CASE
            WHEN order_delivered_customer_date > order_estimated_delivery_date
            THEN 1
        END) * 100.0 / COUNT(*), 2
    ) AS late_delivery_percentage

FROM orders
WHERE order_status = 'delivered'
AND order_delivered_customer_date IS NOT NULL
AND order_estimated_delivery_date IS NOT NULL;

SELECT * FROM vw_delivery_performance;

CREATE OR REPLACE VIEW vw_payment_analysis AS
SELECT
    payment_type,
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(payment_value), 2) AS total_payment_value,
    ROUND(AVG(payment_value), 2) AS average_payment_value
FROM payments
GROUP BY payment_type;

SELECT *
FROM vw_payment_analysis
ORDER BY total_payment_value DESC;

CREATE OR REPLACE VIEW vw_cancellation_analysis AS
SELECT
    COUNT(*) AS total_orders,

    COUNT(CASE
        WHEN order_status = 'canceled'
        THEN 1
    END) AS cancelled_orders,

    ROUND(
        COUNT(CASE
            WHEN order_status = 'canceled'
            THEN 1
        END) * 100.0 / COUNT(*), 2
    ) AS cancellation_rate

FROM orders;

SELECT * FROM vw_cancellation_analysis;

SELECT
    table_name AS view_name
FROM information_schema.views
WHERE table_schema = 'public'
AND table_name LIKE 'vw_%'
ORDER BY table_name;