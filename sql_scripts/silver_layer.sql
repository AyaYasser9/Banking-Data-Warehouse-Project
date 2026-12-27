USE Bank_DW;
GO

-- ============================================
-- Create Watermark Table in Silver
-- Purpose: Track last load date for incremental loads
-- ============================================
IF OBJECT_ID('Silver.Watermark', 'U') IS NOT NULL
    DROP TABLE Silver.Watermark;
GO

CREATE TABLE Silver.Watermark (
    TableName VARCHAR(100) PRIMARY KEY,
    LastLoadDate DATETIME NOT NULL
);
GO

-- Insert initial watermark values (old date to start with full load)
INSERT INTO Silver.Watermark (TableName, LastLoadDate)
VALUES 
    ('Customers', '1900-01-01'),
    ('Accounts', '1900-01-01'),
    ('Branches', '1900-01-01'),
    ('Transactions', '1900-01-01');
GO

-- Verify
SELECT * FROM Silver.Watermark;
GO
USE Bank_DW;
GO

USE Bank_DW;
GO

-- ============================================
-- Create Silver Dimensions Tables
-- ============================================

-- DimAccountType
IF OBJECT_ID('Silver.DimAccountType', 'U') IS NULL
CREATE TABLE Silver.DimAccountType (
    AccountTypeKey INT IDENTITY(1,1) PRIMARY KEY,
    AccountTypeName VARCHAR(20) NOT NULL
);
GO

-- DimBranch
IF OBJECT_ID('Silver.DimBranch', 'U') IS NULL
CREATE TABLE Silver.DimBranch (
    BranchKey INT IDENTITY(1,1) PRIMARY KEY,
    BranchID VARCHAR(20) NOT NULL,
    BranchName VARCHAR(100),
    ManagerName VARCHAR(100)
);
GO
USE Bank_DW;
GO

-- Add city and country to Silver.DimBranch
IF COL_LENGTH('Silver.DimBranch', 'City') IS NULL
    ALTER TABLE Silver.DimBranch ADD City NVARCHAR(50);

IF COL_LENGTH('Silver.DimBranch', 'Country') IS NULL
    ALTER TABLE Silver.DimBranch ADD Country NVARCHAR(50);
GO

-- DimAccount
IF OBJECT_ID('Silver.DimAccount', 'U') IS NULL
CREATE TABLE Silver.DimAccount (
    AccountKey INT IDENTITY(1,1) PRIMARY KEY,
    AccountID VARCHAR(20) NOT NULL,
    CustomerID VARCHAR(20) NOT NULL,
    AccountTypeKey INT NOT NULL,
    BalanceUSD DECIMAL(12,2),
    OpenDate DATE
);
GO

-- DimCustomer (with SCD2 columns)
IF OBJECT_ID('Silver.DimCustomer', 'U') IS NULL
CREATE TABLE Silver.DimCustomer (
    CustomerKey INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID VARCHAR(20) NOT NULL,
    FirstName VARCHAR(50),
    LastName VARCHAR(50),
    FullName AS (CONCAT(FirstName, ' ', LastName)),
    Email VARCHAR(100),
    City VARCHAR(50),
    CreditScore INT,
    CreatedAt DATETIME,
    StartDate DATETIME NOT NULL DEFAULT GETDATE(),
    EndDate DATETIME NULL,
    IsCurrent BIT NOT NULL DEFAULT 1
);
GO

-- DimDate
IF OBJECT_ID('Silver.DimDate', 'U') IS NULL
CREATE TABLE Silver.DimDate (
    DateKey INT PRIMARY KEY,
    FullDate DATE NOT NULL,
    Year INT NOT NULL,
    Quarter INT NOT NULL,
    Month INT NOT NULL,
    MonthName VARCHAR(20) NOT NULL,
    Day INT NOT NULL,
    DayOfWeek INT NOT NULL,
    DayName VARCHAR(20) NOT NULL
);
GO

-- FactTransactions
IF OBJECT_ID('Gold.FactTransactions', 'U') IS NULL
CREATE TABLE Gold.FactTransactions (
    TransactionID VARCHAR(30) NOT NULL PRIMARY KEY,
    AccountKey INT NOT NULL,
    DateKey INT NOT NULL,
    MerchantID VARCHAR(20),
    AmountUSD DECIMAL(12,2),
    TransactionDate DATETIME
);
GO

--=====================================
USE Bank_DW;
GO

-- Add BranchKey column to DimAccount
IF COL_LENGTH('Silver.DimAccount', 'BranchKey') IS NULL
    ALTER TABLE Silver.DimAccount ADD BranchKey INT NULL;
GO

USE Bank_DW;
GO

-- Update BranchKey based on Customer City
UPDATE a
SET a.BranchKey = (
    SELECT TOP 1 b.BranchKey
    FROM Silver.DimBranch b
    INNER JOIN Silver.DimCustomer c 
        ON b.City = c.City
    WHERE c.CustomerID = a.CustomerID
      AND c.IsCurrent = 1
    ORDER BY b.BranchKey
)
FROM Silver.DimAccount a
WHERE a.BranchKey IS NULL;
GO
--=====
USE Bank_DW;
GO

UPDATE Silver.DimAccount
SET BranchKey = (
    SELECT TOP 1 BranchKey FROM Silver.DimBranch ORDER BY NEWID()
)
WHERE BranchKey IS NULL;
GO

--===================================
USE Bank_DW;
GO

IF COL_LENGTH('Silver.DimAccount', 'CustomerKey') IS NULL
    ALTER TABLE Silver.DimAccount ADD CustomerKey INT NULL;
GO
--===============================
USE Bank_DW;
GO

UPDATE a
SET a.CustomerKey = c.CustomerKey
FROM Silver.DimAccount a
INNER JOIN Silver.DimCustomer c
    ON a.CustomerID = c.CustomerID
WHERE c.IsCurrent = 1
  AND a.CustomerKey IS NULL;
GO

