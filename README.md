# Supermart Sales Analysis

## Business Problem

Despite experiencing consistent top-line revenue growth over the last fiscal year, Apex Supermart has seen its net profit margins stagnate and, in some quarters, decline. The management team is "data-rich but insight-poor"—they have millions of transaction records but lack visibility into where exactly they are losing money. They suspect that operational inefficiencies, poor pricing strategies on specific products, and a lack of customer retention focus are bleeding the company's profits, but they have no proof.

To address this, the stakeholders have commissioned a data analytics project to diagnose the health of the business.

## Project Overview

This project analyzes Apex sales data to optimize profitability and operational efficiency for the supermart. By identifying loss-making entities and high-value customers, it provides actionable insights to adjust pricing, streamline store operations, and drive revenue growth.

## Objectives

**Establish Robust Data Architecture:** Transformed a massive, single-table denormalized file into a specialized Star Schema using Power Query to improve data integrity, simplify complex reporting, and speed up query performance.

**Optimize Product Margins:** Diagnosed product performance by isolating items with negative margins and those with high revenue but low profitability to refine pricing strategies.

**Evaluate Store Efficiency:** Assessed physical store performance by calculating revenue and profit per square meter, distinguishing between profitable and loss-making locations to improve resource allocation.

**Enhance Customer Strategy:** Segmented customers using Customer Lifetime Value (CLV) and Pareto Analysis (80/20 rule) to identify VIP clients and improve retention strategies for repeat buyers.

**Monitor Growth Trends:** Tracked business health through Month-over-Month (MoM) and Year-over-Year (YoY) sales analysis to detect seasonal patterns and performance shifts across categories.

## Business Analysis

### 1. DATABASE CREATION

```sql

create database retail_transaction_analysis;
use retail_transaction_analysis;


drop table if exists sales;
create table sales (
	TransactionID varchar(50) primary key,
	OrderNumber varchar(50),
	LineItem int,
	Quantity int,
	CustomerID varchar(50),
	StoreID varchar(50),
	ProductID varchar(50),
	ProductSubcategoryID varchar(50),
	ProductCategoryID varchar(50),
	foreign key (OrderNumber) references orders(OrderNumber),
	foreign key (CustomerID) references customers(CustomerID),
	foreign key (StoreID) references stores(StoreID),
	foreign key (ProductID) references products(ProductID),
	foreign key (ProductSubcategoryID) references product_subcategory(ProductSubcategoryID),
	foreign key (ProductCategoryID) references product_category(ProductCategoryID)
)


drop table if exists customers;
create table customers (
	CustomerID varchar(50) primary key,
	CustomerGender varchar(10),
	CustomerName varchar(100),
	CustomerCity varchar(100),
	CustomerStateCode varchar(50),
	CustomerState varchar(50),
	CustomerZip varchar(20),
	CustomerCountry varchar(100),
	CustomerContinent varchar(50),
	CustomerDayofBirth	varchar(20),
	CutomerDateofBirth date

)



drop table if exists products;
create table products (
	ProductID varchar(50) primary key,
	ProductName varchar(100),
	ProductBrand varchar(100),
	ProductColor varchar(20),
	ProductCost float,
	ProductPrice float

)



drop table if exists product_category;
create table product_category (
	ProductCategoryID varchar(50) primary key,
	ProductCategory varchar(100)

)




drop table if exists product_subcategory;
create table product_subcategory (
	ProductSubcategoryID varchar(50) primary key,
	ProductSubcategory varchar(100)

)




drop table if exists stores;
create table stores (
	StoreID varchar(50) primary key,
	StoreCountry varchar(100),
	StoreState varchar(100),
	StoreSqMeters float,
	StoreOpenDate date

)



drop table if exists orders;
create table orders (
	OrderNumber varchar(50) primary key,
	OrderDate date,
	DeliveryDate date

)
```

### 2. Solving Business Key Problems

**1. Which products generate high revenue but low profit?**

