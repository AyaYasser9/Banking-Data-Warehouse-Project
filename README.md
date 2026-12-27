\ Banking Data Warehouse \& Analytics Project



\ --> Project Overview

An end-to-end Data Warehouse solution for a banking platform, built using the Medallion Architecture (Bronze, Silver, Gold). The project ingests data from multiple sources (SQL Server + CSV), applies SCD Type 2 and Incremental Loads, and delivers interactive Power BI dashboards.



\---



\ --> Architecture (Medallion)



\- Bronze Layer: Raw data ingested from SQL Server and CSV files.

\- Silver Layer: Cleaned, transformed dimensions with SCD Type 2 and Incremental Load logic.

\- Gold Layer: Star schema Fact table joined with dimensions via surrogate keys.



\---



\ --> Tech Stack

\- SQL Server (SSMS) - Database \& Stored Procedures

\- SSIS (Visual Studio) - ETL Pipelines

\- Power BI Desktop - Dashboards \& Reports

\- T-SQL - MERGE, Stored Procedures, Watermark tables



\---



\ --> Data Sources

1\. SQL Server (bank DB):

&#x20;  - Customers (50,000)

&#x20;  - Accounts (75,000)

&#x20;  - Transactions (1,000,000)

&#x20;  - Branches (500)

2\. CSV Files:

&#x20;  - branches.csv (branch\_id, branch\_name, city, country, manager\_name)



\---



\ --> ETL Pipeline (SSIS Package)



The SSIS package (Package.dtsx) executes the following flow:



1\. Truncate\_Bronze - Clear raw tables

2\. Load\_Customers - SQL to Bronze

3\. Load\_Accounts - SQL to Bronze

4\. Load\_Transactions - SQL to Bronze

5\. Load\_Branches\_CSV - CSV to Bronze

6\. Load\_DimAccountType - Silver (Full Load)

7\. Load\_DimBranch - Silver (Incremental + MERGE)

8\. Load\_DimAccount - Silver (Incremental + MERGE + BranchKey distribution)

9\. Load\_DimDate - Silver (Full Load, dynamic end date)

10\. Load\_DimCustomer\_SCD2 - Silver (SCD Type 2)

11\. Load\_FactTransactions - Gold (Incremental + duplicate check)



<img width="1277" height="571" alt="ssis_control_flow" src="https://github.com/user-attachments/assets/dd8a1d75-b11a-4a16-a935-3e83bdb6630c" />



\---



\ --> Star Schema (Gold Layer)



Tables \& Keys:

\- Gold.FactTransactions: TransactionID, AccountKey, DateKey, MerchantID, AmountUSD, TransactionDate

\- Silver.DimCustomer: CustomerKey (PK), CustomerID, FullName, City, CreditScore, StartDate, EndDate, IsCurrent

\- Silver.DimAccount: AccountKey (PK), AccountID, CustomerID, AccountTypeKey, BranchKey, BalanceUSD, OpenDate

\- Silver.DimBranch: BranchKey (PK), BranchID, BranchName, City, Country, ManagerName

\- Silver.DimAccountType: AccountTypeKey (PK), AccountTypeName

\- Silver.DimDate: DateKey (PK), FullDate, Year, Quarter, Month, MonthName, Day, DayOfWeek, DayName



<img width="1053" height="826" alt="star_schema" src="https://github.com/user-attachments/assets/1c3dbce7-2c0c-4607-a339-64b11b94d409" />




\---



\## --> Key Features

\- Medallion Architecture (Bronze/Silver/Gold)

\- SCD Type 2 on Customer dimension

\- Incremental Load using Watermark table

\- MERGE logic for dimensions (SCD Type 1)

\- Surrogate Keys for all dimensions

\- Multi-source Integration (SQL + CSV)

\- Duplicate Check in Fact table

\- Power BI Relationships with optimized star schema

\- Interactive Dashboards with page navigation and slicers



\---



\## --> Power BI Dashboard



\### Page 1: Financial \& Operations Overview

\- KPI Cards: Total Revenue ($5.00bn), Total Transactions (1M), Avg Transaction ($5.00K), Total Customers (50K)

\- Revenue Trend by Month (Area Chart)

\- Revenue by Account Type (Donut Chart)

\- Top 10 Cities by Revenue (Bar Chart)

\- Year Slicer

\- Navigation button to Page 2

<img width="1237" height="696" alt="dashboard_summary" src="https://github.com/user-attachments/assets/799e95e1-6111-4e6e-b303-72d824da8bb0" />




\ Page 2: Customer \& Branch Analytics

\- KPI Cards: Total Branches (500), Avg Credit Score (574.49), Avg Balance ($100.18K), Total Accounts (75K)

\- Customers Balance by City (Tree Map)

\- Branch Performance by City (Table with Total Balance \& Transactions)

\- Top 10 Customers by Balance (Bar Chart)

\- Year Slicer

\- Navigation button back to Page 1



<img width="1237" height="708" alt="dashboard_customer_branch" src="https://github.com/user-attachments/assets/65d7b064-2006-4a3e-b4da-18b545670449" />




\---



\## --> How to Run

1\. Execute SQL scripts in sql\_source and sql\_scripts on SQL Server.

2\. Run SSIS package DWH\_PROJECT(ssis)\\Package.dtsx.

3\. Open Bank\_DWH\_project.pbix in Power BI Desktop and refresh data.



\---



\## --> Project Structure



