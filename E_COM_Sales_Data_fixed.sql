-- =====================================================================					
--  E-COMMERCE SQL PROJECT : CLEANING + REVISION (MySQL)
--  Data: ShopKart India (Dummy Data), Dec 2025 - Nov 2026
--  
-- =====================================================================					
--  10 TABLES:
--   Raw table  : customers, products, orders, order_items, returns
--   Clean copy : customer_new, product_new, order_new, order_item_new, returns_new

-- =====================================================================					
-- RAW ROW COUNTS (import ke baad check karo):
--   customers 312 | products 56 | orders 1005 | order_items 1644 | returns 75
-- Agar kam aaye to import wizard ne khali number wali rows chhod di hain
-- (order_items me 13, returns me 4). Is script se pehle raw tables me poori rows hona zaroori hai.

-- PART 1: CLEANING
-- =====================================================================					

SET SQL_SAFE_UPDATES = 0;   -- kaam khatam hone par 1 kar dena

-- ============================ 1A. CUSTOMERS =================================
-- Problems: duplicates(12), city case/space(25), gender M/F/male/female(15),
--           khali email(18)
-- ------------------------------------------------------------------------------
-- 1. Duplicate dhundo (GROUP BY se)
SELECT customer_id, COUNT(*) AS cnt
FROM customers
GROUP BY customer_id
HAVING COUNT(*) > 1;

-- 2. Duplicate hatake nayi table (ROW_NUMBER: har group ki pehli row rakho)
DROP TABLE IF EXISTS customer_new;
CREATE TABLE customer_new AS
SELECT customer_id, customer_name, email, gender, city, state, signup_date
FROM (SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY customer_id, customer_name, email, gender, city, state, signup_date
               ORDER BY customer_id
           ) AS rrk
    FROM customers
) AS t
WHERE rrk = 1;
					    -- 12 Duplicate
SELECT COUNT(*) FROM customer_new;          -- 300 (312 - 12)

-- 3. City: pehle extra space, phir Proper Case (mumbai/MUMBAI -> Mumbai)
--    Dhyan: '=' ke saath % nahi chalta, wo sirf LIKE ke saath chalta hai.
UPDATE customer_new SET city = TRIM(city);
UPDATE customer_new SET city = CONCAT(UPPER(LEFT(city, 1)), LOWER(SUBSTRING(city, 2)));

SELECT city, LENGTH(city) AS len, COUNT(*) AS cnt
FROM customer_new GROUP BY city, LENGTH(city) ORDER BY city;   -- 15 cities

-- 4. Gender
UPDATE customer_new
SET gender = CASE
    WHEN LOWER(TRIM(gender)) IN ('m', 'male')   THEN 'Male'
    WHEN LOWER(TRIM(gender)) IN ('f', 'female') THEN 'Female'
    ELSE gender
END;

SELECT gender, COUNT(*) FROM customer_new GROUP BY gender;     -- sirf Male, Female

-- 5. Khali email -> NULL (row delete mat karo )
SELECT COUNT(*) AS khali_email FROM customer_new
WHERE email IS NULL OR TRIM(email) = '';                       -- 18 Khali Email

UPDATE customer_new SET email = NULL WHERE TRIM(email) = '';

-- Galat email pattern (bonus check, khali aana chahiye)
SELECT * FROM customer_new
WHERE email IS NOT NULL AND email NOT LIKE '%@%.%';

-- 6. Date type: text ho to DATE banao (pehle format check, phir MODIFY)
SELECT customer_id, signup_date FROM customer_new
WHERE signup_date NOT REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$';   -- khali aana chahiye
ALTER TABLE customer_new MODIFY COLUMN signup_date DATE;

-- 7. Primary key (CREATE TABLE AS se key nahi banti)
ALTER TABLE customer_new ADD PRIMARY KEY (customer_id);
DESCRIBE customer_new;

-- ============================ 1B. PRODUCTS ==================================
-- Problems: khali brand(4), selling_price < cost_price(3), naam me extra space
--           aur CAPITAL(3)
-- -------------------------------------------------------------------------------
DROP TABLE IF EXISTS product_new;
CREATE TABLE product_new AS SELECT * FROM products;

