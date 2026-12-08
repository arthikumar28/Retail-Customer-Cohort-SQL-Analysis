-- Healthcare Analytics With SQL
use bikestores;
-- Task 1
select p.name as patient_name,
d.name as doctor_name,
d.specialization,
status from healthcare.appointments a
inner join healthcare.patients p 
on a.patient_id=p.patient_id
inner join healthcare.doctors d
on a.doctor_id=d.doctor_id
where a.status="Completed";

-- Task 2
select p.name,
p.contact_number,
p.address from healthcare.patients p
left join healthcare.appointments a
on p.patient_id=a.patient_id
where a.Appointment_id is null;

-- Task 3

SELECT d.name,
d.specialization,
count(diag.diagnosis_id) as toatal_diagnosis
from healthcare.doctors d
right join healthcare.diagnosis diag
on d.doctor_id=diag.doctor_id
group by d.doctor_id,name, specialization;

--  Task 4

select a.appointment_id,a.doctor_id,a.patient_id,d.diagnosis,
case 
	when d.diagnosis_id is null then 'Appointment with No Diagnosis'
    when a.appointment_id is null then ' Diagnosis with no Appointments'
    else 'Matched'
end as matched_type
from healthcare.appointments a
left join healthcare.diagnosis d
on a.patient_id=d.patient_id and a.doctor_id=d.doctor_id
union
select a.appointment_id,a.doctor_id,a.patient_id,d.diagnosis,
case 
	when d.diagnosis_id is null then 'Appoinment with no Diagnosis'
    when a.appointment_id is null then ' Diagnosis with no Appointments'
    else 'Matched'
end as matched_type
from healthcare.appointments a
right join healthcare.diagnosis d
on a.patient_id=d.patient_id and a.doctor_id=d.doctor_id;


-- Task 6
select 
	case
		when age between 18 and 30 then '18-30'
        when age between 31 and 50 then '31-50'
		else'51+'
	End as Age_Group,
    Count(patient_id)
    from healthcare.patients
    group by Age_Group;

-- Task 7

SELECT upper(name) as patient_name, contact_number
from healthcare.patients
where contact_number LIKE '%1234';


 -- Task 8
            
select 
p.name,p.patient_id,'Insulin' As Medication_name
from healthcare.patients p
where p.patient_id in ( 
select d.patient_id from  healthcare.diagnosis d
	where d.diagnosis_id in (
		select m.diagnosis_id from healthcare.medications m
			where m.medication_name='Insulin'));

-- Task 9
select medication_name ,
avg(datediff(end_date,start_date)) as Avg_durationdays
from healthcare.medications
group by medication_name;

-- Task 10
    
select
d.name as doctor_name,
d.specialization,
count(distinct a.patient_id) as Unique_patient
from healthcare.doctors d
join healthcare.appointments a
on d.doctor_id=a.doctor_id
group by
d.doctor_id, d.name, d.specialization
order by Unique_patient DESC
limit 1;

-- Task 11 Ranking & Top-N Analysis (DENSE_RANK, ROW_NUMBER) --
-- Top 2 highest-revenue products in each product category without missing ties--
WITH ProductRevenue AS (
    SELECT
        c.category_name,
        p.product_id,
        p.product_name,
        SUM((oi.list_price * oi.quantity) - oi.discount) AS net_revenue
    FROM order_items oi
    JOIN products p ON oi.product_id = p.product_id
    JOIN categories c ON p.category_id = c.category_id
    GROUP BY c.category_name, p.product_id, p.product_name
),
RankedProducts AS (
    SELECT
        *,
        DENSE_RANK() OVER (
            PARTITION BY category_name
            ORDER BY net_revenue DESC
        ) AS revenue_rank
    FROM ProductRevenue
)
SELECT
    category_name,
    product_id,
    product_name,
    ROUND(net_revenue, 2) AS net_revenue,
    revenue_rank
FROM RankedProducts
WHERE revenue_rank <= 2
ORDER BY category_name, revenue_rank;
 