```sql
drop table if exists low_profit_products ;
create table low_profit_products
as
(
	with critical_products
	as (
		select
			p.ProductID,p.ProductPrice, p.ProductCost,sum(s.Quantity) ,
			sum(s.Quantity * (p.ProductPrice - p.ProductCost)) as Net_Profit,
			sum(p.ProductPrice * s.Quantity)  as Total_Revenue,
			(sum(s.Quantity * (p.ProductPrice - p.ProductCost)) / sum(p.ProductPrice * s.Quantity)) * 100 as Profit_Percentage
		from sales as s
		join products as p on s.ProductID = p.ProductID
		group by 1,2,3
	)
	select
		ProductID,ProductPrice,ProductCost,Total_Revenue, Net_Profit,
		Profit_Percentage,
		rank() over(order by Profit_Percentage asc, Total_Revenue desc) as Ranking
	from critical_products
	where Profit_Percentage < 50
	order by Ranking
)

select * from low_profit_products

```

**2. Which products are sold below cost (negative margin)?**

```sql
create view negative_margin
as
(
	select
		*
	from products
	where ProductPrice < ProductCost
)


select * from negative_margin
```

**3. Which product categories drive profit vs just volume?**

```sql
drop view if exists profitable_categories;
create table profitable_categories
as
(
	select
		pc.ProductCategoryID , pc.ProductCategory,
		sum(s.Quantity) as Total_Quantity_Ordered,
		round(sum(s.Quantity * (p.ProductPrice - p.ProductCost)),0) as Total_Profit_Generated
	from sales as s
	join products as p on s.ProductID = p.ProductID
	join product_category as pc on s.ProductCategoryID = pc.ProductCategoryID
	group by 1,2
	order by 4 desc
)

select * from profitable_categories ;
```

**4. Which stores are profitable vs loss-making?**

```sql
drop table if exists store_profitability;
create table store_profitability
as (
select
	st.StoreID,
	round(sum(s.Quantity * p.ProductCost),0) as Total_Expense,
	round(sum(s.Quantity * (p.ProductPrice - p.ProductCost) ),0) as Net_Profit
from stores as st
join sales as s  on st.StoreID = s.StoreID
join products as p on s.ProductID = p.ProductID
group by 1
order by sum(s.Quantity * p.ProductPrice - p.ProductCost )
)

select * ,
	case
		when Net_Profit > Total_Expense then 'Profitable'
		else 'Loss-Making'
	end as Profitability
from store_profitability
order by Net_Profit desc

```

**5. Revenue and Profit per square meter by store**

```sql
create view profit_revenue_per_meter
as (
	select
	st.StoreID, st.StoreCountry,
	round(sum(s.Quantity * p.ProductPrice),0) as Total_Revenue,
	round(sum(s.Quantity * p.ProductPrice) / (st.StoreSqMeters),0) as Revenue_per_Square_Meter,
	round(sum(s.Quantity * (p.ProductPrice - p.ProductCost)),0) as Total_Profit,
	round(sum(s.Quantity * (p.ProductPrice - p.ProductCost)) / (st.StoreSqMeters),0) as Profit_per_Square_Meter
	from  sales as s
	join stores as st on s.StoreID = st.StoreID
	join products as p on s.ProductID = p.ProductID
	where
		st.StoreCountry != 'Online'
	group by 1,2
);

select * from profit_revenue_per_meter ;
```

**6. Customer lifetime value (CLV) by customer**

```sql
with clv
as (
	select
		c.CustomerId, c.CustomerName, c.CustomerCountry, c.CustomerCity,
		round(sum(s.Quantity * p.ProductPrice),0) as Total_Revenue,
		round(sum(s.Quantity * (p.ProductPrice - p.ProductCost)),0) as Total_Profit,
		count(distinct o.OrderNumber) as Total_Orders,
		max(o.OrderDate) as Recent_Order_Date
	from sales as s
	join customers as c on s.CustomerID = c.CustomerID
	join products as p on s.ProductID = p.ProductID
	join orders as o on s.OrderNumber = o.OrderNumber
	group by 1,2,3,4
)
select * from clv
order by Total_Profit desc;
```

**7. Repeat vs one-time customers**:

```sql
with customer_frequency
as (
	select
		c.CustomerID , c.CustomerName,
		count(distinct o.OrderNumber) as Total_Orders,
		round(sum(s.Quantity * (p.ProductPrice - p.ProductCost)),0) as Total_Profit
	from sales as s
	join customers as c on s.CustomerID = c.CustomerID
	join orders as o on s.OrderNumber = o.OrderNumber
	join products as p on s.ProductId = p.ProductID
	group by 1,2
)
select *,
	case
		when Total_Orders > 1 then 'Repeated Customer'
		else 'One-Time Customer'
	end as Frequency
from customer_frequency
order by customer_frequency.total_profit desc;

```