SELECT COUNT(*) FROM product_new;                              -- 56

-- 1. Naam ke extra space
UPDATE product_new SET product_name = TRIM(product_name);

-- 2. Jo naam POORE CAPITAL me hain 
SELECT product_id, product_name FROM product_new
WHERE BINARY product_name = BINARY UPPER(product_name);        -- 3 rows
-- Inhe manually theek karo :
-- UPDATE product_new SET product_name = 'Sahi Naam' WHERE product_id = <id>;   -- upar wali query ke 3 rows ke liye alag-alag likho

-- 3. Khali brand -> 'Unknown' (brand chart/slicer me dikhta hai, isliye NULL nahi)
SELECT product_id, product_name, brand FROM product_new
WHERE brand IS NULL OR TRIM(brand) = '';                       -- 4 rows
UPDATE product_new SET brand = 'Unknown'
WHERE brand IS NULL OR TRIM(brand) = '';

-- 4. selling_price < cost_price 
SELECT product_id, product_name,
 cost_price, selling_price
FROM product_new
WHERE selling_price < cost_price;         -- cost_price jada tha 
					  -- Selling_price kam 
SELECT p.product_id, p.product_name,
       p.cost_price, p.selling_price,
       MAX(oi.unit_price) AS real_price
FROM product_new AS p
LEFT JOIN order_items AS oi ON p.product_id = oi.product_id
WHERE p.selling_price < p.cost_price
GROUP BY p.product_id, p.product_name, p.cost_price, p.selling_price;

UPDATE product_new AS p
JOIN (
    SELECT product_id, MAX(unit_price) AS real_price
    FROM order_items
    GROUP BY product_id
) AS x ON p.product_id = x.product_id
SET p.selling_price = x.real_price
WHERE p.selling_price < p.cost_price;

ALTER TABLE product_new ADD PRIMARY KEY (product_id);

--  ============================ 1C. ORDERS ====================================
-- Problems: duplicates(5), status case/space(20), payment_mode alag naam(25),
--           date DD-MM-YYYY(10), khali shipping_city(15)
-- -----------------------------------------------------------------------------
DROP TABLE IF EXISTS order_new;
CREATE TABLE order_new AS
SELECT order_id, customer_id, order_date, order_status,
       payment_mode, shipping_city, discount_amount
FROM (SELECT *,
           ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_id) AS rrk
    FROM orders
) AS t
WHERE rrk = 1;

SELECT COUNT(*) FROM order_new;                                -- 1000 (1005 - 5)

-- 1. Status (pehle TRIM, phir case)
UPDATE order_new SET order_status = TRIM(order_status);
UPDATE order_new
SET order_status = CASE LOWER(order_status)
    WHEN 'delivered' THEN 'Delivered'
    WHEN 'cancelled' THEN 'Cancelled'
    WHEN 'pending'   THEN 'Pending'
    ELSE order_status
END;
SELECT order_status, LENGTH(order_status) AS len, COUNT(*) AS cnt
FROM order_new GROUP BY order_status, LENGTH(order_status);    -- 3 rows

-- 2. Payment mode
UPDATE order_new
SET payment_mode = CASE LOWER(TRIM(payment_mode))
    WHEN 'upi'              THEN 'UPI'
    WHEN 'card'             THEN 'Card'
    WHEN 'credit card'      THEN 'Card'
    WHEN 'cod'              THEN 'COD'
    WHEN 'cash on delivery' THEN 'COD'
    WHEN 'netbanking'       THEN 'NetBanking'
    WHEN 'net banking'      THEN 'NetBanking'
    ELSE payment_mode
END;
SELECT payment_mode, COUNT(*) FROM order_new GROUP BY payment_mode;   -- 4 values

-- 3. Date: DD-MM-YYYY (galat) -> YYYY-MM-DD (sahi)
--    REGEXP pattern: ^ shuru, [0-9]{4} chaar ank, - hyphen, $ end
SELECT order_id, order_date FROM order_new
WHERE order_date NOT REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$';    -- 10 rows

