# Bank Analytics: Branches, Customers and Transactions

Data cleaning, SQL analysis and a Power BI dashboard on 1,000 branches, 10,000 customers and 10,000 transactions.

**Tools:** Python (pandas), PostgreSQL, Power BI

## Key findings
- 229 of 1,000 branches are loss-making (margin calculated from revenue and expenses).
- 3,665 of 10,000 customers have no transactions.
- The top 25% of transacting customers drive 48.6% of transaction value.

## Recommendations
- Review costs at loss-making branches.
- Run a reactivation campaign for inactive customers.
- Prioritize retention of top-quartile customers.

## SQL
`sql/sql_analysis.sql` answers 22 business questions using CTEs, window functions, views, a materialized view, a function and a stored procedure.

## Data notes
- The stored `profit_margin` column does not match revenue and expenses, so margin is recalculated.
- `total_balance` repeats per transaction. The SQL uses the latest balance per customer and account type (an assumption).
- Some missing values were filled during cleaning.

## Dashboard
![Page 1](screenshots/PAGE_1.png)
![Page 2](screenshots/PAGE_2.png)
![Page 3](screenshots/PAGE_3.png)
![Page 4](screenshots/PAGE_4.png)

## Folders
| Folder | Contents |
|---|---|
| `data/raw`, `data/clean` | Source and cleaned CSV files |
| `notebooks` | Cleaning notebook |
| `sql` | Schema and analysis |
| `powerbi` | Dashboard file |
| `screenshots` | Dashboard pages |

## How to run
1. Run `notebooks/data_cleaning.ipynb`, or use the files in `data/clean`.
2. In PostgreSQL, run `sql/schema.sql`.
3. Import the clean files into `branches`, `customers` and `transactions`, in that order.
4. Run `sql/sql_analysis.sql`.
