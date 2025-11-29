use chinook;

-- 1. Find rows in the employee table that contain NULL values
select *
from employee
where employee_id is null
   or last_name is null
   or first_name is null
   or title is null
   or reports_to is null
   or birthdate is null
   or hire_date is null
   or address is null
   or city is null
   or state is null
   or country is null
   or postal_code is null
   or phone is null
   or fax is null
   or email is null;

-- 2. View employee details with NULL values replaced using coalesce
select
    employee_id,
    last_name,
    first_name,
    title,
    coalesce(reports_to, 'NA') as reports_to,
    birthdate,
    hire_date,
    address,
    city,
    state,
    country,
    postal_code,
    phone,
    fax,
    email
from employee;

-- 3. Identify nulls in the track table
select *
from track
where name is null
   or album_id is null
   or media_type_id is null
   or genre_id is null
   or milliseconds is null
   or bytes is null
   or unit_price is null;

-- 4. Replace missing composer names with "NA"
select
    track_id,
    name,
    album_id,
    media_type_id,
    genre_id,
    coalesce(composer, 'NA') as composer,
    milliseconds,
    bytes,
    unit_price
from track;

-- 5. Find nulls in customer table
select *
from customer
where customer_id is null
   or first_name is null
   or last_name is null
   or address is null
   or city is null
   or country is null
   or email is null
   or support_rep_id is null;

-- 6. Replace nullable fields in customer table using coalesce
select
    customer_id,
    first_name,
    last_name,
    coalesce(company, 'NA') as company,
    address,
    city,
    coalesce(state, 'NA') as state,
    country,
    coalesce(postal_code, 'NA') as postal_code,
    coalesce(phone, 'NA') as phone,
    coalesce(fax, 'NA') as fax,
    email,
    support_rep_id
from customer;

-- 7. Top 10 best-selling tracks in USA by quantity
select
    t.track_id,
    t.name as track_name,
    sum(il.quantity) as total_quantity_sold
from track t
join invoice_line il on t.track_id = il.track_id
join invoice i on il.invoice_id = i.invoice_id
join customer c on i.customer_id = c.customer_id
where c.country = 'USA'
group by t.track_id, t.name
order by total_quantity_sold desc
limit 10;

-- 8. Highest-selling artist in USA by quantity
select
    ar.artist_id,
    ar.name as artist_name,
    sum(il.quantity) as total_quantity_sold
from track t
join album al on t.album_id = al.album_id
join artist ar on al.artist_id = ar.artist_id
join invoice_line il on t.track_id = il.track_id
join invoice i on il.invoice_id = i.invoice_id
join customer c on i.customer_id = c.customer_id
where c.country = 'USA'
group by ar.artist_id, ar.name
order by total_quantity_sold desc
limit 1;
-- 9.demographic 
select
    country,
    coalesce(state, 'NA') AS state,
    city,
    count(customer_id) AS customer_count
from customer
group by country, state, city
order by  country, state, city;

-- 10th.the total revenue and number of invoices for each country, state, and city
select
    c.country,
    coalesce(c.state, 'NA') as state,
    c.city,
    sum(i.total) as total_revenue,
    count(i.invoice_id) as number_of_invoice
from customer as c
join invoice as i on c.customer_id = i.customer_id
group by c.country, state, c.city
order by total_revenue desc;

-- 11.Identify the top-selling track for each customer
with customer_total_tracks as (
    select
        c.customer_id,
        concat(c.first_name, ' ', c.last_name) as customer_name,
        sum(il.quantity) as total_quantity
    from customer as c
    join invoice as i on c.customer_id = i.customer_id
    join invoice_line as il on i.invoice_id = il.invoice_id
    group by c.customer_id, customer_name
),

customer_top_track as (
    select
        ctt.customer_id,
        ctt.customer_name,
        ctt.total_quantity,
        row_number() over (
            partition by ctt.customer_id
            order by ctt.total_quantity desc
        ) as top_rank,
        t.track_id,
        t.name as track_name
    from customer_total_tracks ctt
    join invoice as i on ctt.customer_id = i.customer_id
    join invoice_line as il on i.invoice_id = il.invoice_id
    join track as t on il.track_id = t.track_id
)

