-- Test queries. Run: psql -h <server> -p $PG_PORT -U admin -d app -f queries.sql
\timing on

-- 1. Row count (round trip + sanity: expect 10000)
SELECT count(*) FROM lab.orders;

-- 2. Revenue by country, excluding cancelled
SELECT country, count(*) AS orders, round(sum(qty * unit_price), 2) AS revenue
FROM lab.orders
WHERE status <> 'cancelled'
GROUP BY country
ORDER BY revenue DESC;

-- 3. Monthly revenue
SELECT date_trunc('month', created_at)::date AS month, round(sum(qty * unit_price), 2) AS revenue
FROM lab.orders
WHERE status <> 'cancelled'
GROUP BY 1
ORDER BY 1;

-- 4. Top 10 customers by spend
SELECT customer, count(*) AS orders, round(sum(qty * unit_price), 2) AS spend
FROM lab.orders
WHERE status <> 'cancelled'
GROUP BY customer
ORDER BY spend DESC
LIMIT 10;

-- 5. Best product per country (window function)
SELECT country, product, units
FROM (
    SELECT country, product, sum(qty) AS units,
           rank() OVER (PARTITION BY country ORDER BY sum(qty) DESC) AS rnk
    FROM lab.orders
    GROUP BY country, product
) t
WHERE rnk = 1
ORDER BY country;

-- 6. Index lookup: one customer's latest orders
EXPLAIN ANALYZE
SELECT * FROM lab.orders WHERE customer = 'customer_042' ORDER BY created_at DESC LIMIT 5;

-- 7. Large result transfer (10k rows over the tunnel)
SELECT * FROM lab.orders;
