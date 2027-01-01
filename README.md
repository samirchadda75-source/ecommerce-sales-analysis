# ecommerce-sales-analysis
End-to-end e-commerce sales analysis project featuring data cleaning, SQL querying, and Power BI dashboarding.
E-Commerce Sales Analysis (MySQL + Power BI)

An end-to-end data analytics project: messy raw data -> SQL cleaning -> SQL analysis -> Power BI dashboard -> business recommendations.

Note: The dataset is synthetic (dummy) data for an imaginary store called ShopKart India. It is not from Flipkart, Amazon or any real company.

Project at a glance
	
Period	Dec 2025 - Nov 2026 (12 months)
Tables	customers, products, orders, order_items, returns
Rows after cleaning	300 customers, 56 products, 1,000 orders, 1,644 order items, 75 returns
Tools	MySQL (Workbench), Power BI (Power Query, DAX), Excel
SQL used	JOINs, CTEs, subqueries, CASE WHEN, window functions (ROW_NUMBER, LAG, NTILE)
What I did
Imported 5 raw CSV files that were deliberately messy (about 15 types of problems).
Cleaned the data in MySQL (raw tables were never edited; every fix was done on a *_new copy) and checked row counts after each step.
Wrote 30 SQL queries (basic, intermediate, advanced) on revenue, customers, returns and profit.
Repeated the cleaning in Power Query and built a 4-page Power BI dashboard (Home, Order, Product, Return) with DAX measures.
Reconciled SQL and Power BI numbers so both tell the same story.
Wrote findings and recommendations for the business owner.
Data problems found and fixed
Table	Problem (approx. count)	Fix
customers	Duplicate rows (12)	ROW_NUMBER() and keep the first copy
customers	City in wrong case or with spaces (25)	TRIM + proper case
customers	Gender written as M / F / male / female (15)	CASE WHEN to Male / Female
customers	Blank email (18)	Set to NULL (rows kept, not deleted)
products	Blank brand (4)	Set to Unknown
products	Selling price lower than cost price (3)	Replaced with the real selling rate from order_items
products	Names in CAPITALS / extra spaces (3)	Fixed manually
orders	Duplicate rows (5)	ROW_NUMBER()
orders	Status in mixed case/spaces (20)	TRIM + CASE WHEN
orders	Payment mode written in many ways (25)	Standardised to UPI / Card / COD / NetBanking
orders	Dates in DD-MM-YYYY (10)	STR_TO_DATE, then column set to DATE
orders	Blank shipping city (15)	Filled with the customer's city (assumption)
order_items	Blank quantity (8)	Set to 1 (assumption)
order_items	Blank unit price (5)	Filled with product selling price (assumption)
returns	Blank refund amount (4)	quantity x unit_price (exact)

The MySQL import wizard silently dropped 13 order_items rows and 4 returns rows that had blank numbers. I noticed this by comparing row counts with the source files and loaded the missing rows back. Lesson: always compare row counts after an import.

Key numbers
Metric	Value
Total revenue (all orders)	Rs 25,70,823
Revenue from Delivered orders	Rs 21,28,481
Total profit	about Rs 7,22,441 (28.1% margin)
Orders / Average order value	1,000 / Rs 2,571
Total refunds	Rs 1,41,914.60
Cancel rate (orders)	13.8% (138 orders)
Return rate (items)	4.6% (75 of 1,644)

Revenue = quantity x unit price (the actual selling rate), including Cancelled and Pending orders unless stated.

Insights
Festive peak: Oct and Nov 2026 together gave about 26% of Delivered revenue (about Rs 2.8 lakh per month vs Rs 1.0-1.9 lakh in other months).
Categories: Electronics (Rs 7.8 lakh), Home & Kitchen (Rs 5.8 lakh) and Fashion (Rs 4.8 lakh) lead on revenue.
Returns: Fashion has the most returns (26 items, Rs 59,568) and the highest return rate (11.0%). Electronics has fewer returns (10) but the highest refund per return (about Rs 5,269). If refunds are treated as lost revenue, Fashion's margin falls from 29.7% to about 17%.
Cancellations: 138 orders (worth about Rs 4.3 lakh, 16.8% of order value) were cancelled, which is a bigger loss than returns.
Customers: 66 of 300 customers (22%) never ordered; 184 ordered at least twice; 82 customers (35% of buyers) bring 80% of revenue.
States: Maharashtra (Rs 5.1 lakh) and Delhi (Rs 4.0 lakh) together give about 35% of revenue.
Payments: UPI is used most (43.5% of orders). NetBanking has the highest average order value (Rs 3,516 vs Rs 2,328-2,626 for others), but from only 101 orders.
Recommendations: decisions for the business owner
Get ready for the festive season early. Build stock and delivery capacity from September, and start offers before October, because two months bring about a quarter of the sales.
Cut Fashion returns first. Add size guides and better photos, and check quality before dispatch. For Electronics, improve packaging and inspect items before shipping, since each return is costly.
Investigate cancellations. The data has no cancel reason, so start capturing one. Test order confirmation (call or WhatsApp) for high-value orders before dispatch.
Run two customer campaigns: a first-order coupon for the 22% who never bought, and a VIP / loyalty programme for the 82 customers who bring most of the revenue.
Focus marketing on strong states and test weak ones small. Keep stock and ads strong in Maharashtra and Delhi. Try small test campaigns in low-revenue states (Haryana, Kerala, Madhya Pradesh, Bihar) before spending big.
Push NetBanking / UPI offers on high-value carts. Treat this as a test, because the NetBanking sample is small.
Fix data entry at the source. About 15 kinds of data problems were found. Use drop-downs and mandatory fields (price, quantity, city) so the data arrives clean.
Dashboard (Power BI)
Home	Order
Home	Order
Product	Return
Product	Return
Repository structure
ecommerce-sales-analysis/
├── README.md
├── data/
│   ├── raw/        (5 messy CSV files)
│   └── clean/      (5 clean CSV files, used to check my results)
├── sql/
│   └── ecommerce_cleaning_and_analysis.sql
├── powerbi/
│   └── ecommerce_dashboard.pbix
└── images/         (dashboard screenshots)
How to run
Create a MySQL database and import the 5 files from data/raw/ (check row counts: 312, 56, 1005, 1644, 75).
Run sql/ecommerce_cleaning_and_analysis.sql section by section (cleaning first, then the 30 queries). Expected results are written in the comments.
Open powerbi/ecommerce_dashboard.pbix in Power BI Desktop (Windows).
Assumptions and limitations
Data is synthetic, so the business findings are illustrative, not real market facts.
Filled blanks are assumptions: 15 shipping cities (customer's city), 8 quantities (1) and 5 unit prices (list price). Their effect on total revenue is about Rs 500.
No shipping, marketing or other costs are in the data, so profit is only selling price minus product cost.
Revenue includes Cancelled and Pending orders unless a query filters on Delivered.
What I learned
Cleaning takes more time than charts, and every fix needs a before/after check.
Averages must be calculated at the right level: item-level AOV was about 40% lower than order-level AOV.
SQL and Power BI numbers must match. A mismatch usually means a filter or a measure is wrong.
Author

Samir - aspiring MIS Executive / Data Analyst, Karnal, Haryana
GitHub: samirchadda75-source
LinkedIn: [[paste your LinkedIn profile link here]](https://www.linkedin.com/in/samir-chadda-9a194a392/)
Email: samirchadda75@gmail.com
