-- BrightCart sales analysis for calendar year 2025.
-- Revenue questions use completed orders only.
-- A cancelled order was never paid, so it is not revenue.
--
-- Revenue  = quantity * unit_price
-- Profit   = quantity * (unit_price - unit_cost)
-- Margin   = profit / revenue


-- Q1. How many orders were completed, and how many were cancelled?
-- Check the data before trusting a metric.
SELECT
    status,
    COUNT(*) AS orders
FROM orders
GROUP BY status
ORDER BY orders DESC;


-- Q2. Monthly revenue, order count, and average order value
-- Is the store growing, and is that because of more orders or bigger orders?
SELECT
    strftime('%Y-%m', o.order_date) AS month,
    COUNT(DISTINCT o.order_id) AS orders,
    ROUND(SUM(oi.quantity * oi.unit_price), 2) AS revenue,
    ROUND(SUM(oi.quantity * oi.unit_price) / COUNT(DISTINCT o.order_id), 2) AS avg_order_value
FROM orders AS o
JOIN order_items AS oi ON oi.order_id = o.order_id
WHERE o.status = 'completed'
GROUP BY month
ORDER BY month;


-- Q3. Month-over-month revenue growth
-- LAG reads the previous row. The first month has no previous month, so growth is blank.
WITH monthly_revenue AS (
    SELECT
        strftime('%Y-%m', o.order_date) AS month,
        SUM(oi.quantity * oi.unit_price) AS revenue
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id = o.order_id
    WHERE o.status = 'completed'
    GROUP BY month
)
SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(LAG(revenue) OVER (ORDER BY month), 2) AS previous_month_revenue,
    ROUND(
        100.0 * (revenue - LAG(revenue) OVER (ORDER BY month))
        / LAG(revenue) OVER (ORDER BY month),
        1
    ) AS growth_pct
FROM monthly_revenue
ORDER BY month;


-- Q4. Revenue, profit, and margin by category
-- A category can lead in revenue and still be a weak place to put more stock
-- if the margin is thin.
SELECT
    p.category,
    ROUND(SUM(oi.quantity * oi.unit_price), 2) AS revenue,
    ROUND(SUM(oi.quantity * (oi.unit_price - p.unit_cost)), 2) AS profit,
    ROUND(
        100.0 * SUM(oi.quantity * (oi.unit_price - p.unit_cost))
        / SUM(oi.quantity * oi.unit_price),
        1
    ) AS margin_pct
FROM orders AS o
JOIN order_items AS oi ON oi.order_id = o.order_id
JOIN products AS p ON p.product_id = oi.product_id
WHERE o.status = 'completed'
GROUP BY p.category
ORDER BY revenue DESC;


-- Q5. Top 5 products by revenue
SELECT
    p.product_name,
    p.category,
    SUM(oi.quantity) AS units_sold,
    ROUND(SUM(oi.quantity * oi.unit_price), 2) AS revenue,
    ROUND(
        100.0 * SUM(oi.quantity * (oi.unit_price - p.unit_cost))
        / SUM(oi.quantity * oi.unit_price),
        1
    ) AS margin_pct
FROM orders AS o
JOIN order_items AS oi ON oi.order_id = o.order_id
JOIN products AS p ON p.product_id = oi.product_id
WHERE o.status = 'completed'
GROUP BY p.product_id
ORDER BY revenue DESC
LIMIT 5;


-- Q6. Repeat customers vs one-time customers
-- Repeat means two or more completed orders.
-- This is the main business question: who actually keeps the store going?
WITH order_revenue AS (
    SELECT
        o.order_id,
        o.customer_id,
        SUM(oi.quantity * oi.unit_price) AS revenue
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id = o.order_id
    WHERE o.status = 'completed'
    GROUP BY o.order_id
),
customer_spend AS (
    SELECT
        customer_id,
        COUNT(*) AS orders,
        SUM(revenue) AS revenue
    FROM order_revenue
    GROUP BY customer_id
)
SELECT
    CASE
        WHEN orders >= 2 THEN 'repeat'
        ELSE 'one-time'
    END AS customer_type,
    COUNT(*) AS customers,
    SUM(orders) AS orders,
    ROUND(SUM(revenue), 2) AS revenue,
    ROUND(
        100.0 * SUM(revenue) / (SELECT SUM(revenue) FROM customer_spend),
        1
    ) AS revenue_pct
FROM customer_spend
GROUP BY customer_type
ORDER BY revenue DESC;


-- Q7. Revenue by city
-- Customer count and revenue can tell different stories.
-- A city can win because a few people order often.
SELECT
    c.city,
    c.state,
    COUNT(DISTINCT c.customer_id) AS customers,
    COUNT(DISTINCT o.order_id) AS orders,
    ROUND(SUM(oi.quantity * oi.unit_price), 2) AS revenue
FROM customers AS c
JOIN orders AS o ON o.customer_id = c.customer_id
JOIN order_items AS oi ON oi.order_id = o.order_id
WHERE o.status = 'completed'
GROUP BY c.city, c.state
ORDER BY revenue DESC;


-- Q8. Which top seller has the weakest margin?
-- Look only at the five products that bring in the most revenue,
-- then sort those five by margin. The action item is usually here.
WITH product_sales AS (
    SELECT
        p.product_name,
        p.category,
        SUM(oi.quantity * oi.unit_price) AS revenue,
        SUM(oi.quantity * (oi.unit_price - p.unit_cost)) AS profit
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id = o.order_id
    JOIN products AS p ON p.product_id = oi.product_id
    WHERE o.status = 'completed'
    GROUP BY p.product_id
),
top_products AS (
    SELECT
        product_name,
        category,
        revenue,
        profit,
        ROW_NUMBER() OVER (ORDER BY revenue DESC) AS revenue_rank
    FROM product_sales
)
SELECT
    revenue_rank,
    product_name,
    category,
    ROUND(revenue, 2) AS revenue,
    ROUND(100.0 * profit / revenue, 1) AS margin_pct
FROM top_products
WHERE revenue_rank <= 5
ORDER BY margin_pct ASC;


-- Q9. Top 5 customers by spend
-- RANK gives the same number to ties. This store has no tie at the top.
WITH customer_spend AS (
    SELECT
        c.first_name || ' ' || c.last_name AS customer_name,
        c.city,
        COUNT(DISTINCT o.order_id) AS orders,
        SUM(oi.quantity * oi.unit_price) AS revenue
    FROM customers AS c
    JOIN orders AS o ON o.customer_id = c.customer_id
    JOIN order_items AS oi ON oi.order_id = o.order_id
    WHERE o.status = 'completed'
    GROUP BY c.customer_id
)
SELECT
    RANK() OVER (ORDER BY revenue DESC) AS spend_rank,
    customer_name,
    city,
    orders,
    ROUND(revenue, 2) AS revenue
FROM customer_spend
ORDER BY spend_rank
LIMIT 5;