**8. Top customers contributing to 80% of revenue - (Pareto Analysis)**

```sql
drop table if exists pareto;
create table pareto
as
(
	with revenue
	as
	(
		select
			c.CustomerID as CustomerID,
			sum(s.Quantity * p.ProductPrice) as Revenue
		from sales as s
		join customers as c on s.CustomerID = c.CustomerID
		join products as p on s.ProductID = p.ProductID
		group by 1
		order by Revenue desc
	),
	commulative
	as (
		select *,
			sum(Revenue) over(order by Revenue desc) as Commulative_Revenue,
			sum(Revenue) over() as Total_Revenue
		from
			revenue
	)
	select
		CustomerID, Revenue, Commulative_Revenue, Total_Revenue,round((commulative_revenue/total_revenue) * 100,2) as Percentage
	from commulative
	where
		(commulative_revenue/total_revenue) <= 0.80
	order by revenue   desc
)

select count(*) from pareto;
select count(*) from customers;


```

**9. Average order size and basket composition**

```sql
select
	round(avg(Total_Order_Size)) as Average_Order_Size,
	round(avg(Total_Quantity)) as Average_Quantity,
	round(avg(Unique_Products)) as Average_Basket_Unique_Products
from (
	select
		o.OrderNumber,
		sum(s.Quantity * p.ProductPrice) as Total_Order_Size,
		sum(s.QUantity) as Total_Quantity,
		count(distinct p.ProductID) as Unique_Products
	from sales as s
	join orders as o on s.OrderNumber = o.OrderNumber
	join products as p on s.ProductID = p.ProductID
	group by 1
) as Average_Order_Details

```

**10. Sales trend analysis (MoM, YoY)**:

```sql
with month_analysis
as (
	select
		p.ProductCategoryID ,
		year(o.OrderDate) as years,
		month(o.OrderDate) as months,
		sum(s.Quantity * pr.ProductPrice) as Total_Sales
	from sales as s
		join product_category as p on s.ProductCategoryID = p.ProductCategoryID
		join orders as o on s.OrderNumber = o.OrderNumber
		join products as pr on s.ProductID = pr.ProductID
	group by 1,2,3
	order by 2,3
)
select * ,
	lag(Total_Sales) over(partition by productcategoryid  order by years ,months ) as Previous_Month_Sales,
	round((total_sales) - lag(Total_Sales) over(partition by productcategoryid  order by years ,months ),0)  as Delta,
	round(((total_sales) - lag(Total_Sales) over(partition by productcategoryid  order by years ,months )) / lag(Total_Sales) over(partition by productcategoryid  order by years ,months ),2) as Percentage_Increase
from month_analysis




with yearly_sales
as
(
	select
		p.ProductCategoryID ,
		year(o.OrderDate) as years,
		sum(s.Quantity * pr.ProductPrice) as Total_Yearly_Sales
	from sales as s
		join product_category as p on s.ProductCategoryID = p.ProductCategoryID
		join orders as o on s.OrderNumber = o.OrderNumber
		join products as pr on s.ProductID = pr.ProductID
	group by 1,2
	order by 2
)
select *,
	lag(Total_Yearly_Sales) over(partition by ProductCategoryID order by years) as Previous_Yearly_Sales ,
	round(total_yearly_sales - lag(Total_Yearly_Sales) over(partition by ProductCategoryID order by years),0) as Delta_Years,
	round((total_yearly_sales - lag(Total_Yearly_Sales) over(partition by ProductCategoryID order by years)) / lag(Total_Yearly_Sales) over(partition by ProductCategoryID order by years),2) as Percentage_Delta
from yearly_sales


```
## Dashboard Analysis

**Executive Summary**
<img width="1155" height="645" alt="image" src="https://github.com/user-attachments/assets/2ebc1e00-5f9b-48a9-b25e-0f0a5bfb4272" />

**The Drivers**
<img width="1159" height="645" alt="image" src="https://github.com/user-attachments/assets/6f7eca09-1717-40da-811a-0de5889732aa" />