-- Preview. STR_TO_DATE ka 2nd part = jo text abhi hai uska format, result
-- hamesha YYYY-MM-DD aata hai. (%d din, %m mahina, %Y 4 ank ka saal)
SELECT order_date, STR_TO_DATE(order_date, '%d-%m-%Y') AS naya
FROM order_new
WHERE order_date REGEXP '^[0-9]{2}-[0-9]{2}-[0-9]{4}$';

UPDATE order_new
SET order_date = STR_TO_DATE(order_date, '%d-%m-%Y')
WHERE order_date REGEXP '^[0-9]{2}-[0-9]{2}-[0-9]{4}$';

ALTER TABLE order_new MODIFY COLUMN order_date DATE;           -- update ke BAAD

SELECT MIN(order_date), MAX(order_date) FROM order_new;        -- 2025-12-01 ... 2026-11-30

-- 4. Khali shipping_city -> customer ki city (ANDAZA hai)
SELECT COUNT(*) FROM order_new
WHERE shipping_city IS NULL OR TRIM(shipping_city) = '';       -- 15

UPDATE order_new AS o
JOIN customer_new AS c ON o.customer_id = c.customer_id
SET o.shipping_city = c.city
WHERE o.shipping_city IS NULL OR TRIM(o.shipping_city) = '';

ALTER TABLE order_new ADD PRIMARY KEY (order_id);


-- ============================ 1D. ORDER_ITEMS ===============================
-- Problems: khali quantity(8), khali unit_price(5)

-- -------------------------------------------------------------------------------
DROP TABLE IF EXISTS order_item_new;
CREATE TABLE order_item_new AS SELECT * FROM order_items;

SELECT COUNT(*) FROM order_item_new;      -- 1644

-- unit_price: product ki selling_price se (andaza: festive discount ignore hua)
UPDATE order_item_new AS oi
JOIN product_new AS p ON oi.product_id = p.product_id
SET oi.unit_price = p.selling_price
WHERE oi.unit_price IS NULL;

-- quantity: 1 maanke (andaza: zyadatar orders me quantity 1 hoti hai)
UPDATE order_item_new SET quantity = 1 WHERE quantity IS NULL;

ALTER TABLE order_item_new ADD PRIMARY KEY (order_item_id);

-- ============================ 1D.RETURNS ===============================
-- Problems: khali refund_amount(4)
-- --------------------------------------------------------------------------
DROP TABLE IF EXISTS returns_new;
CREATE TABLE returns_new AS SELECT * FROM returns;

ALTER TABLE returns_new ADD PRIMARY KEY (return_id); 

-- refund_amount: quantity x unit_price (ye exact hai, andaza nahi)
UPDATE returns_new AS r
JOIN order_item_new AS oi ON r.order_item_id = oi.order_item_id
SET r.refund_amount = oi.quantity * oi.unit_price
WHERE r.refund_amount IS NULL;

SET SQL_SAFE_UPDATES = 1;
-- ==========================================================================
-- Paise ka hisaab 
SELECT SUM(quantity * unit_price) FROM order_item_new;               -- 2570823.40
SELECT SUM(refund_amount) FROM returns_new;                          -- 141914.60 (exact)

-- Cleaning LOG :
--   customers : 312 -> 300 (12 duplicate), 25 city fix, 15 gender fix, 18 email NULL
--   products  : 4 brand 'Unknown', 3 galat price (unit_price ke MAX se), 3 naam fix
--   orders    : 1005 -> 1000 (5 duplicate), 20 status, 25 payment_mode, 10 date,
--               15 shipping_city (customer city se, ASSUMPTION)
--   order_items: -> 1644 , 8 quantity=1 ,
--               5 unit_price = selling_price (ASSUMPTION, discount ignore)
--   returns   : -> 75, 4 refund = quantity x unit_price (exact)
-- ================================== Que-Ans ===================================					
-- BASIC Qus (1 to 10)			
					  