select
    customer_id,
    customer_name,
    track_name,
    total_quantity
from customer_top_track
where top_rank = 1
order by customer_id;


-- 12th. Find best-selling genres for the top artist in USA
with top_artist as (
    select ar.artist_id
    from track t
    join album al on t.album_id = al.album_id
    join artist ar on al.artist_id = ar.artist_id
    join invoice_line il on t.track_id = il.track_id
    join invoice i on il.invoice_id = i.invoice_id
    join customer c on i.customer_id = c.customer_id
    where c.country = 'USA'
    group by ar.artist_id
    order by sum(il.quantity) desc
    limit 1
)
select
    g.genre_id,
    g.name as genre_name,
    sum(il.quantity) as total_quantity_sold
from track t
join genre g on t.genre_id = g.genre_id
join album al on t.album_id = al.album_id
join artist ar on al.artist_id = ar.artist_id
join invoice_line il on t.track_id = il.track_id
join invoice i on il.invoice_id = i.invoice_id
join customer c on i.customer_id = c.customer_id
where ar.artist_id = (select artist_id from top_artist)
  and c.country = 'USA'
group by g.genre_id, g.name
order by total_quantity_sold desc
limit 10;

-- 13.customer churn rate
with reference_date as (
    select
        date_sub(recent_date, interval 1 year) as cutoff_date
    from (
        select
            max(invoice_date) as recent_date
        from invoice
    ) as temp
),

inactive_customers as (
    select
        c.customer_id,
        concat(c.first_name, ' ', c.last_name) as customer_name,
        max(i.invoice_date) as last_purchase_date
    from customer as c
    join invoice as i on c.customer_id = i.customer_id
    group by c.customer_id, customer_name
    having max(i.invoice_date) is null
        or max(i.invoice_date) < (
            select cutoff_date from reference_date
        )
)

select
    (select count(*) from inactive_customers) /
    (select count(*) from customer) * 100 as churn_rate;

-- 14identify the best-selling genres and artists.
with genre_sales_by_country as (
    select
        sum(il.quantity * t.unit_price) as sales,
        g.name as genre_name
    from invoice_line as il
    join track as t on il.track_id = t.track_id
    join genre as g on t.genre_id = g.genre_id
    join invoice as i on il.invoice_id = i.invoice_id
    join customer as c on i.customer_id = c.customer_id
    where c.country = 'usa'
    group by genre_name
    order by sales desc
),

total_sales_by_genre as (
    select
        sum(sales) as total_sales
    from genre_sales_by_country
)

select
    genre_name,
    sales,
    round(sales / (select * from total_sales_by_genre) * 100, 2) as genre_percentage
from genre_sales_by_country;

-- 15th

with genre_artist_sales as (
    select
        sum(il.quantity * t.unit_price) as sales,
        g.name as genre_name,
        a.name as artist_name
    from invoice_line as il
    join track as t on il.track_id = t.track_id
    join genre as g on t.genre_id = g.genre_id
    join invoice as i on il.invoice_id = i.invoice_id
    join customer as c on i.customer_id = c.customer_id
    join album as al on t.album_id = al.album_id
    join artist as a on al.artist_id = a.artist_id
    where c.country = 'usa'
    group by genre_name, artist_name
    order by sales desc
)

select
    genre_name,
    artist_name,
    sales,
    dense_rank() over(partition by genre_name order by sales desc) as artist_rank
from genre_artist_sales;

-- 16. Top 5 customers by total revenue
select 
    c.customer_id,
    c.first_name,
    c.last_name,
    sum(i.total) as total_spent
from customer c
join invoice i on c.customer_id = i.customer_id
group by c.customer_id, c.first_name, c.last_name
order by total_spent desc
limit 5;


-- 17	Rank genres based on their sales performance in the USA
select
    g.name as genre,
    sum(il.unit_price * il.quantity) as total_sales,
    dense_rank() over (order by sum(il.unit_price * il.quantity) desc) as sales_rank
from invoice i
join invoice_line il on i.invoice_id = il.invoice_id
join track t on il.track_id = t.track_id
join genre g on t.genre_id = g.genre_id
where i.billing_country = 'usa'
group by g.name;