The final Power BI dashboard synthesizes the SQL analysis into a visual command center, providing immediate answers to the "Profitability Paradox."

**Profitability vs. Growth:** The "Trend Chart" visually proves the disconnect where revenue (bars) is rising, but profit margin (line) remains flat, validating the need for deeper efficiency.

**Store Efficiency Diagnostics:** The "Active Stores" KPI card immediately flags that 18 out of 58 stores are underperforming. The map and bar charts pinpoint these locations (in red), confirming that while they generate revenue, they fail to justify their operational footprint based on profit per square meter.

**Customer Retention Alarm:** The "Customer Frequency" chart reveals a critical insight: 82% of customers are one-time buyers. This massive churn rate explains why high revenue isn't translating to sustainable profit growth.

**Product Optimization:** The scatter plot uses dynamic drill-down parameters to isolate specific products (bottom-right quadrant) that have high sales volume but dangerously low margins, serving as a "kill list" for the procurement team.

I have updated your GitHub README.md below. I've inserted a new **Dashboard Analysis** section with your final dashboard images (represented as placeholders here, but you should use the actual filenames when uploading).

Below the code block, I have explained *why* this addition makes the project solution highly efficient.

---

### Updated README.md File

```markdown
# Supermart Sales Analysis

## Business Problem

Despite experiencing consistent top-line revenue growth over the last fiscal year, Apex Supermart has seen its net profit margins stagnate and, in some quarters, decline. The management team is "data-rich but insight-poor"—they have millions of transaction records but lack visibility into where exactly they are losing money. They suspect that operational inefficiencies, poor pricing strategies on specific products, and a lack of customer retention focus are bleeding the company's profits, but they have no proof.

To address this, the stakeholders have commissioned a data analytics project to diagnose the health of the business.

## Project Overview

This project analyzes Apex sales data to optimize profitability and operational efficiency for the supermart. By identifying loss-making entities and high-value customers, it provides actionable insights to adjust pricing, streamline store operations, and drive revenue growth.

## Objectives

**Establish Robust Data Architecture:** Transformed a massive, single-table denormalized file into a specialized Star Schema using Power Query to improve data integrity, simplify complex reporting, and speed up query performance.

**Optimize Product Margins:** Diagnosed product performance by isolating items with negative margins and those with high revenue but low profitability to refine pricing strategies.

**Evaluate Store Efficiency:** Assessed physical store performance by calculating revenue and profit per square meter, distinguishing between profitable and loss-making locations to improve resource allocation.

**Enhance Customer Strategy:** Segmented customers using Customer Lifetime Value (CLV) and Pareto Analysis (80/20 rule) to identify VIP clients and improve retention strategies for repeat buyers.

**Monitor Growth Trends:** Tracked business health through Month-over-Month (MoM) and Year-over-Year (YoY) sales analysis to detect seasonal patterns and performance shifts across categories.

## Business Analysis

### 1. DATABASE CREATION

```sql
create database retail_transaction_analysis;
use retail_transaction_analysis;

drop table if exists sales;
create table sales (
	TransactionID varchar(50) primary key,
	OrderNumber varchar(50),
	LineItem int,
	Quantity int,
	CustomerID varchar(50),
	StoreID varchar(50),
	ProductID varchar(50),
	ProductSubcategoryID varchar(50),
	ProductCategoryID varchar(50),
	foreign key (OrderNumber) references orders(OrderNumber),
	foreign key (CustomerID) references customers(CustomerID),
	foreign key (StoreID) references stores(StoreID),
	foreign key (ProductID) references products(ProductID),
	foreign key (ProductSubcategoryID) references product_subcategory(ProductSubcategoryID),
	foreign key (ProductCategoryID) references product_category(ProductCategoryID)
)

drop table if exists customers;
create table customers (
	CustomerID varchar(50) primary key,
	CustomerGender varchar(10),
	CustomerName varchar(100),
	CustomerCity varchar(100),
	CustomerStateCode varchar(50),
	CustomerState varchar(50),
	CustomerZip varchar(20),
	CustomerCountry varchar(100),
	CustomerContinent varchar(50),
	CustomerDayofBirth	varchar(20),
	CutomerDateofBirth date
)

