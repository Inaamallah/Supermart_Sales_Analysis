create database retail_transaction_analysis 

use retail_transaction_analysis 

-- CREATING TABLES 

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