-- 18. Each employee with their manager's name
select 
    e.employee_id,
    e.first_name as employee_first_name,
    e.last_name as employee_last_name,
    m.first_name as manager_first_name,
    m.last_name as manager_last_name
from employee e
left join employee m on e.reports_to = m.employee_id;

-- 19. Genre with highest total sales
select 
    g.name as genre,
    sum(il.unit_price * il.quantity) as total_sales
from invoice_line il
join track t on il.track_id = t.track_id
join genre g on t.genre_id = g.genre_id
group by g.genre_id
order by total_sales desc
limit 1;

-- 20. Total revenue per month
select 
    date_format(invoice_date, '%Y-%m') as month,
    sum(total) as monthly_revenue
from invoice
group by date_format(invoice_date, '%Y-%m')
order by month;

-- 21. Invoices where billing country differs from customer's country
select 
    i.invoice_id,
    c.customer_id,
    c.country as customer_country,
    i.billing_country
from invoice i
join customer c on i.customer_id = c.customer_id
where c.country <> i.billing_country;

-- 22. Customer purchasing patterns
select
    c.customer_id,
    c.first_name,
    c.last_name,
    count(i.invoice_id) as purchase_frequency,
    sum(i.total) as total_spent,
    avg(i.total) as avg_order_value,
    count(distinct i.billing_country) as unique_billing_countries
from customer c
join invoice i on c.customer_id = i.customer_id
group by c.customer_id, c.first_name, c.last_name
order by total_spent desc;

-- 23. Customers who never purchased
select 
    c.customer_id,
    c.first_name,
    c.last_name
from customer c
left join invoice i on c.customer_id = i.customer_id
where i.invoice_id is null;

-- 24. Count tracks in each playlist
select 
    p.playlist_id,
    p.name as playlist_name,
    count(pt.track_id) as total_tracks
from playlist p
left join playlist_track pt on p.playlist_id = pt.playlist_id
group by p.playlist_id, p.name;

-- 25. Artist whose tracks were purchased most
select 
    ar.artist_id,
    ar.name as artist_name,
    count(il.invoice_line_id) as purchased_count
from invoice_line il
join track t on il.track_id = t.track_id
join album al on t.album_id = al.album_id
join artist ar on al.artist_id = ar.artist_id
group by ar.artist_id
order by purchased_count desc
limit 1;

-- 26. Top 5 customers by revenue per country
with customer_spend as (
    select
        c.customer_id,
        c.first_name,
        c.last_name,
        c.country,
        sum(i.total) as total_spent
    from customer c
    join invoice i on c.customer_id = i.customer_id
    group by c.customer_id, c.first_name, c.last_name, c.country
),
ranked_customers as (
    select
        *,
        row_number() over (partition by country order by total_spent desc) as rn
    from customer_spend
)
select
    customer_id,
    first_name,
    last_name,
    country,
    total_spent
from ranked_customers
where rn <= 5
order by country, total_spent desc;

-- 27. Top 3 countries generating highest revenue
select 
    billing_country,
    sum(total) as country_revenue
from invoice
group by billing_country
order by country_revenue desc
limit 3;

-- 28. Number of tracks in each media type
select 
    mt.name as media_type,
    count(t.track_id) as total_tracks
from media_type mt
left join track t on mt.media_type_id = t.media_type_id
group by mt.media_type_id, mt.name;

-- 29. Rank customers based on total spending
select
    c.customer_id,
    c.first_name,
    c.last_name,
    sum(i.total) as total_spent,
    rank() over (order by sum(i.total) desc) as spending_rank
from customer c
join invoice i on c.customer_id = i.customer_id
group by c.customer_id, c.first_name, c.last_name;

-- 30. Invoice total and running revenue
select
    invoice_id,
    invoice_date,
    total,
    sum(total) over (order by invoice_date) as running_revenue
from invoice
order by invoice_date;



-- 31 Top Albums by Sales in USA by Genre

select
    g.name as genre_name,
    al.title as album_title,
    sum(il.quantity * tr.unit_price) as total_sales,
    dense_rank() over (order by sum(il.quantity * tr.unit_price) desc) as sales_rank
