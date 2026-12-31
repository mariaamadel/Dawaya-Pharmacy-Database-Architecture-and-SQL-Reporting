-- ============================================================================
-- queries.sql - Dawaya Pharmacy: the ten business questions
-- Target: PostgreSQL 14+ (fundamental SQL only: joins and aggregations, no
-- window functions and no CTEs, per the engagement constraints)
-- Every result below was produced against the loaded data (571 clean sale
-- lines, 281 transactions, 1 July - 30 September 2026).
-- ============================================================================


-- ============================================================================
-- PART 1 - FILTERING AND SORTING
-- ============================================================================

-- ---------------------------------------------------------------------------
-- Question 1: every product whose current unit price is above EGP 300, with
-- its category, most expensive first.
-- Returns 10 rows.
-- ---------------------------------------------------------------------------
SELECT
    P.product_name,
    C.category_name,
    P.current_unit_price
FROM products   P
INNER JOIN categories C
        ON C.category_id = P.category_id
WHERE P.current_unit_price > 300
ORDER BY P.current_unit_price DESC;

-- Insight: only ten of the 32 SKUs sit above EGP 300, and four of those are
-- skin care or diabetes products. That small group carries the highest ticket
-- value per unit, so it is where a price review or a stock-out hurts most.


-- ---------------------------------------------------------------------------
-- Question 2: all transactions at Dawaya Heliopolis in August 2026, with date,
-- pharmacist and payment method, newest first.
-- Returns 21 rows.
-- ---------------------------------------------------------------------------
SELECT
    S.transaction_date,
    PH.pharmacist_name,
    S.payment_method
FROM sales S
INNER JOIN branches    B  ON B.branch_id      = S.branch_id
INNER JOIN pharmacists PH ON PH.pharmacist_id = S.pharmacist_id
WHERE B.branch_name = 'Dawaya Heliopolis'
  AND S.transaction_date >= '2026-08-01'
  AND S.transaction_date <  '2026-09-01'
ORDER BY S.transaction_date DESC;

-- Insight: 21 of the branch's 63 transactions in the quarter happened in
-- August, shared between Amina Mansour and Mohamed Saber,
-- so neither pharmacist is carrying the month alone.


-- ---------------------------------------------------------------------------
-- Question 3: guest checkouts (no loyalty customer) paid in cash at Dawaya
-- Nasr City or Dawaya Dokki, sorted by date.
-- Returns 11 rows.
-- ---------------------------------------------------------------------------
SELECT
    S.transaction_date,
    B.branch_name,
    S.transaction_id
FROM sales S
INNER JOIN branches B
        ON B.branch_id = S.branch_id
WHERE S.customer_id IS NULL
  AND S.payment_method = 'Cash'
  AND (B.branch_name = 'Dawaya Nasr City' OR B.branch_name = 'Dawaya Dokki')
ORDER BY S.transaction_date;

-- Insight: 11 cash sales walked out with no loyalty record at all - every one
-- of them is a customer the chain cannot contact again, and Nasr City accounts
-- for 8 of the 11.


-- ============================================================================
-- PART 2 - AGGREGATION
-- ============================================================================

-- ---------------------------------------------------------------------------
-- Question 4: total revenue and transaction count per branch, only branches
-- with more than 35 transactions, highest revenue first.
-- Returns 4 rows.
-- ---------------------------------------------------------------------------
SELECT
    B.branch_name,
    SUM(I.line_total)                 AS total_revenue,
    COUNT(DISTINCT S.transaction_id)  AS transactions
FROM sales S
INNER JOIN branches   B ON B.branch_id     = S.branch_id
INNER JOIN sale_items I ON I.transaction_id = S.transaction_id
GROUP BY B.branch_name
HAVING COUNT(DISTINCT S.transaction_id) > 35
ORDER BY total_revenue DESC;

-- Insight: Nasr City is the strongest branch on both counts (EGP 56,864.60 from
-- 72 transactions), while Heliopolis earns almost as much per transaction from
-- nine fewer checkouts - so Nasr City is winning on footfall, not basket size.


-- ---------------------------------------------------------------------------
-- Question 5: total quantity sold and average unit price per category, only
-- categories with more than 90 units sold.
-- Returns 6 rows.
-- ---------------------------------------------------------------------------
SELECT
    C.category_name,
    SUM(I.quantity_sold)      AS units_sold,
    ROUND(AVG(I.unit_price), 2) AS average_unit_price
FROM sale_items I
INNER JOIN products   P ON P.product_id  = I.product_id
INNER JOIN categories C ON C.category_id = P.category_id
GROUP BY C.category_name
HAVING SUM(I.quantity_sold) > 90
ORDER BY units_sold DESC;

-- Insight: Cold & Flu moves the most units (137) at an average of only
-- EGP 55.52, while Baby Care shifts 124 units at EGP 369.96 - so the two
-- categories that dominate volume are at opposite ends of the price scale and
-- need different shelf and stock treatment.


