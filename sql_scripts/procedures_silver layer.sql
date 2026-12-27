

USE Bank_DW;
GO

-- ============================================
-- Stored Procedure: Load DimAccountType
-- Purpose: Full Load (no watermark update)
-- ============================================
CREATE OR ALTER PROCEDURE Silver.sp_Load_DimAccountType
AS
BEGIN
    SET NOCOUNT ON;

    TRUNCATE TABLE Silver.DimAccountType;

    INSERT INTO Silver.DimAccountType (AccountTypeName)
    SELECT DISTINCT account_type
    FROM Bronze.Accounts_Raw
    WHERE account_type IS NOT NULL;
END;
GO

-- ============================================
-- Stored Procedure: Load DimBranch
-- Purpose: Incremental load based on Watermark
-- ============================================
USE Bank_DW;
GO

CREATE OR ALTER PROCEDURE Silver.sp_Load_DimBranch
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @LastLoadDate DATETIME;

    SELECT @LastLoadDate = LastLoadDate
    FROM Silver.Watermark
    WHERE TableName = 'Branches';

    MERGE Silver.DimBranch AS Target
    USING (
        SELECT branch_id, branch_name, city, country, manager_name, LastUpdated
        FROM Bronze.Branches_Raw
        WHERE LastUpdated > @LastLoadDate
    ) AS Source
    ON Target.BranchID = Source.branch_id

    WHEN MATCHED AND (
        ISNULL(Target.BranchName, '') <> ISNULL(Source.branch_name, '')
        OR ISNULL(Target.ManagerName, '') <> ISNULL(Source.manager_name, '')
        OR ISNULL(Target.City, '') <> ISNULL(Source.city, '')
        OR ISNULL(Target.Country, '') <> ISNULL(Source.country, '')
    ) THEN
        UPDATE SET
            Target.BranchName = Source.branch_name,
            Target.ManagerName = Source.manager_name,
            Target.City = Source.city,
            Target.Country = Source.country

    WHEN NOT MATCHED BY TARGET THEN
        INSERT (BranchID, BranchName, ManagerName, City, Country)
        VALUES (Source.branch_id, Source.branch_name, Source.manager_name, Source.city, Source.country);

    -- Update watermark
    UPDATE Silver.Watermark
    SET LastLoadDate = (SELECT MAX(LastUpdated) FROM Bronze.Branches_Raw)
    WHERE TableName = 'Branches';
END;
GO

-- ============================================
-- Stored Procedure: Load DimAccount
-- Purpose: Incremental load based on Watermark
-- ============================================
CREATE OR ALTER PROCEDURE Silver.sp_Load_DimAccount
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @LastLoadDate DATETIME;

    SELECT @LastLoadDate = LastLoadDate
    FROM Silver.Watermark
    WHERE TableName = 'Accounts';

    MERGE Silver.DimAccount AS Target
    USING (
        SELECT 
            a.account_id,
            a.customer_id,
            a.account_type,
            a.balance_usd,
            a.open_date,
            a.LastUpdated
        FROM Bronze.Accounts_Raw a
        WHERE a.LastUpdated > @LastLoadDate
    ) AS Source
    INNER JOIN Silver.DimAccountType at
        ON Source.account_type = at.AccountTypeName
    ON Target.AccountID = Source.account_id

    WHEN MATCHED AND (
        ISNULL(Target.BalanceUSD, 0) <> ISNULL(Source.balance_usd, 0)
        OR ISNULL(Target.AccountTypeKey, 0) <> at.AccountTypeKey
    ) THEN
        UPDATE SET
            Target.AccountTypeKey = at.AccountTypeKey,
            Target.BalanceUSD = Source.balance_usd

    WHEN NOT MATCHED BY TARGET THEN
        INSERT (AccountID, CustomerID, AccountTypeKey, BalanceUSD, OpenDate)
        VALUES (Source.account_id, Source.customer_id, at.AccountTypeKey, Source.balance_usd, Source.open_date);

    -- Update watermark
    UPDATE Silver.Watermark
    SET LastLoadDate = (SELECT MAX(LastUpdated) FROM Bronze.Accounts_Raw)
    WHERE TableName = 'Accounts';