from track tr
join album al on tr.album_id = al.album_id
join invoice_line il on tr.track_id = il.track_id
join invoice inv on il.invoice_id = inv.invoice_id
join customer cust on inv.customer_id = cust.customer_id
join genre g on tr.genre_id = g.genre_id
where cust.country = 'USA'
group by genre_name, album_title
order by sales_rank
limit 3;
-- 32
select
g.name as genre_name,
sum(il.quantity) as total_Quantity
from track t
join invoice_line il on t.track_id = il.track_id
join invoice i on il.invoice_id = i.invoice_id
join customer c on i.customer_id = c.customer_id
join genre g on t.genre_id = g.genre_id
where c.country <> "USA"
group by genre_name
order by total_Quantity desc;

-- 33
with usa_sales as (
  select
    g.genre_id,
    g.name as genre_name,
    sum(il.quantity) as total_quantity_sold
  from track t
  join invoice_line il on t.track_id = il.track_id
  join invoice i on il.invoice_id = i.invoice_id
  join customer c on i.customer_id = c.customer_id
  join genre g on t.genre_id = g.genre_id
  where c.country = 'USA'
  group by g.genre_id, g.name
),
non_usa_sales as (
  select
    g.genre_id,
    g.name as genre_name,
    sum(il.quantity) as total_quantity_sold
  from track t
  join invoice_line il on t.track_id = il.track_id
  join invoice i on il.invoice_id = i.invoice_id
  join customer c on i.customer_id = c.customer_id
  join genre g on t.genre_id = g.genre_id
  where c.country <> 'USA'
  group by g.genre_id, g.name
)
select
  u.genre_id,
  u.genre_name,
  u.total_quantity_sold + coalesce(n.total_quantity_sold, 0) as genre_total,
  round(u.total_quantity_sold * 100.0 / greatest(u.total_quantity_sold + coalesce(n.total_quantity_sold,0),1), 2) as usa_percentage,
  round(coalesce(n.total_quantity_sold,0) * 100.0 / greatest(u.total_quantity_sold + coalesce(n.total_quantity_sold,0),1), 2) as non_usa_percentage
from usa_sales u
left join non_usa_sales n on u.genre_id = n.genre_id
order by genre_total desc;

-- 34. Count customers managed by each employee
select
    e.employee_id,
    e.first_name,
    e.last_name,
    count(c.customer_id) as total_customers
from employee e
left join customer c on e.employee_id = c.support_rep_id
group by e.employee_id, e.first_name, e.last_name;

-- 35. Customers who spent more than average
with spending as (
    select
        customer_id,
        sum(total) as total_spent
    from invoice
    group by customer_id
),
avg_val as (
    select avg(total_spent) as avg_spent from spending
)
select
    s.customer_id,
    s.total_spent
from spending s
join avg_val a
where s.total_spent > a.avg_spent;



-- 36

with purchase_statistics as (
    select
        c.customer_id,
        count(il.invoice_id) as purchase_count,
        sum(il.quantity) as total_items_bought,
        sum(i.total) as total_spent,
        avg(i.total) as avg_spent_per_order,
        datediff(max(i.invoice_date), min(i.invoice_date)) as customer_lifetime_days
    from customer c
    join invoice i on c.customer_id = i.customer_id
    join invoice_line il on i.invoice_id = il.invoice_id
    group by c.customer_id
),
customer_segmentation as (
    select
        customer_id,
        purchase_count,
        total_items_bought,
        total_spent,
        avg_spent_per_order,
        customer_lifetime_days,
        case
            when customer_lifetime_days < 365 then 'recent'
            else 'long-term'
        end as customer_category
    from purchase_statistics
)
select
    customer_category,
    round(avg(purchase_count), 2) as average_purchase_frequency,
    round(avg(total_items_bought), 2) as average_basket_size,
    round(avg(total_spent), 2) as average_spending,
    round(avg(avg_spent_per_order), 2) as average_order_value
from customer_segmentation
group by customer_category;
-- 37.
-- (i) Track Combination Analysis
with track_pair_combination as (
    select
        il1.track_id as track1,
        il2.track_id as track2,
        count(*) as time_purchased_together
    from invoice_line il1
    join invoice_line il2 
        on il1.invoice_id = il2.invoice_id 
        and il1.track_id < il2.track_id
    group by track1, track2
),

