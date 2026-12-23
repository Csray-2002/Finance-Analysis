-- BANK ANALYTICS: business questions answered in PostgreSQL
-- Balance rule: total_balance repeats on every transaction row, so summing it
-- double counts. Assumption: the latest row per customer and account type is
-- the current balance.

-- ========== VIEWS (run these first) ==========
CREATE OR REPLACE VIEW v_customer_balance AS
SELECT customer_id, SUM(total_balance) AS balance
FROM (
    SELECT DISTINCT ON (customer_id, account_type) customer_id, total_balance
    FROM transactions
    ORDER BY customer_id, account_type, transaction_date DESC, transaction_id DESC
) latest
GROUP BY customer_id;

CREATE OR REPLACE VIEW v_customer_summary AS
SELECT c.customer_id, c.customer_type, c.city, c.region, c.branch_id, c.age,
       COUNT(t.transaction_id)                AS txn_count,
       COALESCE(SUM(t.transaction_amount), 0) AS total_spent,
       COALESCE(SUM(t.investment_amount), 0)  AS total_investment
FROM customers c
LEFT JOIN transactions t USING (customer_id)
GROUP BY c.customer_id;

CREATE OR REPLACE VIEW v_branch_performance AS
SELECT branch_id, city, region, firm_revenue, expenses,
       ROUND((firm_revenue - expenses) * 100.0 / NULLIF(firm_revenue, 0), 2) AS calculated_margin
FROM branches;

DROP MATERIALIZED VIEW IF EXISTS mv_monthly_transactions;
CREATE MATERIALIZED VIEW mv_monthly_transactions AS
SELECT DATE_TRUNC('month', transaction_date)::date AS txn_month,
       COUNT(*) AS txn_count, SUM(transaction_amount) AS txn_total
FROM transactions
GROUP BY 1;

-- ========== BRANCHES ==========
-- Q1. Which East region branches earn the most revenue?
SELECT branch_id, city, region, firm_revenue FROM branches
WHERE region = 'East' ORDER BY firm_revenue DESC;

-- Q2. Which branches hold more than 500,000 in customer balances?
SELECT c.branch_id, SUM(b.balance) AS branch_balance
FROM customers c JOIN v_customer_balance b USING (customer_id)
GROUP BY c.branch_id HAVING SUM(b.balance) > 500000
ORDER BY branch_balance DESC;

-- Q3. How many customers and how much investment does each branch have?
SELECT branch_id, COUNT(*) AS customer_count, SUM(total_investment) AS total_investment
FROM v_customer_summary GROUP BY branch_id ORDER BY total_investment DESC;

-- Q4. Which branches have the oldest customer base?
SELECT branch_id, ROUND(AVG(age), 1) AS avg_age,
       RANK() OVER (ORDER BY AVG(age) DESC) AS age_rank
FROM customers GROUP BY branch_id ORDER BY age_rank;

-- Q5. Which branches convert the most balance into investment?
SELECT c.branch_id,
       ROUND(SUM(c.total_investment) / NULLIF(SUM(b.balance), 0), 3) AS investment_to_balance
FROM v_customer_summary c JOIN v_customer_balance b USING (customer_id)
GROUP BY c.branch_id ORDER BY investment_to_balance DESC;

-- Q6. Which branches are making a loss?
SELECT * FROM v_branch_performance WHERE calculated_margin < 0 ORDER BY calculated_margin;

-- ========== CUSTOMERS ==========
-- Q7. How many customers are there of each type?
SELECT customer_type, COUNT(*) AS total_customers FROM customers
GROUP BY customer_type ORDER BY total_customers DESC;

-- Q8. Who spends the most?
SELECT customer_id, customer_type, city, total_spent FROM v_customer_summary
WHERE txn_count > 0 ORDER BY total_spent DESC LIMIT 20;

-- Q9. Which Business account holders also invest in mutual funds?
SELECT DISTINCT c.customer_id, c.customer_type, c.city
FROM customers c JOIN transactions t USING (customer_id)
WHERE t.account_type = 'Business' AND t.investment_type = 'Mutual Fund';

-- Q10. Which customers are younger than average?
SELECT customer_id, customer_type, city, age FROM customers
WHERE age < (SELECT AVG(age) FROM customers) ORDER BY age;

-- Q11. Who holds the largest balance in each branch?
WITH ranked AS (
    SELECT c.branch_id, c.customer_id, b.balance,
           RANK() OVER (PARTITION BY c.branch_id ORDER BY b.balance DESC) AS branch_rank
    FROM customers c JOIN v_customer_balance b USING (customer_id)
)
SELECT * FROM ranked WHERE branch_rank <= 3 ORDER BY branch_id, branch_rank;

