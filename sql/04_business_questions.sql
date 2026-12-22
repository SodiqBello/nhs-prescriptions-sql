/*
  04  Four further questions a health analyst might be asked.
*/
USE PrescriptionsDB;
GO

-- QUESTION 7A: Which practices prescribe unusually heavily in one area?
-- Completed after the MSc: the original query was cut off in the submitted file.
--
-- Specialisation index = chapter's share of the practice's items
--                        / chapter's share of all Bolton items.
-- 1 is typical, 2 is twice the Bolton share. Small practices and small chapters are left out,
-- because a handful of items can produce a very high index.
WITH ChapterItems AS (
    SELECT P.PRACTICE_CODE, D.BNF_CHAPTER_PLUS_CODE, SUM(P.ITEMS) AS Items
    FROM Prescriptions P
    JOIN Drugs D ON D.BNF_CODE = P.BNF_CODE
    GROUP BY P.PRACTICE_CODE, D.BNF_CHAPTER_PLUS_CODE
),
Shares AS (
    SELECT
        PRACTICE_CODE,
        BNF_CHAPTER_PLUS_CODE,
        Items,
        1.0 * Items / SUM(Items) OVER (PARTITION BY PRACTICE_CODE) AS Practice_Share,
        1.0 * SUM(Items) OVER (PARTITION BY BNF_CHAPTER_PLUS_CODE)
            / SUM(Items) OVER ()                                   AS Bolton_Share
    FROM ChapterItems
),
Ranked AS (
    SELECT
        *,
        Practice_Share / Bolton_Share AS Specialisation_Index,
        ROW_NUMBER() OVER (
            PARTITION BY PRACTICE_CODE
            ORDER BY Practice_Share / Bolton_Share DESC
        ) AS Index_Rank
    FROM Shares
    WHERE Items >= 100
      AND PRACTICE_CODE IN (
            SELECT PRACTICE_CODE
            FROM Prescriptions
            GROUP BY PRACTICE_CODE
            HAVING SUM(ITEMS) >= 1000
      )
)
SELECT
    MP.PRACTICE_NAME,
    R.BNF_CHAPTER_PLUS_CODE                            AS Most_Distinctive_Chapter,
    R.Items,
    CAST(100 * R.Practice_Share AS DECIMAL(5, 1))      AS Percent_Of_Practice_Items,
    CAST(100 * R.Bolton_Share AS DECIMAL(5, 1))        AS Percent_Of_Bolton_Items,
    CAST(R.Specialisation_Index AS DECIMAL(6, 2))      AS Specialisation_Index
FROM Ranked R
JOIN Medical_Practice MP ON MP.PRACTICE_CODE = R.PRACTICE_CODE
WHERE R.Index_Rank = 1
ORDER BY R.Specialisation_Index DESC;
GO

-- QUESTION 7B: Which tablets and capsules are used in large enough volumes to buy in bulk?
-- Corrected: total quantity is ITEMS * QUANTITY. The original added up QUANTITY alone.
-- Grouped by product, and limited to tablets and capsules, so that tablets are
-- never added to millilitres or grams.
SELECT
    D.BNF_DESCRIPTION                             AS Product,
    CAST(SUM(P.ITEMS * P.QUANTITY) AS INT)        AS Total_Units,
    SUM(P.ITEMS)                                  AS Total_Items,
    COUNT(DISTINCT P.PRACTICE_CODE)               AS Practices_Prescribing,
    CAST(SUM(P.ACTUAL_COST) AS DECIMAL(12, 2))    AS Total_Cost
FROM Prescriptions P
JOIN Drugs D ON D.BNF_CODE = P.BNF_CODE
WHERE D.BNF_DESCRIPTION LIKE '%tablet%'
   OR D.BNF_DESCRIPTION LIKE '%capsule%'
GROUP BY D.BNF_CODE, D.BNF_DESCRIPTION
HAVING SUM(P.ITEMS * P.QUANTITY) > 10000
ORDER BY Total_Units DESC;
GO

-- QUESTION 7C: Which rows look unusual enough to check?
-- The original looked for impossible values and unknown practices. There are none: see check 3,
-- and the foreign key blocks unknown practices. This version compares the price per unit with
-- the typical (median) price of the same product, and lists rows at least 3 times the typical
-- price and at least £20 over it. These are prompts to look closer, not proof of an error.
WITH UnitPrices AS (
    SELECT
        P.PRESCRIPTION_CODE,
        P.PRACTICE_CODE,
        P.BNF_CODE,
        P.ITEMS,
        P.QUANTITY,
        P.ACTUAL_COST,
        P.ACTUAL_COST / (P.ITEMS * P.QUANTITY) AS Unit_Price,
        PERCENTILE_CONT(0.5)
            WITHIN GROUP (ORDER BY P.ACTUAL_COST / (P.ITEMS * P.QUANTITY))
            OVER (PARTITION BY P.BNF_CODE)     AS Typical_Unit_Price,
        COUNT(*) OVER (PARTITION BY P.BNF_CODE) AS Product_Rows
    FROM Prescriptions P
)
SELECT
    U.PRESCRIPTION_CODE,
    MP.PRACTICE_NAME,
    D.BNF_DESCRIPTION                                                        AS Product,
    U.ITEMS,
    CAST(U.QUANTITY AS DECIMAL(12, 1))                                       AS Quantity,
    CAST(U.ACTUAL_COST AS DECIMAL(12, 2))                                    AS Actual_Cost,
    CAST(U.ITEMS * U.QUANTITY * U.Typical_Unit_Price AS DECIMAL(12, 2))      AS Cost_At_Typical_Price,
    CAST(U.Unit_Price / U.Typical_Unit_Price AS DECIMAL(6, 1))               AS Times_Typical_Price
FROM UnitPrices U
JOIN Medical_Practice MP ON MP.PRACTICE_CODE = U.PRACTICE_CODE
JOIN Drugs D             ON D.BNF_CODE = U.BNF_CODE
WHERE U.Product_Rows >= 5
  AND U.Unit_Price >= 3 * U.Typical_Unit_Price
  AND U.ACTUAL_COST - U.ITEMS * U.QUANTITY * U.Typical_Unit_Price >= 20
  AND D.BNF_DESCRIPTION NOT LIKE 'Exception Handler%'   -- a catch-all code, not one product
ORDER BY U.ACTUAL_COST - U.ITEMS * U.QUANTITY * U.Typical_Unit_Price DESC;
GO

-- QUESTION 7D: Which rows cost far more than the average row at the same practice?
-- Originally titled "Comparison of Current with Previous", but it compares with an average,
-- not an earlier period. A true month-on-month comparison needs reliable months (check 4).
SELECT TOP (20)
    MP.PRACTICE_NAME,
    D.BNF_DESCRIPTION                                                AS Product,
    C.ITEMS,
    CAST(C.ACTUAL_COST AS DECIMAL(12, 2))                            AS Row_Cost,
    CAST(C.Average_Row_Cost AS DECIMAL(12, 2))                       AS Practice_Average_Row_Cost,
    CAST(C.ACTUAL_COST - C.Average_Row_Cost AS DECIMAL(12, 2))       AS Difference
FROM (
    SELECT *, AVG(ACTUAL_COST) OVER (PARTITION BY PRACTICE_CODE) AS Average_Row_Cost
    FROM Prescriptions
) AS C
JOIN Medical_Practice MP ON MP.PRACTICE_CODE = C.PRACTICE_CODE
JOIN Drugs D             ON D.BNF_CODE = C.BNF_CODE
ORDER BY Difference DESC;
GO