-- (ii) Genre Affinity Analysis
genre_pair_combination as (
    select
        t1.genre_id as genre_id_1,
        t2.genre_id as genre_id_2,
        count(*) as times_purchased_together
    from track_pair_combination tc
    join track t1 on tc.track1 = t1.track_id
    join track t2 on tc.track2 = t2.track_id
    where t1.genre_id <> t2.genre_id
    group by t1.genre_id, t2.genre_id
)

-- (iii) Final Result: Most Purchased Genre Pairs
select
    g1.name as genre_1,
    g2.name as genre_2,
    gc.times_purchased_together
from genre_pair_combination gc
join genre g1 on gc.genre_id_1 = g1.genre_id
join genre g2 on gc.genre_id_2 = g2.genre_id
order by gc.times_purchased_together desc;

-- 38
with track_combination as (
    select
        il1.track_id as track1,
        il2.track_id as track2,
        count(*) as time_purchased_together
    from invoice_line il1
    join invoice_line il2 
        on il1.invoice_id = il2.invoice_id
        and il1.track_id < il2.track_id
    group by track1, track2
),

artist_combination as (
    select
        a1.artist_id as artist1,
        a2.artist_id as artist2,
        count(*) as time_purchased_together
    from track_combination tc
    join track t1 on tc.track1 = t1.track_id
    join album al1 on t1.album_id = al1.album_id
    join artist a1 on al1.artist_id = a1.artist_id
    join track t2 on tc.track2 = t2.track_id
    join album al2 on t2.album_id = al2.album_id
    join artist a2 on al2.artist_id = a2.artist_id
    where a1.artist_id <> a2.artist_id
    group by a1.artist_id, a2.artist_id
)

select
    a1.name as artist_1,
    a2.name as artist_2,
    ac.time_purchased_together
from artist_combination ac
join artist a1 on ac.artist1 = a1.artist_id
join artist a2 on ac.artist2 = a2.artist_id
order by ac.time_purchased_together desc;


-- 39
-- 39. album combinations purchased together

with track_combination as (
    select
        il1.track_id as track1,
        il2.track_id as track2,
        count(*) as time_purchased_together
    from invoice_line il1
    join invoice_line il2 
        on il1.invoice_id = il2.invoice_id
        and il1.track_id < il2.track_id
    group by track1, track2
),

album_combination as (
    select
        al1.album_id as album_1,
        al2.album_id as album_2,
        count(*) as time_purchased_together
    from track_combination tc
    join track t1 on tc.track1 = t1.track_id
    join album al1 on t1.album_id = al1.album_id
    join track t2 on tc.track2 = t2.track_id
    join album al2 on t2.album_id = al2.album_id
    where al1.album_id <> al2.album_id
    group by al1.album_id, al2.album_id
)

select
    a1.title as album_1,
    a2.title as album_2,
    ac.time_purchased_together
from album_combination ac
join album a1 on ac.album_1 = a1.album_id
join album a2 on ac.album_2 = a2.album_id
order by ac.time_purchased_together desc;

-- 40. Employees hired after their managers
select
    e.employee_id,
    e.first_name,
    e.last_name,
    e.hire_date as employee_hire_date,
    m.first_name as manager_first_name,
    m.last_name as manager_last_name,
    m.hire_date as manager_hire_date
from employee e
join employee m on e.reports_to = m.employee_id
where e.hire_date > m.hire_date;

-- 41
with customer_purchase_summary as (
    select
        c.customer_id,
        count(i.invoice_id) as total_purchase_frequency,
        sum(i.total) as total_spending,
        avg(i.total) as avg_order_value
    from invoice i
    join customer c on i.customer_id = c.customer_id
    group by c.customer_id
),

customer_location_summary as (
    select
        c.customer_id,
        c.country,
        coalesce(c.state, 'Not Available') as state,
        c.city,
        cps.total_purchase_frequency,
        cps.total_spending,
        cps.avg_order_value
    from customer c
    join customer_purchase_summary cps 
        on c.customer_id = cps.customer_id
)

