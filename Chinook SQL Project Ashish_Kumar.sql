-- ============================================================================
-- Chinook SQL PROJECT
-- Submitted By: Ashish Kumar
-- ============================================================================

-- ============================================================================
-- OBJECTIVE QUESTIONS
-- ============================================================================


-- ============================================================================
-- Objective Question 1
-- Does any table have missing values or duplicates? If yes how would you handle it ?
-- ============================================================================


-- Check Missing Values
use chinook;
select 
count(*) as total_rows,
count(company) as non_null_company,
count(*) - count(company) as missing_company
from customer;


-- Check Duplicate Primary Keys
select customer_id,
count(*) as duplicate_count
from customer
group by customer_id
having count(*) > 1;


-- Check Duplicate Customer Records
select first_name, last_name,email,
count(*) AS duplicate_count
from customer
group by
first_name,last_name,email
having count(*) > 1;


-- ============================================================================
-- Objective Question 2
-- Find the top-selling tracks and top artist in the USA and identify their most famous genres.
-- ============================================================================


with usa_sales as (
select il.track_id,t.name as track_name,
ar.artist_id, ar.name as artist_name,
g.genre_id, g.name as genre_name,
il.quantity
from customer c
inner join invoice i on c.customer_id = i.customer_id
inner join invoice_line il on i.invoice_id = il.invoice_id
inner join track t on il.track_id = t.track_id
inner join album al on t.album_id = al.album_id
inner join artist ar on al.artist_id = ar.artist_id
inner join genre g on t.genre_id = g.genre_id
where c.country = 'USA'
),
track_sales as (
select track_name,
sum(quantity) as total_sales
from usa_sales
group by track_name
),
artist_sales as (
select artist_id, artist_name,
sum(quantity) as total_sales
from usa_sales
group by artist_id, artist_name
),
top_artist as (
select *from artist_sales
order by total_sales desc
limit 1
)
select ta.artist_name,us.genre_name,
sum(us.quantity) as genre_sales
from usa_sales us
inner join top_artist ta on us.artist_id = ta.artist_id
group by ta.artist_name,
us.genre_name
order by genre_sales desc;


-- ============================================================================
-- Objective Question 3
-- What is the customer demographic breakdown (age, gender, location) of Chinook's customer base?
-- ============================================================================


select country, state,city,
count(customer_id) as total_customers
from customer
group by country, state,city
order by total_customers desc,country,
state,city;


-- ============================================================================
-- Objective Question 4
-- Calculate the total revenue and number of invoices for each country, state, and city:
-- ============================================================================


select billing_country as country,
billing_state as state, billing_city as city,
count(invoice_id) as total_invoices,
sum(total) as total_revenue
from invoice
group by billing_country,billing_state,billing_city
order by total_revenue desc;


-- ============================================================================
-- Objective Question 5
-- Find the top 5 customers by total revenue in each country
-- ============================================================================



with customer_revenue as (
select c.country, c.customer_id, c.first_name,
c.last_name,
sum(i.total) as total_revenue
from customer c
inner join invoice i on c.customer_id = i.customer_id
group by c.country, c.customer_id, c.first_name,
c.last_name
),
ranked_customers as (
select country, customer_id, first_name, last_name,
total_revenue,
dense_rank() over (partition by country order by total_revenue desc
) as customer_rank
from customer_revenue
)
SELECT country,customer_id,
concat(first_name, ' ', last_name) as customer_name,
total_revenue,customer_rank
from ranked_customers
where customer_rank <= 5
order by country,customer_rank,
total_revenue desc;


-- ============================================================================
-- Objective Question 6
-- Identify the top-selling track for each customer
-- ============================================================================


with customer_track_sales as (
select c.customer_id,
concat(c.first_name, ' ', c.last_name) as customer_name,
t.track_id, t.name as track_name,
sum(il.quantity) as total_purchases
from customer c 
inner join invoice i on c.customer_id = i.customer_id
inner join invoice_line il on i.invoice_id = il.invoice_id
inner join track t on il.track_id = t.track_id
group by c.customer_id, c.first_name, c.last_name,
t.track_id,t.name
),
ranked_tracks as (
select customer_id, customer_name, track_name,
total_purchases,
dense_rank() over (partition by customer_id
order by total_purchases desc
) as track_rank
from customer_track_sales
)
select customer_id,customer_name, track_name,
total_purchases
from ranked_tracks
where track_rank = 1
order by customer_name;


-- ============================================================================
-- Objective Question 7
-- Are there any patterns or trends in customer purchasing behavior 
-- (e.g., frequency of purchases, preferred payment methods, average order value)?
-- ============================================================================