END;
GO


-- ============================================
-- Stored Procedure: Load DimDate
-- Purpose: Load all dates dynamically
-- ============================================
CREATE OR ALTER PROCEDURE Silver.sp_Load_DimDate
AS
BEGIN
    SET NOCOUNT ON;

    TRUNCATE TABLE Silver.DimDate;

    DECLARE @StartDate DATE = '2019-01-01';
    DECLARE @EndDate DATE;

    SELECT @EndDate = CAST(MAX(transaction_date) AS DATE)
    FROM Bronze.Transactions_Raw;

    IF @EndDate IS NULL
        SET @EndDate = CAST(GETDATE() AS DATE);

    ;WITH Dates AS (
        SELECT @StartDate AS FullDate
        UNION ALL
        SELECT DATEADD(DAY, 1, FullDate)
        FROM Dates
        WHERE FullDate < @EndDate
    )
    INSERT INTO Silver.DimDate (DateKey, FullDate, Year, Quarter, Month, MonthName, Day, DayOfWeek, DayName)
    SELECT 
        CAST(FORMAT(FullDate, 'yyyyMMdd') AS INT),
        FullDate,
        YEAR(FullDate),
        DATEPART(QUARTER, FullDate),
        MONTH(FullDate),
        DATENAME(MONTH, FullDate),
        DAY(FullDate),
        DATEPART(WEEKDAY, FullDate),
        DATENAME(WEEKDAY, FullDate)
    FROM Dates
    OPTION (MAXRECURSION 3000);
END;
GO


-- ============================================
-- Stored Procedure: Load DimCustomer (SCD Type 2)
-- Purpose: Incremental load with SCD2
-- ============================================
CREATE OR ALTER PROCEDURE Silver.sp_Load_DimCustomer_SCD2
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @LastLoadDate DATETIME;

    SELECT @LastLoadDate = LastLoadDate
    FROM Silver.Watermark
    WHERE TableName = 'Customers';

    -- Step 1: Close old records where data changed
    UPDATE Target
    SET 
        Target.EndDate = GETDATE(),
        Target.IsCurrent = 0
    FROM Silver.DimCustomer AS Target
    INNER JOIN Bronze.Customers_Raw AS Source
        ON Target.CustomerID = Source.customer_id
    WHERE Target.IsCurrent = 1
      AND Source.LastUpdated > @LastLoadDate
      AND (
          ISNULL(Target.FirstName, '') <> ISNULL(Source.first_name, '')
          OR ISNULL(Target.LastName, '') <> ISNULL(Source.last_name, '')
          OR ISNULL(Target.Email, '') <> ISNULL(Source.email, '')
          OR ISNULL(Target.City, '') <> ISNULL(Source.city, '')
          OR ISNULL(Target.CreditScore, -1) <> ISNULL(Source.credit_score, -1)
      );

    -- Step 2: Insert new records (new customers + new versions)
    INSERT INTO Silver.DimCustomer 
        (CustomerID, FirstName, LastName, Email, City, CreditScore, CreatedAt, StartDate, EndDate, IsCurrent)
    SELECT 
        Source.customer_id,
        Source.first_name,
        Source.last_name,
        Source.email,
        Source.city,
        Source.credit_score,
        Source.created_at,
        GETDATE(),
        NULL,
        1
    FROM Bronze.Customers_Raw AS Source
    WHERE Source.LastUpdated > @LastLoadDate
      AND NOT EXISTS (
          SELECT 1 
          FROM Silver.DimCustomer AS Target
          WHERE Target.CustomerID = Source.customer_id 
            AND Target.IsCurrent = 1
      );

    -- Step 3: Update watermark
    UPDATE Silver.Watermark
    SET LastLoadDate = (SELECT MAX(LastUpdated) FROM Bronze.Customers_Raw)
    WHERE TableName = 'Customers';
END;
GO