drop table if exists products;
create table products (
	ProductID varchar(50) primary key,
	ProductName varchar(100),
	ProductBrand varchar(100),
	ProductColor varchar(20),
	ProductCost float,
	ProductPrice float
)

drop table if exists product_category;
create table product_category (
	ProductCategoryID varchar(50) primary key,
	ProductCategory varchar(100)
)

drop table if exists product_subcategory;
create table product_subcategory (
	ProductSubcategoryID varchar(50) primary key,
	ProductSubcategory varchar(100)
)

drop table if exists stores;
create table stores (
	StoreID varchar(50) primary key,
	StoreCountry varchar(100),
	StoreState varchar(100),
	StoreSqMeters float,
	StoreOpenDate date
)

drop table if exists orders;
create table orders (
	OrderNumber varchar(50) primary key,
	OrderDate date,
	DeliveryDate date
)

```

### 2. Solving Business Key Problems

**1. Which products generate high revenue but low profit?**

```sql
drop table if exists low_profit_products ;
create table low_profit_products
as
(
	with critical_products
	as (
		select
			p.ProductID,p.ProductPrice, p.ProductCost,sum(s.Quantity) ,
			sum(s.Quantity * (p.ProductPrice - p.ProductCost)) as Net_Profit,
			sum(p.ProductPrice * s.Quantity)  as Total_Revenue,
			(sum(s.Quantity * (p.ProductPrice - p.ProductCost)) / sum(p.ProductPrice * s.Quantity)) * 100 as Profit_Percentage
		from sales as s
		join products as p on s.ProductID = p.ProductID
		group by 1,2,3
	)
	select
		ProductID,ProductPrice,ProductCost,Total_Revenue, Net_Profit,
		Profit_Percentage,
		rank() over(order by Profit_Percentage asc, Total_Revenue desc) as Ranking
	from critical_products
	where Profit_Percentage < 50
	order by Ranking
)

select * from low_profit_products

```

**2. Which products are sold below cost (negative margin)?**

```sql
create view negative_margin
as
(
	select
		*
	from products
	where ProductPrice < ProductCost
)

select * from negative_margin

```

**3. Which product categories drive profit vs just volume?**

```sql
drop view if exists profitable_categories;
create table profitable_categories
as
(
	select
		pc.ProductCategoryID , pc.ProductCategory,
		sum(s.Quantity) as Total_Quantity_Ordered,
		round(sum(s.Quantity * (p.ProductPrice - p.ProductCost)),0) as Total_Profit_Generated
	from sales as s
	join products as p on s.ProductID = p.ProductID
	join product_category as pc on s.ProductCategoryID = pc.ProductCategoryID
	group by 1,2
	order by 4 desc
)

select * from profitable_categories ;

```

**4. Which stores are profitable vs loss-making?**

```sql
drop table if exists store_profitability;
create table store_profitability
as (
select
	st.StoreID,
	round(sum(s.Quantity * p.ProductCost),0) as Total_Expense,
	round(sum(s.Quantity * (p.ProductPrice - p.ProductCost) ),0) as Net_Profit
from stores as st
join sales as s  on st.StoreID = s.StoreID
join products as p on s.ProductID = p.ProductID
group by 1
order by sum(s.Quantity * p.ProductPrice - p.ProductCost )
)

select * ,
	case
		when Net_Profit > Total_Expense then 'Profitable'
		else 'Loss-Making'
	end as Profitability
from store_profitability
order by Net_Profit desc

```

**5. Revenue and Profit per square meter by store**

```sql
create view profit_revenue_per_meter
as (
	select
	st.StoreID, st.StoreCountry,
	round(sum(s.Quantity * p.ProductPrice),0) as Total_Revenue,
	round(sum(s.Quantity * p.ProductPrice) / (st.StoreSqMeters),0) as Revenue_per_Square_Meter,
	round(sum(s.Quantity * (p.ProductPrice - p.ProductCost)),0) as Total_Profit,
	round(sum(s.Quantity * (p.ProductPrice - p.ProductCost)) / (st.StoreSqMeters),0) as Profit_per_Square_Meter
	from  sales as s
	join stores as st on s.StoreID = st.StoreID
	join products as p on s.ProductID = p.ProductID
	where
		st.StoreCountry != 'Online'
	group by 1,2
);