-- ---------------------------------------------------------------------------
-- Question 6: total revenue and average transaction value per pharmacist, only
-- pharmacists above EGP 15,000.
-- Returns 6 rows.
-- ---------------------------------------------------------------------------
SELECT
    PH.pharmacist_name,
    SUM(I.line_total)              AS total_revenue,
    ROUND(AVG(I.line_total), 2)    AS average_line_value
FROM sales S
INNER JOIN pharmacists PH ON PH.pharmacist_id  = S.pharmacist_id
INNER JOIN sale_items  I  ON I.transaction_id  = S.transaction_id
GROUP BY PH.pharmacist_name
HAVING SUM(I.line_total) > 15000
ORDER BY total_revenue DESC;

-- Insight: Amina Mansour handled the most revenue (EGP 31,348) but Mohamed
-- Saber has the highest average line value (EGP 464.39) - so Saber sells less
-- often and larger, which is worth knowing before any performance comparison.


-- ============================================================================
-- PART 3 - JOINS ACROSS THREE OR MORE TABLES
-- ============================================================================

-- ---------------------------------------------------------------------------
-- Question 7: top 10 loyalty customers by total spend, with visits and spend.
-- Returns 10 rows.
-- ---------------------------------------------------------------------------
SELECT
    CU.customer_name,
    CU.customer_phone,
    COUNT(DISTINCT S.transaction_id) AS visits,
    SUM(I.line_total)                AS total_spent
FROM customers CU
INNER JOIN sales      S ON S.customer_id    = CU.customer_id
INNER JOIN sale_items I ON I.transaction_id = S.transaction_id
GROUP BY CU.customer_id, CU.customer_name, CU.customer_phone
ORDER BY total_spent DESC
LIMIT 10;

-- Insight: the top ten loyalty customers account for EGP 48,817 of spend, and
-- Tarek Lotfy leads on both visits (6) and spend (EGP 5,627) - but Rania
-- Soliman reached EGP 5,464 in only 2 visits, which makes her the best
-- conversion target in the list.


-- ---------------------------------------------------------------------------
-- Question 8: itemized receipt for transaction TXN-7009.
-- Returns 4 rows.
-- ---------------------------------------------------------------------------
SELECT
    S.transaction_date,
    B.branch_name,
    PH.pharmacist_name,
    COALESCE(CU.customer_name, 'Guest checkout') AS customer,
    P.product_name,
    I.quantity_sold,
    I.unit_price,
    I.line_total
FROM sales S
INNER JOIN branches   B  ON B.branch_id      = S.branch_id
INNER JOIN pharmacists PH ON PH.pharmacist_id = S.pharmacist_id
LEFT  JOIN customers  CU ON CU.customer_id    = S.customer_id
INNER JOIN sale_items I  ON I.transaction_id  = S.transaction_id
INNER JOIN products   P  ON P.product_id      = I.product_id
WHERE S.transaction_id = 'TXN-7009'
ORDER BY I.line_total DESC;

-- Insight: this single sale at Smouha came to EGP 1,624 across four lines, and
-- EGP 1,120 of it - 69% - was one skin care item, which shows how much of a
-- basket can hinge on a single premium product.


-- ---------------------------------------------------------------------------
-- Question 9: every product sold at Dawaya Smouha with category and quantity,
-- sorted by category then quantity.
-- Returns 26 rows.
-- ---------------------------------------------------------------------------
SELECT
    C.category_name,
    P.product_name,
    SUM(I.quantity_sold) AS units_sold
FROM sale_items I
INNER JOIN sales      S ON S.transaction_id = I.transaction_id
INNER JOIN branches   B ON B.branch_id      = S.branch_id
INNER JOIN products   P ON P.product_id     = I.product_id
INNER JOIN categories C ON C.category_id    = P.category_id
WHERE B.branch_name = 'Dawaya Smouha'
GROUP BY C.category_name, P.product_name
ORDER BY C.category_name ASC, units_sold DESC;

-- Insight: Smouha sells 26 distinct products but only one of them reaches 8
-- units (Otrivin nasal spray), so its range is wide and shallow - the branch
-- is holding stock for products that move one or two units a quarter.


-- ---------------------------------------------------------------------------
-- Question 10: every branch with each of its pharmacists and the revenue each
-- handled. Branches and pharmacists with no sales must still appear with 0.
-- Returns 13 rows, including Dawaya New Capital / Mai Hossam at 0.
-- ---------------------------------------------------------------------------
SELECT
    B.branch_name,
    PH.pharmacist_name,
    COALESCE(SUM(I.line_total), 0) AS revenue_handled
FROM branches B
LEFT JOIN pharmacists PH ON PH.branch_id      = B.branch_id
LEFT JOIN sales       S  ON S.pharmacist_id   = PH.pharmacist_id
LEFT JOIN sale_items  I  ON I.transaction_id  = S.transaction_id
GROUP BY B.branch_name, PH.pharmacist_id, PH.pharmacist_name
ORDER BY B.branch_name, revenue_handled DESC;

-- Insight: the LEFT JOINs surface the new Dawaya New Capital branch and Mai
-- Hossam at EGP 0 rather than hiding them, which is exactly what the VP needs
-- to see: the branch opened on 1 October and has not recorded a sale yet.