select c.customer_id,
concat(c.first_name, ' ', c.last_name) as customer_name,
count(i.invoice_id) as purchase_frequency,
round(avg(i.total), 2) as average_order_value,
round(sum(i.total), 2) as total_spent
from customer c
inner join invoice i on c.customer_id = i.customer_id
group by c.customer_id, c.first_name, c.last_name
order by purchase_frequency desc,
total_spent desc;

-- ============================================================================
-- Objective Question 8
-- What is the customer churn rate?
-- ============================================================================


with customer_last_purchase as (
select c.customer_id,
concat(c.first_name, ' ', c.last_name) as customer_name,
max(i.invoice_date) as last_purchase_date
from customer c
inner join invoice i on c.customer_id = i.customer_id
group by c.customer_id, c.first_name, c.last_name
),
latest_date as (
select max(invoice_date) as max_invoice_date
from invoice
)
select count(*) as total_customers,
sum(
case when datediff(ld.max_invoice_date, clp.last_purchase_date) > 90 then 1
else 0
end) as churned_customers,
round(sum(
case when datediff(ld.max_invoice_date, clp.last_purchase_date) > 90 then 1
else 0
end) * 100.0 / count(*),2) as churn_rate_percentage
from customer_last_purchase clp
cross join latest_date ld;


-- ============================================================================
-- Objective Question 9
-- Calculate the percentage of total sales contributed by each genre in the USA 
-- and identify the best-selling genres and artists.
-- ============================================================================




WITH usa_sales as (
select g.name as genre_name, ar.name as artist_name,
il.quantity
from customer c
inner join invoice i on c.customer_id = i.customer_id
inner join invoice_line il on i.invoice_id = il.invoice_id
inner join track t on il.track_id = t.track_id
inner join genre g on t.genre_id = g.genre_id
inner join album al on t.album_id = al.album_id
inner join artist ar on al.artist_id = ar.artist_id
where c.country = 'USA'
),
genre_sales as (
select genre_name, artist_name,
sum(quantity) as total_sales
from usa_sales
group by genre_name,artist_name
),
overall_sales as (
select sum(total_sales) as grand_total_sales
from genre_sales
)
select gs.genre_name, gs.artist_name,
gs.total_sales,
round((gs.total_sales * 100.0 / os.grand_total_sales), 2) as sales_percentage
from genre_sales gs
cross join overall_sales os
order by gs.total_sales desc,
sales_percentage desc;


-- ============================================================================
-- Objective Question 10
-- Find customers who have purchased tracks from at least 3 different genres
-- ============================================================================


select c.customer_id,
concat(c.first_name, ' ', c.last_name) as customer_name,
count(distinct g.genre_id) as genres_purchased
from customer c
inner join invoice i on c.customer_id = i.customer_id
inner join invoice_line il on i.invoice_id = il.invoice_id
inner join track t on il.track_id = t.track_id
inner join genre g on t.genre_id = g.genre_id
group by c.customer_id, c.first_name, c.last_name
having count(distinct g.genre_id) >= 3
order by genres_purchased desc, customer_name;


-- ============================================================================
-- Objective Question 11
-- Rank genres based on their sales performance in the USA
-- ============================================================================


with genre_sales as (
select g.genre_id, g.name AS genre_name,
sum(il.quantity) as total_sales
from customer c
inner join invoice i on c.customer_id = i.customer_id
inner join invoice_line il on i.invoice_id = il.invoice_id
inner join track t on il.track_id = t.track_id
inner join genre g on t.genre_id = g.genre_id
where c.country = 'USA'
group by g.genre_id, g.name)                        
select genre_name,total_sales,
dense_rank() over(order by total_sales desc
) as genre_rank
from genre_sales
order by genre_rank,genre_name;


-- ============================================================================
-- Objective Question 12
-- Identify customers who have not made a purchase in the last 3 months
-- ============================================================================



with last_purchase as (
select c.customer_id,
concat(c.first_name, ' ', c.last_name) as customer_name,
c.country,
max(i.invoice_date) as last_purchase_date
from customer c
inner join invoice i on c.customer_id = i.customer_id
group by c.customer_id, c.first_name,c.last_name,
c.country
),
latest_invoice as (
select max(invoice_date) as latest_invoice_date
from invoice
)
select lp.customer_id, lp.customer_name, lp.country,
lp.last_purchase_date
from last_purchase lp
cross join latest_invoice li
where lp.last_purchase_date < date_sub(li.latest_invoice_date, interval 3 month)
order by lp.last_purchase_date;


-- ============================================================================
-- Subjective Question 
-- ============================================================================

-- ============================================================================
-- Subjective Question  1 
-- Recommend the three albums from the new record label that should be prioritised for advertising 
-- and promotion in the USA based on genre sales analysis.
-- ============================================================================