-- 1 Total customers, orders kitne hain?
Select count(*) customer_count from customer_new;  -- customer_count 300
Select count(*) Total_order from order_new;	  -- Total_order 1000
-- -------------------------------------------------
-- 2 Sabse zyada customers kis city me hain? Top 5 dikhao.
select city, count(*) as customer_count
 from customer_new Group By city
 Order BY customer_count DESC limit 5;  
-- -------------------------------------------------
-- 3 Har order_status ke kitne orders hain, aur percentage kitna?
SELECT order_status, COUNT(*) AS total_orders,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM order_new), 2) AS pct
FROM order_new
GROUP BY order_status;
-- -------------------------------------------------
-- 4 Har payment_mode kitni baar use hua?
Select payment_mode,count(*) pay_mode_count
 from order_new group by payment_mode;			
-- -------------------------------------------------
-- 5 Sabse mehenga aur sabse sasta product kaunsa hai?
-- A 
SELECT product_name, selling_price
FROM product_new
WHERE selling_price = (SELECT MAX(selling_price) FROM product_new)
   OR selling_price = (SELECT MIN(selling_price) FROM product_new);
-- B 
WITH a AS (
    SELECT product_name, selling_price,
           ROW_NUMBER() OVER (ORDER BY selling_price DESC) AS high_rn,
           ROW_NUMBER() OVER (ORDER BY selling_price ASC)  AS low_rn
    FROM product_new)
SELECT product_name, selling_price
FROM a
WHERE high_rn = 1 OR low_rn = 1;         -- Same Ans aya ga
-- ---------------------------------------------------
-- 6 Har category me kitne products hain?
select category,count(product_name) product_count
 from product_new  group by category;
-- -------------------------------------------------
-- 7 Dec 2025 ke saare orders dikhao.
SELECT * FROM order_new
WHERE order_date >= '2025-12-01' AND order_date < '2026-01-01';
-- -------------------------------------------------
-- 8 Wo orders dikhao jinme discount_amount > 0 hai.
select * from order_new 
where discount_amount > 0;

-- -------------------------------------------------
-- 9 Gender ke hisaab se customers ki ginti.
select Gender,count(*) customer_count 
	from customer_new group By gender;
-- -------------------------------------------------
-- 10 Kitne orders Delivered hain aur Cancelled kitne?
select order_status, count(order_status) count_order 
 from order_new
  where order_status in('Delivered','Cancelled')
   group by order_status;
-- -------------------------------------------------
-- ---- INTERMEDIATE Que (1 to 10)

-- 1 Har mahine ka revenue (sirf Delivered orders).
SELECT YEAR(o.order_date) AS years,
       MONTH(o.order_date) AS months,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_new AS o
JOIN order_item_new AS oi ON o.order_id = oi.order_id
WHERE o.order_status = 'Delivered'
GROUP BY YEAR(o.order_date), MONTH(o.order_date)
ORDER BY years, months;
-- -------------------------------------------------
-- 2 Har category ka revenue aur profit.
SELECT p.category,
       SUM(oi.quantity * oi.unit_price) AS revenue,
       ROUND(SUM((oi.unit_price - p.cost_price) * oi.quantity), 2) AS profit
FROM product_new AS p
JOIN order_item_new AS oi ON p.product_id = oi.product_id
GROUP BY p.category;
-- -------------------------------------------------
-- 3 Top 10 customers jinhone sabse zyada kharch kiya.
SELECT c.customer_id, c.customer_name,
       SUM(oi.quantity * oi.unit_price) AS total_spent
FROM customer_new AS c
JOIN order_new AS o ON c.customer_id = o.customer_id
JOIN order_item_new AS oi ON o.order_id = oi.order_id
GROUP BY c.customer_id, c.customer_name
ORDER BY total_spent DESC
LIMIT 10;
-- -------------------------------------------------
-- 4 Wo customers jinhone kabhi order nahi kiya.
select c.customer_name from 
customer_new as c Left join order_new as o
ON c.customer_id = o.customer_id
Where o.order_id is null;
-- -------------------------------------------------
-- 5 Wo products jo kabhi bike nahi.
select p.product_name from 
product_new as p Left join order_item_new as oi
ON p.product_id = oi.product_id
where oi.order_id is null;
-- -------------------------------------------------
-- 6 Har state ka revenue aur orders.
 SELECT c.state,
       SUM(oi.quantity * oi.unit_price) AS revenue,
       COUNT(DISTINCT o.order_id) AS total_orders
