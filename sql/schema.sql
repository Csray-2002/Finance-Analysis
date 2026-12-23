CREATE TABLE branches (
    branch_id       INT PRIMARY KEY,
    city            VARCHAR(50),
    region          VARCHAR(20),
    firm_revenue    NUMERIC(14,2),
    expenses        NUMERIC(14,2),
    profit_margin   NUMERIC(6,2)
);

CREATE TABLE customers (
    customer_id     INT PRIMARY KEY,
    age             INT,
    customer_type   VARCHAR(20),   -- Employee / Business / Individual
    city            VARCHAR(50),
    region          VARCHAR(20),
    bank_name       VARCHAR(50),
    branch_id       INT REFERENCES branches(branch_id)
);

CREATE TABLE transactions (
    transaction_id      INT PRIMARY KEY,
    customer_id          INT REFERENCES customers(customer_id),
    account_type         VARCHAR(20),   -- Business / Current / Savings
    total_balance         NUMERIC(14,2),
    transaction_amount   NUMERIC(14,2),
    investment_amount    NUMERIC(14,2),
    investment_type      VARCHAR(30),   -- Fixed Deposit / Recurring Deposit / Mutual Fund
    transaction_date     DATE
);

ALTER TABLE transactions
    ADD COLUMN z_score NUMERIC(10,4),
    ADD COLUMN is_outlier BOOLEAN;

CREATE INDEX idx_customers_branch     ON customers(branch_id);
CREATE INDEX idx_transactions_cust    ON transactions(customer_id);
CREATE INDEX idx_transactions_date    ON transactions(transaction_date);