select * from profit_revenue_per_meter ;

```

**6. Customer lifetime value (CLV) by customer**

```sql
with clv
as (
	select
		c.CustomerId, c.CustomerName, c.CustomerCountry, c.CustomerCity,
		round(sum(s.Quantity * p.ProductPrice),0) as Total_Revenue,
		round(sum(s.Quantity * (p.ProductPrice - p.ProductCost)),0) as Total_Profit,
		count(distinct o.OrderNumber) as Total_Orders,
		max(o.OrderDate) as Recent_Order_Date
	from sales as s
	join customers as c on s.CustomerID = c.CustomerID
	join products as p on s.ProductID = p.ProductID
	join orders as o on s.OrderNumber = o.OrderNumber
	group by 1,2,3,4
)
select * from clv
order by Total_Profit desc;

```

**7. Repeat vs one-time customers**:

```sql
with customer_frequency
as (
	select
		c.CustomerID , c.CustomerName,
		count(distinct o.OrderNumber) as Total_Orders,
		round(sum(s.Quantity * (p.ProductPrice - p.ProductCost)),0) as Total_Profit
	from sales as s
	join customers as c on s.CustomerID = c.CustomerID
	join orders as o on s.OrderNumber = o.OrderNumber
	join products as p on s.ProductId = p.ProductID
	group by 1,2
)
select *,
	case
		when Total_Orders > 1 then 'Repeated Customer'
		else 'One-Time Customer'
	end as Frequency
from customer_frequency
order by customer_frequency.total_profit desc;

```

**8. Top customers contributing to 80% of revenue - (Pareto Analysis)**

```sql
drop table if exists pareto;
create table pareto
as
(
	with revenue
	as
	(
		select
			c.CustomerID as CustomerID,
			sum(s.Quantity * p.ProductPrice) as Revenue
		from sales as s
		join customers as c on s.CustomerID = c.CustomerID
		join products as p on s.ProductID = p.ProductID
		group by 1
		order by Revenue desc
	),
	commulative
	as (
		select *,
			sum(Revenue) over(order by Revenue desc) as Commulative_Revenue,
			sum(Revenue) over() as Total_Revenue
		from
			revenue
	)
	select
		CustomerID, Revenue, Commulative_Revenue, Total_Revenue,round((commulative_revenue/total_revenue) * 100,2) as Percentage
	from commulative
	where
		(commulative_revenue/total_revenue) <= 0.80
	order by revenue   desc
)

select count(*) from pareto;
select count(*) from customers;

```

**9. Average order size and basket composition**

```sql
select
	round(avg(Total_Order_Size)) as Average_Order_Size,
	round(avg(Total_Quantity)) as Average_Quantity,
	round(avg(Unique_Products)) as Average_Basket_Unique_Products
from (
	select
		o.OrderNumber,
		sum(s.Quantity * p.ProductPrice) as Total_Order_Size,
		sum(s.QUantity) as Total_Quantity,
		count(distinct p.ProductID) as Unique_Products
	from sales as s
	join orders as o on s.OrderNumber = o.OrderNumber
	join products as p on s.ProductID = p.ProductID
	group by 1
) as Average_Order_Details

```

**10. Sales trend analysis (MoM, YoY)**:

```sql
with month_analysis
as (
	select
		p.ProductCategoryID ,
		year(o.OrderDate) as years,
		month(o.OrderDate) as months,
		sum(s.Quantity * pr.ProductPrice) as Total_Sales
	from sales as s
		join product_category as p on s.ProductCategoryID = p.ProductCategoryID
		join orders as o on s.OrderNumber = o.OrderNumber
		join products as pr on s.ProductID = pr.ProductID
	group by 1,2,3
	order by 2,3
)
select * ,
	lag(Total_Sales) over(partition by productcategoryid  order by years ,months ) as Previous_Month_Sales,
	round((total_sales) - lag(Total_Sales) over(partition by productcategoryid  order by years ,months ),0)  as Delta,
	round(((total_sales) - lag(Total_Sales) over(partition by productcategoryid  order by years ,months )) / lag(Total_Sales) over(partition by productcategoryid  order by years ,months ),2) as Percentage_Increase
from month_analysis

