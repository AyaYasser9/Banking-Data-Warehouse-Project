USE Bank_DW;
GO

-- ============================================
-- Stored Procedure: Load FactTransactions
-- Purpose: Incremental load with duplicate check
-- ============================================
CREATE OR ALTER PROCEDURE Gold.sp_Load_FactTransactions
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @LastLoadDate DATETIME;

    SELECT @LastLoadDate = LastLoadDate
    FROM Silver.Watermark
    WHERE TableName = 'Transactions';

    -- Insert new transactions only (avoid duplicates)
    INSERT INTO Gold.FactTransactions 
        (TransactionID, AccountKey, DateKey, MerchantID, AmountUSD, TransactionDate)
    SELECT 
        t.transaction_id,
        a.AccountKey,
        CAST(FORMAT(t.transaction_date, 'yyyyMMdd') AS INT),
        t.merchant_id,
        t.amount_usd,
        t.transaction_date
    FROM Bronze.Transactions_Raw t
    INNER JOIN Silver.DimAccount a
        ON t.account_id = a.AccountID
    WHERE t.LastUpdated > @LastLoadDate
      AND NOT EXISTS (
          SELECT 1 FROM Gold.FactTransactions f
          WHERE f.TransactionID = t.transaction_id
      );

    -- Update watermark
    UPDATE Silver.Watermark
    SET LastLoadDate = (SELECT MAX(LastUpdated) FROM Bronze.Transactions_Raw)
    WHERE TableName = 'Transactions';
END;
GO