FROM customer_new AS c
JOIN order_new AS o ON c.customer_id = o.customer_id
JOIN order_item_new AS oi ON o.order_id = oi.order_id
GROUP BY c.state
ORDER BY revenue DESC;
-- -------------------------------------------------
-- 7 Average order value (AOV) payment_mode ke hisaab se.
 WITH order_totals AS (
    SELECT o.order_id, o.payment_mode,
           SUM(oi.quantity * oi.unit_price) AS order_value
    FROM order_new AS o
    JOIN order_item_new AS oi ON o.order_id = oi.order_id
    GROUP BY o.order_id, o.payment_mode
)
SELECT payment_mode, ROUND(AVG(order_value), 2) AS avg_order_value
FROM order_totals
GROUP BY payment_mode;
-- -------------------------------------------------
-- 8 Har category ka return count aur refund amount.
SELECT p.category,
       COUNT(r.return_id) AS return_count,
       SUM(r.refund_amount) AS total_refund
FROM returns_new AS r
JOIN order_item_new AS oi ON r.order_item_id = oi.order_item_id
JOIN product_new AS p ON oi.product_id = p.product_id
GROUP BY p.category
ORDER BY total_refund DESC;
-- -------------------------------------------------
-- 9 Repeat customers (2 se zyada orders) kitne hain?
WITH repeat_cust AS (
    SELECT customer_id
    FROM order_new
    GROUP BY customer_id
    HAVING COUNT(*) > 2
)
SELECT COUNT(*) AS repeat_customers
FROM repeat_cust;
-- -------------------------------------------------
-- 10 Weekday vs weekend ka revenue.
SELECT CASE WHEN DAYOFWEEK(o.order_date) IN (1, 7) THEN 'Weekend' ELSE 'Weekday' END AS day_type,
       SUM(oi.quantity * oi.unit_price) AS revenue,
       COUNT(DISTINCT o.order_id) AS total_orders
FROM order_new AS o
JOIN order_item_new AS oi ON o.order_id = oi.order_id
GROUP BY day_type;

-- -------------------------------------------------

-- =====================================================================
-- KEY FINDINGS & BUSINESS RECOMMENDATIONS
-- =====================================================================
-- 1. Revenue & Festive Trend:
--    Total revenue lagbhag Rs 25.71 lakh hai, aur sabse zyada sale Oct-Nov 2026
--    (festive season) mein aayi.
--    Recommendation: Festive peak se pehle high-demand aur high-margin products
--    ki inventory aur stock pehle se ready rakhein.
--
-- 2. Returns & Refund Impact:
--    Total refund Rs 1,41,914.60 hai. Fashion mein return count (26) aur total
--    refund (Rs 59,568) dono sabse zyada hain. Electronics mein return kam (10)
--    hain, par har return ka refund sabse bada hai (lagbhag Rs 5,269).
--    Recommendation: Fashion mein size/quality checks aur Electronics mein
--    transit/packaging safety ko aur mazboot karein.
--
-- 3. Payment Mode & Order Value:
--    UPI sabse zyada use hota hai, lekin NetBanking ka average order value
--    (AOV) sabse zyada hai.
--    Recommendation: Bade/high-value orders par NetBanking ya relevant offers
--    highlight karein aur checkout flow smooth rakhein.
--
-- 4. Customer Retention & Top States:
--    Maharashtra aur Delhi top revenue/order states hain, kaafi repeat
--    customers hain, aur kuch customers ne abhi tak order nahi kiya.
--    Recommendation: Repeat buyers ke liye loyalty offers aur non-ordering
--    customers ke liye first-order discount campaigns chalayein.