select al.album_id, al.title as album_name,
ar.name as artist_name,g.name as genre_name,
sum(il.quantity) as total_sales
from customer c
inner join invoice i on c.customer_id = i.customer_id
inner join invoice_line il on i.invoice_id = il.invoice_id
inner join track t on il.track_id = t.track_id
inner join album al on t.album_id = al.album_id
inner join artist ar on al.artist_id = ar.artist_id
inner join genre g on t.genre_id = g.genre_id
where c.country = 'USA'
group by al.album_id, al.title, ar.name,g.name
order by total_sales desc
limit 3;


-- ============================================================================
-- Subjective Question 2
-- Determine the top-selling genres in countries other than the USA
-- and identify any commonalities or differences.
-- ============================================================================


with genre_sales as (
select c.country, g.name as genre_name,
sum(il.quantity) as total_sales
from customer c
inner join invoice i on c.customer_id = i.customer_id
inner join invoice_line il on i.invoice_id = il.invoice_id
inner join track t on il.track_id = t.track_id
inner join genre g on t.genre_id = g.genre_id
where c.country <> 'USA'
group by c.country,g.name
),
ranked_genres as (
select country, genre_name,
total_sales,
dense_rank() over (partition by country
order by total_sales desc
) as genre_rank
from genre_sales
)
select country, genre_name,
total_sales, genre_rank
from ranked_genres
where genre_rank = 1
order by country;


-- ============================================================================
-- Subjective Question 3
-- Customer Purchasing Behavior Analysis: How do the purchasing habits (frequency, basket size, spending amount)
-- of long-term customers differ from those of new customers? 
-- What insights can these patterns provide about customer loyalty and retention strategies?
-- ============================================================================


with customer_metrics as (
select c.customer_id,
concat(c.first_name, ' ', c.last_name) as customer_name,
min(i.invoice_date) as first_purchase_date,
count(distinct i.invoice_id) as purchase_frequency,
round(sum(il.quantity) / count(distinct i.invoice_id), 2) as avg_basket_size,
round(sum(i.total), 2) as total_spending
from customer c
inner join invoice i on c.customer_id = i.customer_id
inner join invoice_line il on i.invoice_id = il.invoice_id
group by c.customer_id, c.first_name, c.last_name
),
customer_category as (
select *, 
case when first_purchase_date <= (
select date_sub(max(invoice_date), interval 6 month)
from invoice
)
then 'Long-Term Customer'
else 'New Customer'
end as customer_type
from customer_metrics
)
select customer_type,
count(customer_id) as total_customers,
round(avg(purchase_frequency), 2) as avg_purchase_frequency,
round(avg(avg_basket_size), 2) as avg_basket_size,
round(avg(total_spending), 2) as avg_total_spending
from customer_category
group by customer_type;


-- ============================================================================
-- Subjective Question 4
-- Product Affinity Analysis: Which music genres, artists, or albums are frequently purchased together by customers?
-- How can this information guide product recommendations and cross-selling initiatives?
-- ============================================================================


select
t1.name AS track_1,
t2.name AS track_2,
count(*) as times_purchased_together
from invoice_line il1
inner join invoice_line il2 on il1.invoice_id = il2.invoice_id
and il1.track_id < il2.track_id
inner join track t1 on il1.track_id = t1.track_id
inner join track t2 on il2.track_id = t2.track_id
group by t1.name,t2.name
order by times_purchased_together desc
limit 10;


-- ============================================================================
-- Subjective Question  5
-- Regional Market Analysis: Do customer purchasing behaviors and churn rates vary across different geographic regions or store locations? 
-- How might these correlate with local demographic or economic factors?
-- ============================================================================


with customer_last_purchase as(
select c.customer_id, c.country,
c.state, c.city,
max(i.invoice_date) as last_purchase_date,
count(i.invoice_id) as total_orders,
sum(i.total) as total_revenue,
avg(i.total) as avg_order_value
from customer c
inner join invoice i on c.customer_id = i.customer_id
group by c.customer_id, c.country, c.state, c.city
),
latest_invoice as (
select max(invoice_date) as latest_invoice_date from invoice
)
select clp.country, clp.state, clp.city,
count(clp.customer_id) as total_customers,
sum(clp.total_orders) as total_orders,
round(sum(clp.total_revenue), 2) as total_revenue,
round(avg(clp.avg_order_value), 2) as average_order_value,
sum(case when clp.last_purchase_date < date_sub(li.latest_invoice_date, interval 3 month) then 1
else 0
end) as estimated_churned_customers
from customer_last_purchase clp
cross join latest_invoice li
group by clp.country, clp.state, clp.city
order by total_revenue desc;

-- ============================================================================
-- Subjective Question  6
-- Customer Risk Profiling: Based on customer profiles (age, gender, location, purchase history), 
-- which customer segments are more likely to churn or pose a higher risk of reduced spending?
-- What factors contribute to this risk?
-- ============================================================================


