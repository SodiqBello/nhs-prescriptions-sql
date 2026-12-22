/*
  02  Check the data before trusting any answer.
  These checks were added after the MSc.
*/
USE PrescriptionsDB;
GO

-- CHECK 1: Row counts after import.
-- Expected: 60, 6148, 116815, 116815
SELECT
    (SELECT COUNT(*) FROM Medical_Practice)     AS Practices,
    (SELECT COUNT(*) FROM Drugs)                AS Drugs,
    (SELECT COUNT(*) FROM Prescriptions)        AS Prescription_Rows,
    (SELECT COUNT(*) FROM Prescription_Summary) AS Summary_Rows;
GO

-- CHECK 2: Does summary row N describe prescription row N?
-- Question 4 relies on this. Expected: 116815 rows compared, 0 mismatches.
SELECT
    COUNT(*) AS Rows_Compared,
    SUM(CASE
            WHEN PS.PRACTICE_CODE  = P.PRACTICE_CODE
             AND PS.TOTAL_ITEMS    = P.ITEMS
             AND PS.TOTAL_QUANTITY = P.QUANTITY
             AND PS.TOTAL_COST     = P.ACTUAL_COST
            THEN 0 ELSE 1
        END) AS Mismatches
FROM Prescriptions P
JOIN Prescription_Summary PS ON PS.SummaryID = P.PRESCRIPTION_CODE;
GO

-- CHECK 3: Are there impossible values? Expected: 0 in every column.
SELECT
    COUNT(CASE WHEN ACTUAL_COST <= 0 THEN 1 END) AS Zero_Or_Negative_Cost,
    COUNT(CASE WHEN ITEMS       <= 0 THEN 1 END) AS Zero_Or_Negative_Items,
    COUNT(CASE WHEN QUANTITY    <= 0 THEN 1 END) AS Zero_Or_Negative_Quantity
FROM Prescriptions;
GO

-- CHECK 4: Does the data really cover twelve months?
-- Practices prescribe the same products every month, so a full year should contain
-- the same practice, product and quantity many times. Result: 0 repeats.
SELECT COUNT(*) AS Repeated_Combinations
FROM (
    SELECT PRACTICE_CODE, BNF_CODE, QUANTITY
    FROM Prescriptions
    GROUP BY PRACTICE_CODE, BNF_CODE, QUANTITY
    HAVING COUNT(*) > 1
) AS Repeats;
GO

-- CHECK 5: Do flu vaccines follow the seasons?
-- They should cluster in autumn and winter. Here they appear in all twelve months.
SELECT
    PS.REPORT_MONTH,
    COUNT(*)                                                                  AS All_Rows,
    SUM(CASE WHEN D.CHEMICAL_SUBSTANCE_BNF_DESCR = 'Influenza' THEN P.ITEMS ELSE 0 END) AS Flu_Vaccine_Items
FROM Prescriptions P
JOIN Prescription_Summary PS ON PS.SummaryID = P.PRESCRIPTION_CODE
JOIN Drugs D                 ON D.BNF_CODE = P.BNF_CODE
GROUP BY PS.REPORT_MONTH
ORDER BY MONTH(CONVERT(DATE, '1 ' + PS.REPORT_MONTH + ' 2000', 106));
GO