-- Rank staff members by total revenue within each store, and also show their share (%) of that store's revenue--
WITH StaffSales AS (
    SELECT
        s.store_id,
        st.store_name,
        s.staff_id,
        CONCAT(s.first_name, ' ', s.last_name) AS staff_name,
        SUM((oi.list_price * oi.quantity) - oi.discount) AS staff_revenue
    FROM staffs s
    JOIN stores st ON s.store_id = st.store_id
    JOIN orders o ON s.staff_id = o.staff_id
    JOIN order_items oi ON o.order_id = oi.order_id
    GROUP BY s.store_id, st.store_name, s.staff_id, staff_name
)
SELECT
    store_name,
    staff_name,
    ROUND(staff_revenue, 2) AS staff_revenue,
    RANK() OVER (PARTITION BY store_id ORDER BY staff_revenue DESC) AS store_rank,
    ROUND(
        (staff_revenue / SUM(staff_revenue) OVER (PARTITION BY store_id)) * 100,
        2
    ) AS pct_of_store_revenue
FROM StaffSales
ORDER BY store_name, store_rank;

-- Task 13 Trend & Time-Series Comparisons (LAG, LEAD, Running Totals)--
-- Calculate monthly net sales, Month-over-Month (MoM) growth %, and cumulative year-to-date (YTD) sales--
WITH MonthlySales AS (
    SELECT
        DATE_FORMAT(o.order_date, '%Y-%m-01') AS sales_month,
        SUM((oi.list_price * oi.quantity) - oi.discount) AS monthly_revenue
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    GROUP BY DATE_FORMAT(o.order_date, '%Y-%m-01')
),
WithPrevious AS (
    SELECT
        sales_month,
        monthly_revenue,
        LAG(monthly_revenue, 1) OVER (ORDER BY sales_month) AS prev_month_revenue,
        SUM(monthly_revenue) OVER (
            PARTITION BY YEAR(sales_month)
            ORDER BY sales_month
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS ytd_revenue
    FROM MonthlySales
)
SELECT
    sales_month,
    ROUND(monthly_revenue, 2) AS monthly_revenue,
    ROUND(prev_month_revenue, 2) AS prev_month_revenue,
    ROUND(
        ((monthly_revenue - prev_month_revenue) / NULLIF(prev_month_revenue, 0)) * 100,
        2
    ) AS mom_growth_pct,
    ROUND(ytd_revenue, 2) AS ytd_revenue
FROM WithPrevious
ORDER BY sales_month;

-- Task 14 --
-- For repeat customers, find the number of days between consecutive orders and compare each order's value to their next order (LEAD)--
WITH CustomerOrders AS (
    SELECT
        o.customer_id,
        o.order_id,
        o.order_date,
        SUM((oi.list_price * oi.quantity) - oi.discount) AS order_total
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    GROUP BY o.customer_id, o.order_id, o.order_date
)
SELECT
    customer_id,
    order_id,
    order_date,
    LAG(order_date) OVER (PARTITION BY customer_id ORDER BY order_date) AS previous_order_date,
    DATEDIFF(
        order_date,
        LAG(order_date) OVER (PARTITION BY customer_id ORDER BY order_date)
    ) AS days_since_prev_order,
    ROUND(order_total, 2) AS current_order_total,
    ROUND(
        LEAD(order_total) OVER (PARTITION BY customer_id ORDER BY order_date),
        2
    ) AS next_order_total
FROM CustomerOrders
ORDER BY customer_id, order_date;

-- Task 16 Cohort & High-Value Customer Segmentation--
-- Build a monthly customer acquisition cohort table showing how many customers from each acquisition month return in subsequent months--
WITH FirstOrder AS (
    SELECT
        customer_id,
        DATE_FORMAT(MIN(order_date), '%Y-%m-01') AS cohort_month
    FROM orders
    GROUP BY customer_id
),
OrderMonths AS (
    SELECT DISTINCT
        o.customer_id,
        fo.cohort_month,
        DATE_FORMAT(o.order_date, '%Y-%m-01') AS activity_month,
        TIMESTAMPDIFF(
            MONTH,
            fo.cohort_month,
            DATE_FORMAT(o.order_date, '%Y-%m-01')
        ) AS months_since_first_order
    FROM orders o
    JOIN FirstOrder fo ON o.customer_id = fo.customer_id
)
SELECT
    cohort_month,
    months_since_first_order,
    COUNT(DISTINCT customer_id) AS retained_customers,
    ROUND(
        (COUNT(DISTINCT customer_id) * 100.0) /
        MAX(COUNT(DISTINCT customer_id)) OVER (PARTITION BY cohort_month),
        2
    ) AS retention_rate_pct
FROM OrderMonths
GROUP BY cohort_month, months_since_first_order
ORDER BY cohort_month, months_since_first_order;

-- Task 17 Identify High-Value Customer Segments using RFM-style metrics (Recency, Frequency, Monetary) and NTILE(4) quartiles--
WITH CustomerMetrics AS (
    SELECT
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        DATEDIFF(
            (SELECT MAX(order_date) FROM orders),
            MAX(o.order_date)
        ) AS recency_days,
        COUNT(DISTINCT o.order_id) AS frequency_orders,
        SUM((oi.list_price * oi.quantity) - oi.discount) AS monetary_spend
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    GROUP BY c.customer_id, customer_name
),
ScoredCustomers AS (
    SELECT
        *,
        NTILE(4) OVER (ORDER BY recency_days DESC) AS r_score,
        NTILE(4) OVER (ORDER BY frequency_orders ASC) AS f_score,
        NTILE(4) OVER (ORDER BY monetary_spend ASC) AS m_score
    FROM CustomerMetrics
)
SELECT
    customer_id,
    customer_name,
    recency_days,
    frequency_orders,
    ROUND(monetary_spend, 2) AS monetary_spend,
    r_score,
    f_score,
    m_score,
    CASE
        WHEN m_score = 4 AND f_score >= 3 AND r_score >= 3 THEN 'VIP Champions'
        WHEN m_score >= 3 AND r_score <= 2 THEN 'High-Value At-Risk'
        WHEN f_score = 1 AND r_score >= 3 THEN 'New / Promising'
        ELSE 'Standard / Low Engagement'
    END AS customer_segment
FROM ScoredCustomers
ORDER BY monetary_spend DESC;

-- Task 18 Detect orders with delivery delays (shipped_date > required_date or unshipped past required date) and flag high-value at-risk orders--

WITH OrderAmounts AS (
    SELECT
        order_id,
        SUM((list_price * quantity) - discount) AS order_value
    FROM order_items
    GROUP BY order_id
),
DeliveryAudit AS (
    SELECT
        o.order_id,
        o.customer_id,
        o.store_id,
        o.order_date,
        o.required_date,
        o.shipped_date,
        oa.order_value,
        CASE
            WHEN o.shipped_date IS NULL AND o.required_date < CURDATE() THEN 'Unshipped - Overdue'
            WHEN o.shipped_date > o.required_date THEN 'Shipped Late'
            ELSE 'On Time'
        END AS delivery_status,
        DATEDIFF(COALESCE(o.shipped_date, CURDATE()), o.required_date) AS delay_days
    FROM orders o
    JOIN OrderAmounts oa ON o.order_id = oa.order_id
)
SELECT
    order_id,
    customer_id,
    store_id,
    delivery_status,
    delay_days,
    ROUND(order_value, 2) AS order_value,
    AVG(order_value) OVER () AS avg_order_value
FROM DeliveryAudit
WHERE delivery_status IN ('Shipped Late', 'Unshipped - Overdue')
ORDER BY order_value DESC, delay_days DESC;

-- Task 19 Find products that have never been ordered (NOT EXISTS) alongside their current store stock so merchandising can decide whether to promote or clear them--

SELECT
    p.product_id,
    p.product_name,
    c.category_name,
    b.brand_name,
    COALESCE(SUM(st.quantity), 0) AS total_stock_units
FROM products p
JOIN categories c ON p.category_id = c.category_id
JOIN brands b ON p.brand_id = b.brand_id
LEFT JOIN stocks st ON p.product_id = st.product_id
WHERE NOT EXISTS (
    SELECT 1
    FROM order_items oi
    WHERE oi.product_id = p.product_id
)
GROUP BY p.product_id, p.product_name, c.category_name, b.brand_name
HAVING total_stock_units > 0
ORDER BY total_stock_units DESC;

