# Retail Customer & Cohort SQL Analysis

## Project Overview
An end-to-end advanced SQL analytics project built on a relational retail database (`customers`, `orders`, `order_items`, `products`, `categories`, `brands`, `stores`, `staffs`, and `stocks`) to uncover high-value customer segments, repeat purchase behavior, monthly retention rates, and fulfillment bottlenecks.

## Tools & SQL Techniques Used
* **Database:** MySQL
* **Advanced Querying:** Common Table Expressions (CTEs), Multi-Table Joins (`INNER`, `LEFT`), Correlated & Scalar Subqueries (`NOT EXISTS`)
* **Window Functions:** `DENSE_RANK()`, `RANK()`, `ROW_NUMBER()`, `LAG()`, `LEAD()`, `NTILE(4)`, and Running Totals (`SUM() OVER`)
* **Analytical Logic:** Monthly Cohort Retention Analysis, RFM Customer Scoring, Month-over-Month (MoM) & Year-to-Date (YTD) Growth, and Delivery Delay Auditing

## Key Business Questions Solved
1. **Category & Store Ranking:** Identified top-performing products per category using `DENSE_RANK()` and calculated each staff member's revenue contribution (%) within their store.
2. **Sales Trend & Velocity:** Tracked Month-over-Month (MoM) growth, cumulative YTD revenue, and days between repeat customer orders using `LAG()` and `LEAD()`.
3. **Cohort Retention Analysis:** Grouped customers by acquisition month to measure month-over-month retention rates.
4. **RFM Customer Segmentation:** Scored customers into quartiles using `NTILE(4)` to classify **VIP Champions**, **High-Value At-Risk**, and **New/Promising** segments.
5. **Operational & Inventory Audits:** Flagged late/overdue high-value orders and identified unsold inventory using `NOT EXISTS`.
