# BrightCart Sales Analysis

A small SQL project for a resume and for interviews. BrightCart is a **fictional** online store that sells kitchen, fitness, home-office, and outdoor products. The data is made up. The questions are the ones a store owner would actually ask.

**Business question:** Where did the money come from in 2025, and what should the store change?

## Say this in an interview (about one minute)

> I analyzed one year of orders for a fictional online store called BrightCart. I used four tables: customers, products, orders, and order items. A customer places orders, an order has line items, and each line item is one product.
>
> I counted only completed orders. Four orders were cancelled, and those customers never paid, so they are not revenue.
>
> Three things stood out. First, the year was slow until summer and then the holidays carried it. June was the low month at $183. November and December together were about a third of the year's $4,818. Second, repeat buyers are the business. Eight customers ordered more than once. That is under half of the people who paid, and they generated 87% of revenue. Third, Adjustable Dumbbells were the number-two product by revenue, at $594, but the margin was only 29%. Every other top product kept more than half of its price. I would test a higher price, or bundle the dumbbells with a high-margin item like the yoga mat, before ordering more of them.

If they ask you to go deeper, open `sql/03_analysis.sql` and walk one query. The month-over-month query (Q3) and the repeat-customer query (Q6) are the two to know cold.

## Resume bullet

Analyzed a year of e-commerce orders in SQL (joins, CTEs, and window functions) and found that 8 repeat customers drove 87% of $4,818 in revenue, while the #2 product earned only a 29% margin.

## What the numbers say

All figures are from `python run_analysis.py`. Revenue is `quantity * unit_price` on completed orders. Profit is `quantity * (unit_price - unit_cost)`. Margin is profit divided by revenue.

| Finding | Number | What to say |
| --- | --- | --- |
| Completed vs cancelled | 55 completed, 4 cancelled | Cancelled orders are out of every revenue query. |
| Full-year revenue | $4,818 | Small store, one year, easy to hold in your head. |
| First half vs second half | $1,769 then $3,049 | The second half was 1.7 times the first half. |
| Weakest month | June, $183, 3 orders | Average order was also the smallest, at $61. |
| Strongest month | December, $1,045, 9 orders | More orders and bigger orders. Average order was $116. |
| Best revenue category | Kitchen, $1,654, 57.7% margin | Kitchen brings in the most money. |
| Best margin category | Outdoor, 66.8% margin on $1,184 | Outdoor makes less revenue and keeps more of each dollar. |
| Weak product | Adjustable Dumbbells, $594 revenue, 29.3% margin | Cost is $70 and price is $99. It is rank 2 by revenue and last by margin inside the top 5. |
| Repeat customers | 8 customers, 45 orders, $4,194, **87%** of revenue | 10 one-time customers made the other 13%. |
| Top customer | Sofia Garcia, Chicago, 7 orders, $768 | One person is a real share of a small store. |
| Top city | Austin, $1,334 from 5 customers | Chicago is close at $1,179 because Sofia lives there. City rank is mostly a few loyal people. |

What you would tell the owner:

1. Put more care into the people who already buy. Eight customers are the store.
2. Plan inventory and ads around a soft spring and a strong November–December. Do not describe 2025 as steady growth. May, June, and August all fell from the month before.
3. Look at the dumbbells before reordering them. A price test or a bundle is the concrete next step. The other top sellers (knife set, daypack, bottle, kettle) all have margins above 54%.

## The four tables

```
customers 1──< orders 1──< order_items >──1 products
```

| Table | What one row means | Columns that matter |
| --- | --- | --- |
| `customers` | A person | city, state, signup_date |
| `products` | Something the store sells | category, unit_cost, list_price |
| `orders` | One checkout | customer_id, order_date, status |
| `order_items` | One product inside an order | quantity, unit_price |

`unit_price` is stored on the order line, not only on the product. The price the customer paid stays on the order even if the list price changes later. `unit_cost` stays on the product and is used for profit.

The file `sql/02_seed.sql` loads 20 customers, 15 products, and 59 orders for calendar year 2025. Customers 1–8 come back. Customers 9–20 place one order. Two of those single orders are cancelled, so 18 people actually paid.

## How to run it

You need Python 3. The standard library includes SQLite, so there is nothing to install.

```bash
python run_analysis.py
```

That rebuilds `brightcart.db` in this folder and prints all nine questions. The database file is gitignored. The SQL files are the project.

To run a single question, open the database in [DB Browser for SQLite](https://sqlitebrowser.org/) after the script has created it, then paste one question from `sql/03_analysis.sql`. A fresh database is `01_schema.sql`, then `02_seed.sql`, then the question.

## The nine questions

Each one is labeled in `sql/03_analysis.sql`.

| Query | Question | SQL you are showing |
| --- | --- | --- |
| Q1 | How many orders were completed vs cancelled? | `GROUP BY` |
| Q2 | What were revenue, orders, and average order value each month? | `JOIN`, `WHERE`, `GROUP BY`, `strftime` |
| Q3 | How much did revenue change from last month? | CTE + `LAG` window function |
| Q4 | Which category makes the most revenue and the most profit? | `JOIN` three tables, margin math |
| Q5 | What are the top 5 products by revenue? | `GROUP BY`, `ORDER BY`, `LIMIT` |
| Q6 | What share of revenue comes from repeat customers? | two CTEs, `CASE` |
| Q7 | Which city brings in the most revenue? | `JOIN`, `COUNT(DISTINCT ...)` |
| Q8 | Of the top 5 products, which has the worst margin? | CTE + `ROW_NUMBER` |
| Q9 | Who are the top 5 customers? | CTE + `RANK` |

## Words worth knowing

- **JOIN** connects rows that belong together. An order line does not store the product name. You join `products` to get it.
- **WHERE** filters before the total. `status = 'completed'` belongs here.
- **GROUP BY** collapses many rows into one per month, city, or product. `SUM` and `COUNT` then run on each group.
- **CTE** (`WITH name AS (...)`) is a temporary result with a name. Q3 and Q6 read top to bottom because of CTEs.
- **Window function** calculates across rows without collapsing them. `LAG(revenue)` is last month's revenue on the same row. `RANK()` is the position in a sorted list.
- **Margin** is profit / revenue. A 29% margin means 29 cents of each sales dollar is left after the product cost. It is not the same thing as markup.

## If they ask how you defined a metric

Say the definition before the number.

- An order counts as revenue only when `status = 'completed'`.
- Revenue is the sum of `quantity * unit_price`. Shipping and tax are not in this dataset.
- A repeat customer has **two or more completed orders**. One completed order is one-time. A person who only cancelled is in neither group.
- Profit uses the product's `unit_cost`. It is product margin, not the store's full profit after ads, rent, or shipping.

## Honest limits (good to say out loud)

This is practice data for one small store and one year. A real shop would have returns, discounts, shipping cost, and the cost of acquiring a customer. The next analysis worth adding is a simple cohort: of the people who bought in January, how many bought again later.
