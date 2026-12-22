/*
  03  Core questions about prescribing in Bolton.

  "Row" means one practice, product and quantity. ITEMS counts how many times it was prescribed.
  Question numbers follow the original coursework.
*/
USE PrescriptionsDB;
GO

-- QUESTION 2: Which products are tablets or capsules?
-- Finds products with either word in the description. A few use "tab" or "caps" and are missed.
SELECT
    BNF_CODE,
    CHEMICAL_SUBSTANCE_BNF_DESCR,
    BNF_DESCRIPTION,
    BNF_CHAPTER_PLUS_CODE
FROM Drugs
WHERE BNF_DESCRIPTION LIKE '%tablet%'
   OR BNF_DESCRIPTION LIKE '%capsule%'
ORDER BY BNF_DESCRIPTION;
GO

-- QUESTION 3: What total quantity does each row represent, to the nearest whole number?
SELECT
    PRESCRIPTION_CODE,
    PRACTICE_CODE,
    BNF_CODE,
    ITEMS,
    QUANTITY,
    CAST(ROUND(ITEMS * QUANTITY, 0) AS INT) AS Total_Rounded_Quantity
FROM Prescriptions
ORDER BY PRESCRIPTION_CODE;
GO

-- QUESTION 4: What was the most prescribed substance in each month?
-- Corrected: each prescription row is matched to its own summary row, not to every
-- summary row from the same practice. See docs/what_i_fixed.md.
-- The month labels are not reliable (02_data_checks.sql, checks 4 and 5).
WITH MonthlySubstanceTotals AS (
    SELECT
        PS.REPORT_MONTH,
        D.CHEMICAL_SUBSTANCE_BNF_DESCR,
        SUM(P.ITEMS) AS Total_Items,
        -- RANK keeps ties; ROW_NUMBER would drop one of them at random
        RANK() OVER (
            PARTITION BY PS.REPORT_MONTH
            ORDER BY SUM(P.ITEMS) DESC
        ) AS Substance_Rank
    FROM Prescriptions P
    JOIN Prescription_Summary PS ON PS.SummaryID = P.PRESCRIPTION_CODE
    JOIN Drugs D                 ON D.BNF_CODE = P.BNF_CODE
    GROUP BY PS.REPORT_MONTH, D.CHEMICAL_SUBSTANCE_BNF_DESCR
)
SELECT
    REPORT_MONTH,
    CHEMICAL_SUBSTANCE_BNF_DESCR AS Most_Prescribed_Substance,
    Total_Items
FROM MonthlySubstanceTotals
WHERE Substance_Rank = 1
ORDER BY MONTH(CONVERT(DATE, '1 ' + REPORT_MONTH + ' 2000', 106));
GO

-- QUESTION 4B: And across the whole dataset? This does not depend on the month labels.
SELECT TOP (10)
    D.CHEMICAL_SUBSTANCE_BNF_DESCR              AS Substance,
    SUM(P.ITEMS)                                AS Total_Items,
    CAST(SUM(P.ACTUAL_COST) AS DECIMAL(12, 2))  AS Total_Cost
FROM Prescriptions P
JOIN Drugs D ON D.BNF_CODE = P.BNF_CODE
GROUP BY D.CHEMICAL_SUBSTANCE_BNF_DESCR
ORDER BY Total_Items DESC;
GO

-- QUESTION 4C: Which substances cost the most?
SELECT TOP (10)
    D.CHEMICAL_SUBSTANCE_BNF_DESCR              AS Substance,
    SUM(P.ITEMS)                                AS Total_Items,
    CAST(SUM(P.ACTUAL_COST) AS DECIMAL(12, 2))  AS Total_Cost,
    CAST(100 * SUM(P.ACTUAL_COST) / (SELECT SUM(ACTUAL_COST) FROM Prescriptions)
         AS DECIMAL(5, 1))                      AS Percent_Of_Cost
FROM Prescriptions P
JOIN Drugs D ON D.BNF_CODE = P.BNF_CODE
GROUP BY D.CHEMICAL_SUBSTANCE_BNF_DESCR
ORDER BY Total_Cost DESC;
GO

-- QUESTION 5: How do volume and cost compare across BNF chapters?
-- Row_Count, and the average, minimum and maximum cost per row, are the original answer.
-- Items, cost per item and share of cost were added because one row covers many prescriptions.
SELECT
    D.BNF_CHAPTER_PLUS_CODE,
    COUNT(*)                                                            AS Row_Count,
    SUM(P.ITEMS)                                                        AS Total_Items,
    CAST(SUM(P.ACTUAL_COST) AS DECIMAL(12, 2))                          AS Total_Cost,
    CAST(100 * SUM(P.ACTUAL_COST) / SUM(SUM(P.ACTUAL_COST)) OVER ()
         AS DECIMAL(5, 1))                                              AS Percent_Of_Cost,
    CAST(SUM(P.ACTUAL_COST) / SUM(P.ITEMS) AS DECIMAL(12, 2))           AS Average_Cost_Per_Item,
    CAST(AVG(P.ACTUAL_COST) AS DECIMAL(12, 2))                          AS Average_Cost_Per_Row,
    CAST(MIN(P.ACTUAL_COST) AS DECIMAL(12, 2))                          AS Minimum_Row_Cost,
    CAST(MAX(P.ACTUAL_COST) AS DECIMAL(12, 2))                          AS Maximum_Row_Cost
FROM Prescriptions P
JOIN Drugs D ON D.BNF_CODE = P.BNF_CODE
GROUP BY D.BNF_CHAPTER_PLUS_CODE
ORDER BY Total_Cost DESC;
GO

-- QUESTION 6: What is each practice's highest-cost row, where it is over £4,000?
-- The product and items were added to show why the cost is high.
WITH RankedRows AS (
    SELECT
        P.PRACTICE_CODE,
        P.BNF_CODE,
        P.ITEMS,
        P.ACTUAL_COST,
        ROW_NUMBER() OVER (
            PARTITION BY P.PRACTICE_CODE
            ORDER BY P.ACTUAL_COST DESC, P.PRESCRIPTION_CODE
        ) AS Cost_Rank
    FROM Prescriptions P
)
SELECT
    MP.PRACTICE_CODE,
    MP.PRACTICE_NAME,
    D.BNF_DESCRIPTION                                        AS Product,
    R.ITEMS,
    CAST(R.ACTUAL_COST AS DECIMAL(12, 2))                    AS Highest_Row_Cost,
    CAST(R.ACTUAL_COST / R.ITEMS AS DECIMAL(12, 2))          AS Cost_Per_Item
FROM RankedRows R
JOIN Medical_Practice MP ON MP.PRACTICE_CODE = R.PRACTICE_CODE
JOIN Drugs D             ON D.BNF_CODE = R.BNF_CODE
WHERE R.Cost_Rank = 1
  AND R.ACTUAL_COST > 4000
ORDER BY R.ACTUAL_COST DESC;
GO
