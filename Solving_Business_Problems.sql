use retail_transaction_analysis 

select * from orders;
select * from product_category;
select * from product_subcategory;
select * from products;
select * from stores;
select * from customers;
select * from sales;


-- 1. Which products generate high revenue but low profit?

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






-- 2. Which products are sold below cost (negative margin)?

create view negative_margin 
as 
(
	select 	
		* 
	from products 
	where ProductPrice < ProductCost
)


select * from negative_margin





-- 3. Which product categories drive profit vs just volume?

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





-- 4. Which stores are profitable vs loss-making?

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




-- 5. Revenue and Profit per square meter by store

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









-- 6. Customer lifetime value (CLV) by customer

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





-- 7. Repeat vs one-time customers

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






-- 8. Top customers contributing to 80% of revenue - (Pareto Analysis)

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


	
-- 9. Average order size and basket composition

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






-- 10. Sales trend analysis (MoM, YoY)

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