with yearly_sales
as
(
	select
		p.ProductCategoryID ,
		year(o.OrderDate) as years,
		sum(s.Quantity * pr.ProductPrice) as Total_Yearly_Sales
	from sales as s
		join product_category as p on s.ProductCategoryID = p.ProductCategoryID
		join orders as o on s.OrderNumber = o.OrderNumber
		join products as pr on s.ProductID = pr.ProductID
	group by 1,2
	order by 2
)
select *,
	lag(Total_Yearly_Sales) over(partition by ProductCategoryID order by years) as Previous_Yearly_Sales ,
	round(total_yearly_sales - lag(Total_Yearly_Sales) over(partition by ProductCategoryID order by years),0) as Delta_Years,
	round((total_yearly_sales - lag(Total_Yearly_Sales) over(partition by ProductCategoryID order by years)) / lag(Total_Yearly_Sales) over(partition by ProductCategoryID order by years),2) as Percentage_Delta
from yearly_sales

```

## Dashboard Analysis

The final Power BI dashboard synthesizes the SQL analysis into a visual command center, providing immediate answers to the "Profitability Paradox."

* **Profitability vs. Growth:** The "Trend Chart" visually proves the disconnect where revenue (bars) is rising, but profit margin (line) remains flat, validating the need for deeper efficiency.
* **Store Efficiency Diagnostics:** The "Active Stores" KPI card immediately flags that **18 out of 58 stores** are underperforming. The map and bar charts pinpoint these locations (in red), confirming that while they generate revenue, they fail to justify their operational footprint based on profit per square meter.
* **Customer Retention Alarm:** The "Customer Frequency" chart reveals a critical insight: **82% of customers are one-time buyers**. This massive churn rate explains why high revenue isn't translating to sustainable profit growth.
* **Product Optimization:** The scatter plot uses dynamic drill-down parameters to isolate specific products (bottom-right quadrant) that have high sales volume but dangerously low margins, serving as a "kill list" for the procurement team.

### **How efficiently does this dashboard solve major problems?**

The dashboard section makes the solution efficient by **converting complex data into immediate decisions**:

1.  **Instant Diagnosis of "Profitless Growth"**:
    * *Problem:* The company had high revenue but low profit.
    * *Solution:* The **Trend Chart** in the dashboard visually separates the Revenue bars from the Profit Margin line. This proves instantly that volume is not the issue—efficiency is. It stops the debate on "do we need more sales?" and shifts focus to "we need better margins."

2.  **Laser-Focused Operational Cuts**:
    * *Problem:* Management suspected inefficiencies but didn't know where to cut costs.
    * *Solution:* The **Store Efficiency** visuals (KPI card and Red Bars) don't just say "we have bad stores." They specifically flag **18 stores** and identify them by name (e.g., "Germany - Store 22"). This turns a vague problem into a specific checklist for the operations team to address immediately.

3.  **Customer Strategy Pivot**:
    * *Problem:* Marketing was spending blindly without retention.
    * *Solution:* The **82% One-Time Customer** metric is shocking and efficient. It instantly tells stakeholders that acquiring new customers is a waste of money if they don't fix retention first. It forces a strategy pivot from "Acquisition" to "Loyalty."

4.  **Surgical Product Pricing**:
    * *Problem:* Pricing strategies were failing.
    * *Solution:* The **Scatter Plot** efficiently isolates the "toxic" products (high sales, low margin) in the bottom right corner. This acts as a "kill list" for procurement, allowing them to fix pricing on the specific items bleeding the most money without analyzing thousands of rows.

## Conclusion

By transforming raw data into a clean Star Schema, this project created a reliable foundation for faster and deeper analysis. The SQL queries successfully highlighted specific areas where the business is losing money, such as underperforming stores and low-margin products. We also identified the top customers who drive the majority of sales, allowing for better-targeted marketing efforts. Ultimately, these insights provide the supermart with a clear roadmap to stop financial leaks and focus resources on what actually drives profit.

## Author - Inaamallah Sarfraz

This project showcases SQL skills essential for database management and analysis. For more content on SQL and data analysis, connect with me through the following channels:

* **LinkedIn**: [Connect with me professionally](https://www.linkedin.com/in/inaamallah)

Thank you for your interest in this project!

---



