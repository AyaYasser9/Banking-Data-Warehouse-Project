USE Bank_DW;
GO
--Create Bronze tables and load data from SQL Source:
-- Create Customers Raw table
CREATE TABLE Bronze.Customers_Raw (
    customer_id VARCHAR(20),
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    email VARCHAR(100),
    city VARCHAR(50),
    credit_score INT,
    created_at DATETIME,
    SourceSystem VARCHAR(20) DEFAULT 'SQL_Source'
);

-- Create Accounts Raw table
CREATE TABLE Bronze.Accounts_Raw (
    account_id VARCHAR(20),
    customer_id VARCHAR(20),
    account_type VARCHAR(20),
    balance_usd DECIMAL(12,2),
    open_date DATE,
    SourceSystem VARCHAR(20) DEFAULT 'SQL_Source'
);

-- Create Transactions Raw table
CREATE TABLE Bronze.Transactions_Raw (
    transaction_id VARCHAR(30),
    account_id VARCHAR(20),
    merchant_id VARCHAR(20),
    amount_usd DECIMAL(12,2),
    transaction_date DATETIME,
    SourceSystem VARCHAR(20) DEFAULT 'SQL_Source'
);


USE Bank_DW;
GO

DROP TABLE IF EXISTS Bronze.Branches_Raw;
GO

CREATE TABLE Bronze.Branches_Raw (
    branch_id NVARCHAR(50),
    branch_name NVARCHAR(100),
    city NVARCHAR(50),
    country NVARCHAR(50),
    manager_name NVARCHAR(100),
    SourceSystem NVARCHAR(50) DEFAULT 'CSV_Source',
    LastUpdated DATETIME DEFAULT GETDATE()
);
GO



-- Add LastUpdated column to Bronze tables if not exists
IF COL_LENGTH('Bronze.Customers_Raw', 'LastUpdated') IS NULL
    ALTER TABLE Bronze.Customers_Raw ADD LastUpdated DATETIME DEFAULT GETDATE();

IF COL_LENGTH('Bronze.Accounts_Raw', 'LastUpdated') IS NULL
    ALTER TABLE Bronze.Accounts_Raw ADD LastUpdated DATETIME DEFAULT GETDATE();

IF COL_LENGTH('Bronze.Branches_Raw', 'LastUpdated') IS NULL
    ALTER TABLE Bronze.Branches_Raw ADD LastUpdated DATETIME DEFAULT GETDATE();

IF COL_LENGTH('Bronze.Transactions_Raw', 'LastUpdated') IS NULL
    ALTER TABLE Bronze.Transactions_Raw ADD LastUpdated DATETIME DEFAULT GETDATE();
GO
