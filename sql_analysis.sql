
-- all branches in east region, highest revenue first

select branch_id, city, region, firm_revenue
from branches
where region = 'East'
order by firm_revenue desc


-- Count how many customers exist per customer type

select customer_type, count(*) as total_customers
from customers 
group by customer_type
order by total_customers desc


-- find total transaction amount by account type
select account_type, sum(transaction_amount) as total_transactions
from transactions
group by account_type

-- largest 10 transactions

select transaction_id, customer_id, transaction_date, transaction_amount,
account_type
from transactions
order by transaction_amount desc
limit 10



-- list all branches where profit margin above 60%
select branch_id, city, firm_revenue, profit_margin
from branches
where profit_margin > 60
order by profit_margin desc


-- customers per city
select city, count(*) as customer_count
from customers
group by city
order by customer_count desc

-- average customer age
select round(avg(age),1) as average_customer_age from customers 