select
    country,
    state,
    city,
    round(count(distinct customer_id), 2) as total_customers,
    round(sum(total_purchase_frequency), 2) as total_purchases,
    round(sum(total_spending), 2) as total_spending,
    round(avg(avg_order_value), 2) as avg_order_value,
    round(avg(total_spending), 2) as avg_spending_per_customer
from customer_location_summary
group by country, state, city
order by total_spending desc;


-- 42Regional Churn Rate Analysis
with latest_purchase_by_region as (
    select
        c.customer_id,
        c.country,
        coalesce(c.state, 'NA') as state,
        c.city,
        max(i.invoice_date) as latest_purchase_date
    from customer c
    join invoice i on c.customer_id = i.customer_id
    group by c.customer_id, c.country, state, c.city
),

churned_customers_by_region as (
    select
        country,
        state,
        city,
        count(customer_id) as churned_customers
    from latest_purchase_by_region
    where latest_purchase_date < date_sub(curdate(), interval 1 year)
    group by country, state, city
)

select
    cc.country,
    cc.state,
    cc.city,
    cc.churned_customers,
    count(c.customer_id) as total_customers,
    round(cc.churned_customers / count(c.customer_id) * 100, 2) as churn_rate
from churned_customers_by_region cc
join customer c 
    on cc.country = c.country 
   and cc.state = c.state 
   and cc.city = c.city
group by cc.country, cc.state, cc.city
order by churn_rate desc;

-- 43
with details_customer as (
    select
        c.customer_id,
        concat(c.first_name, ' ', c.last_name) as customer_name,
        c.country,
        coalesce(c.state, 'NA') as state,
        c.city,
        max(i.invoice_date) as last_purchase_date,
        count(i.invoice_id) as purchase_frequency,
        sum(i.total) as total_spending,
        avg(i.total) as avg_order_value,
        case
            when max(i.invoice_date) < date_sub(curdate(), interval 1 year) then 'High Risk'
            when sum(i.total) < 100 then 'Medium Risk'
            else 'Low Risk'
        end as risk_profile
    from customer c
    join invoice i on c.customer_id = i.customer_id
    group by 
        c.customer_id,
        customer_name,
        c.country,
        state,
        c.city
    order by total_spending desc
),

details_risk as (
    select
        country,
        state,
        city,
        risk_profile,
        count(customer_id) as num_customer,
        round(avg(total_spending), 2) as avg_total_spending,
        round(avg(purchase_frequency), 2) as avg_purchase_frequency,
        round(avg(avg_order_value), 2) as avg_order_value
    from details_customer
    group by country, state, city, risk_profile
)

select *
from details_risk
order by risk_profile, avg_total_spending desc;

-- 44
with customer_profile as (
    select
        c.customer_id,
        concat(c.first_name, ',', c.last_name) as customer_name,
        c.country,
        coalesce(c.state, 'not available') as state,
        c.city,

        -- first and last purchase dates
        min(i.invoice_date) as first_purchase_date,
        max(i.invoice_date) as last_purchase_date,

        -- customer tenure in days
        datediff(max(i.invoice_date), min(i.invoice_date)) as customer_tenure_days,

        -- total number of purchases
        count(i.invoice_id) as total_purchase,

        -- spending calculations
        sum(i.total) as total_spending,
        avg(i.total) as avg_order_value,

        -- churn status
        case
            when max(i.invoice_date) < date_sub(curdate(), interval 1 year)
            then 'churn'
            else 'active'
        end as status,

        -- customer segment by tenure
        case
            when datediff(max(i.invoice_date), min(i.invoice_date)) >= 365
            then 'long term'
            else 'short term'
        end as customer_segment,

        -- predicted annual spending value
        sum(i.total) / greatest(datediff(max(i.invoice_date), min(i.invoice_date)), 1) * 365
        as predicted_annual_value,

        -- lifetime value
        sum(i.total) as lifetime_value

    from customer c
    join invoice i on c.customer_id = i.customer_id
    group by customer_id
),

segment_summary as (
    select
        customer_segment,
        status as customer_status,         -- fixed here
        count(customer_id) as num_customer,
        avg(customer_tenure_days) as avg_tenure_days,
        avg(total_spending) as avg_lifetime_value,
        avg(predicted_annual_value) as avg_predicted_annual_value
    from customer_profile
    group by customer_segment, status
),