-- Q12. Who are the repeat customers (3 or more transactions)?
SELECT customer_id, customer_type, city, txn_count FROM v_customer_summary
WHERE txn_count >= 3 ORDER BY txn_count DESC;

-- Q13. How much value comes from each spending quartile?
WITH q AS (
    SELECT total_spent, NTILE(4) OVER (ORDER BY total_spent) AS quartile
    FROM v_customer_summary WHERE txn_count > 0
)
SELECT quartile, COUNT(*) AS customers, SUM(total_spent) AS value,
       ROUND(100.0 * SUM(total_spent) / SUM(SUM(total_spent)) OVER (), 1) AS share_pct
FROM q GROUP BY quartile ORDER BY quartile;

-- Q14. How can customers be split into four age bands?
SELECT customer_id, age, NTILE(4) OVER (ORDER BY age) AS age_quartile FROM customers;

-- Q15. Whose last three transactions rose each time?
WITH r AS (
    SELECT customer_id, transaction_amount,
           ROW_NUMBER() OVER (PARTITION BY customer_id
               ORDER BY transaction_date DESC, transaction_id DESC) AS rn
    FROM transactions
), p AS (
    SELECT customer_id,
           MAX(transaction_amount) FILTER (WHERE rn = 1) AS newest,
           MAX(transaction_amount) FILTER (WHERE rn = 2) AS middle,
           MAX(transaction_amount) FILTER (WHERE rn = 3) AS oldest
    FROM r WHERE rn <= 3 GROUP BY customer_id
)
SELECT customer_id, oldest, middle, newest FROM p
WHERE newest > middle AND middle > oldest;

-- Q16. Which customers have never transacted?
SELECT region, customer_type, COUNT(*) AS inactive_customers
FROM v_customer_summary WHERE txn_count = 0
GROUP BY region, customer_type ORDER BY inactive_customers DESC;

-- ========== TRANSACTIONS AND TRENDS ==========
-- Q17. What are monthly volume and value?
SELECT * FROM mv_monthly_transactions ORDER BY txn_month;

-- Q18. What is the average transaction by investment type?
SELECT investment_type, ROUND(AVG(transaction_amount), 2) AS avg_amount
FROM transactions GROUP BY investment_type ORDER BY avg_amount DESC;

-- Q19. What is the running total of transaction value?
SELECT txn_month, txn_total, SUM(txn_total) OVER (ORDER BY txn_month) AS running_total
FROM mv_monthly_transactions ORDER BY txn_month;

-- Q20. How fast is transaction value changing month over month?
SELECT txn_month, txn_total,
       ROUND((txn_total - LAG(txn_total) OVER w) * 100.0
             / NULLIF(LAG(txn_total) OVER w, 0), 2) AS pct_change
FROM mv_monthly_transactions
WINDOW w AS (ORDER BY txn_month) ORDER BY txn_month;

-- Q21. What is each branch's rolling average over its last 3 active months?
WITH m AS (
    SELECT c.branch_id, DATE_TRUNC('month', t.transaction_date)::date AS txn_month,
           SUM(t.transaction_amount) AS total
    FROM transactions t JOIN customers c USING (customer_id)
    GROUP BY 1, 2
)
SELECT branch_id, txn_month, total,
       ROUND(AVG(total) OVER (PARTITION BY branch_id ORDER BY txn_month
             ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS rolling_avg
FROM m ORDER BY branch_id, txn_month;

-- Q22. What are the headline KPIs?
SELECT (SELECT COUNT(*) FROM customers)                       AS total_customers,
       (SELECT SUM(balance) FROM v_customer_balance)          AS total_balance,
       (SELECT SUM(investment_amount) FROM transactions)      AS total_investment,
       (SELECT ROUND(AVG(calculated_margin), 2) FROM v_branch_performance) AS avg_margin,
       (SELECT ROUND(AVG(age), 1) FROM customers)             AS avg_age;

-- ========== FUNCTION AND STORED PROCEDURE ==========
CREATE OR REPLACE FUNCTION fn_top_customers(p_region text, p_limit int DEFAULT 5)
RETURNS TABLE (customer_id int, city text, total_spent numeric)
LANGUAGE sql STABLE AS $$
    SELECT s.customer_id, s.city::text, s.total_spent::numeric
    FROM v_customer_summary s
    WHERE s.region = p_region
    ORDER BY s.total_spent DESC
    LIMIT p_limit;
$$;

CREATE OR REPLACE PROCEDURE sp_refresh_reporting()
LANGUAGE plpgsql AS $$
BEGIN
    REFRESH MATERIALIZED VIEW mv_monthly_transactions;
END;
$$;

SELECT * FROM fn_top_customers('East', 5);
CALL sp_refresh_reporting();