with customer_profile as (
select c.customer_id,
concat(c.first_name, ' ', c.last_name) as customer_name,
c.country, c.state, c.city,
count(i.invoice_id) as purchase_frequency,
round(sum(i.total), 2) as total_spending,
round(avg(i.total), 2) as average_order_value,
max(i.invoice_date) as last_purchase_date
from customer c
inner join invoice i on c.customer_id = i.customer_id
group by c.customer_id, c.first_name, c.last_name,
c.country, c.state, c.city
),
latest_invoice as (
select
max(invoice_date) as latest_invoice_date
from invoice
)
SELECT cp.customer_id, cp.customer_name,
cp.country, cp.state,cp.city, cp.purchase_frequency,
cp.total_spending, cp.average_order_value, cp.last_purchase_date,
case
when cp.last_purchase_date < date_sub(li.latest_invoice_date, interval 6 month) then 'High Risk'
when cp.last_purchase_date < date_sub(li.latest_invoice_date, interval 3 month) then 'Medium Risk'
else 'Low Risk'
end AS risk_level
from customer_profile cp
cross join latest_invoice li
order by risk_level, total_spending desc;


-- ============================================================================
-- Subjective Question  7
-- Customer Lifetime Value Modeling: How can you leverage customer data (tenure, purchase history, engagement)
-- to predict the lifetime value of different customer segments? 
-- This could inform targeted marketing and loyalty program strategies.
-- Can you observe any common characteristics or purchase patterns among customers who have stopped purchasing?
-- ============================================================================


with customer_summary as(
select c.customer_id,
concat(c.first_name, ' ', c.last_name) as customer_name, c.country,
min(i.invoice_date) as first_purchase_date,
max(i.invoice_date) as last_purchase_date,
count(i.invoice_id) as purchase_frequency,
round(sum(i.total), 2) as total_spending,
round(avg(i.total), 2) as average_order_value
from customer c
inner join invoice i
on c.customer_id = i.customer_id
group by c.customer_id, c.first_name, c.last_name,c.country
),
latest_invoice as (
select max(invoice_date) as latest_invoice_date
from invoice
)
select cs.customer_id,cs.customer_name, cs.country,
cs.first_purchase_date, cs.last_purchase_date,
cs.purchase_frequency, cs.average_order_value, cs.total_spending,
case
when cs.total_spending >= 45 then 'High CLV'
when cs.total_spending >= 25 then 'Medium CLV'
else 'Low CLV'
end as clv_segment,
case when cs.last_purchase_date < 
date_sub(li.latest_invoice_date, interval 3 month) 
then 'Potentially Churned'
else 'Active'
end as customer_status
from customer_summary cs
cross join latest_invoice li
order by total_spending desc;


-- ============================================================================
-- Subjective Question  8
-- If data on promotional campaigns (discounts, events, email marketing) is available, 
-- how could you measure their impact on customer acquisition, retention, and overall sales?
-- ============================================================================


select pc.campaign_name,
count(distinct c.customer_id) as customers_reached,
count(distinct i.customer_id) as customers_converted,
round(sum(i.total), 2) as total_sales,
round(avg(i.total), 2) as average_order_value,
count(i.invoice_id) as total_orders
from promotional_campaign pc
inner join customer_campaign cc 
on pc.campaign_id = cc.campaign_id
inner join customer c on cc.customer_id = c.customer_id
left join invoice i on c.customer_id = i.customer_id
where i.invoice_date between pc.start_date and pc.end_date
group by pc.campaign_name
order by total_sales desc;



-- ============================================================================
-- Subjective Question  10
-- How can you alter the "Albums" table to add a new column named "ReleaseYear" of type
-- INTEGER to store the release year of each album?
-- ============================================================================

alter table album
add column ReleaseYear int;

-- ============================================================================
-- Subjective Question  11
-- Chinook is interested in understanding the purchasing behavior of customers based on their geographical location. 
-- They want to know the average total amount spent by customers from each country,
-- along with the number of customers and the average number of tracks purchased per customer.
-- Write an SQL query to provide this information.
-- ============================================================================


with customer_summary as (
select c.customer_id,c.country,
sum(i.total) as total_spent,
sum(il.quantity) as total_tracks
from customer c
inner join invoice i on c.customer_id = i.customer_id
inner join invoice_line il on i.invoice_id = il.invoice_id
group by c.customer_id,c.country
)
select country,
count(customer_id) as number_of_customers,
round(avg(total_spent), 2) as average_amount_spent,
round(avg(total_tracks), 2) as average_tracks_purchased
from customer_summary
group by country
order by average_amount_spent desc,country;