churn_summary as (
    select
        country,
        state,
        city,
        customer_segment,
        count(customer_id) as churned_customer,
        avg(total_spending) as avg_lifetime_value
    from customer_profile
    where status = 'churn'
    group by country, state, city, customer_segment
)

-- final output
select *
from customer_profile;








-- 45

with total_tracks_by_customer as (
select
    i.customer_id,
    sum(il.quantity) as total_tracks
from invoice i
join invoice_line il on i.invoice_id = il.invoice_id
group by i.customer_id
),
customer_purchase_summary as (
select
    c.country,
    c.customer_id,
    sum(i.total) as total_spent,
    ttc.total_tracks
from customer c
join invoice i on c.customer_id = i.customer_id
join total_tracks_by_customer ttc on c.customer_id = ttc.customer_id
group by c.country, c.customer_id, ttc.total_tracks
)
select
    cps.country,
    count(distinct cps.customer_id) as number_of_customers,
    round(avg(cps.total_spent), 2) as average_amount_spent_per_customer,
    round(avg(cps.total_tracks), 2) as average_tracks_purchased_per_customer
from customer_purchase_summary cps
group by cps.country
order by average_amount_spent_per_customer desc;
-- 46. Track names that appear more than once
select
    name,
    count(*) as count_name
from track
group by name
having count(*) > 1;

-- 47. Invoices containing more than 5 items
select
    il.invoice_id,
    count(il.track_id) as item_count
from invoice_line il
group by il.invoice_id
having count(il.track_id) > 5;

-- 48. Revenue generated by each employee through their customers
select
    e.employee_id,
    e.first_name,
    e.last_name,
    sum(i.total) as revenue_generated
from employee e
join customer c on e.employee_id = c.support_rep_id
join invoice i on c.customer_id = i.customer_id
group by e.employee_id, e.first_name, e.last_name;

-- 49. Customers who made purchases from more than one billing country
select
    c.customer_id,
    c.first_name,
    c.last_name,
    count(distinct i.billing_country) as countries_visited
from customer c
join invoice i on c.customer_id = i.customer_id
group by c.customer_id, c.first_name, c.last_name
having count(distinct i.billing_country) > 1;


-- 51. Customers who purchased tracks from at least 3 genres
select
    c.customer_id,
    c.first_name,
    c.last_name,
    count(distinct t.genre_id) as genre_count
from customer c
join invoice i on c.customer_id = i.customer_id
join invoice_line il on i.invoice_id = il.invoice_id
join track t on il.track_id = t.track_id
group by c.customer_id, c.first_name, c.last_name
having count(distinct t.genre_id) >= 3;

-- 52. Customers who have not purchased in last 3 months
select
    c.customer_id,
    c.first_name,
    c.last_name,
    max(i.invoice_date) as last_purchase
from customer c
left join invoice i on c.customer_id = i.customer_id
group by c.customer_id, c.first_name, c.last_name
having max(i.invoice_date) < date_sub(curdate(), interval 3 month)
   or max(i.invoice_date) is null;



-- 54. Average total spent and tracks per customer by country
select
    c.country,
    count(distinct c.customer_id) as total_customers,
    sum(i.total) / count(distinct c.customer_id) as avg_total_spent,
    sum(il.quantity) / count(distinct c.customer_id) as avg_tracks_per_customer
from customer c
join invoice i on c.customer_id = i.customer_id
join invoice_line il on i.invoice_id = il.invoice_id
group by c.country
order by avg_total_spent desc;

-- 55. Impact of promotional campaigns on invoice totals
select
    p.promotionid,
    p.startdate,
    p.enddate,
    count(i.invoice_id) as invoices_during_campaign,
    sum(i.total) as revenue_during_campaign,
    (
        select sum(total)
        from invoice
        where invoice_date between date_sub(p.startdate, interval 30 day) and p.startdate
    ) as revenue_before_campaign,
    (
        select sum(total)
        from invoice
        where invoice_date between p.enddate and date_add(p.enddate, interval 30 day)
    ) as revenue_after_campaign
from promotion p
left join invoice i on i.invoice_date between p.startdate and p.enddate
group by p.promotionid, p.startdate, p.enddate;
