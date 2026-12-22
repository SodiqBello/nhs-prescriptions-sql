/*
  01  Create PrescriptionsDB and load the four CSV files.

  Before running: change C:\nhs-data\ below to the folder that holds your CSV files.
  SQL Server itself opens the files, so its service account must be able to read that folder.
  Needs SQL Server 2017 or later (for FORMAT = 'CSV').
*/

CREATE DATABASE PrescriptionsDB;
GO
USE PrescriptionsDB;
GO

-- One row per GP practice or other prescribing organisation
CREATE TABLE Medical_Practice (
    PRACTICE_CODE   VARCHAR(10)   NOT NULL CONSTRAINT PK_Medical_Practice PRIMARY KEY,
    PRACTICE_NAME   NVARCHAR(100) NOT NULL,
    ADDRESS_1       NVARCHAR(100) NULL,
    ADDRESS_2       NVARCHAR(100) NULL,
    ADDRESS_3       NVARCHAR(100) NULL,
    ADDRESS_4       NVARCHAR(100) NULL,
    POSTCODE        VARCHAR(10)   NULL
);

-- One row per product, e.g. "Lisinopril 5mg tablets"
CREATE TABLE Drugs (
    BNF_CODE                      VARCHAR(20)   NOT NULL CONSTRAINT PK_Drugs PRIMARY KEY,
    CHEMICAL_SUBSTANCE_BNF_DESCR  NVARCHAR(200) NOT NULL,
    BNF_DESCRIPTION               NVARCHAR(200) NOT NULL,
    BNF_CHAPTER_PLUS_CODE         NVARCHAR(100) NOT NULL
);

-- One row per practice, product and quantity.
-- ITEMS is how many times it was prescribed, so a row is usually several prescriptions.
CREATE TABLE Prescriptions (
    PRESCRIPTION_CODE  INT            NOT NULL CONSTRAINT PK_Prescriptions PRIMARY KEY,
    PRACTICE_CODE      VARCHAR(10)    NOT NULL,
    BNF_CODE           VARCHAR(20)    NOT NULL,
    QUANTITY           DECIMAL(12, 3) NOT NULL,   -- tablets, ml or grams per item
    ITEMS              INT            NOT NULL,
    ACTUAL_COST        DECIMAL(12, 5) NOT NULL,   -- pounds, for the whole row
    CONSTRAINT FK_Prescriptions_Practice
        FOREIGN KEY (PRACTICE_CODE) REFERENCES Medical_Practice (PRACTICE_CODE),
    CONSTRAINT FK_Prescriptions_Drug
        FOREIGN KEY (BNF_CODE) REFERENCES Drugs (BNF_CODE)
);

-- The CSV has no unique column, so SummaryID numbers the rows in file order.
-- It starts at 0 to line up with PRESCRIPTION_CODE. 02_data_checks.sql tests that it does.
CREATE TABLE Prescription_Summary (
    SummaryID       INT IDENTITY(0, 1) NOT NULL CONSTRAINT PK_Prescription_Summary PRIMARY KEY,
    PRACTICE_CODE   VARCHAR(10)    NOT NULL,
    TOTAL_ITEMS     INT            NOT NULL,
    TOTAL_QUANTITY  DECIMAL(12, 3) NOT NULL,
    TOTAL_COST      DECIMAL(12, 5) NOT NULL,
    REPORT_MONTH    VARCHAR(10)    NOT NULL,
    CONSTRAINT FK_Summary_Practice
        FOREIGN KEY (PRACTICE_CODE) REFERENCES Medical_Practice (PRACTICE_CODE)
);
GO

-- BULK INSERT expects the file to have every column of its target.
-- This view leaves out SummaryID, so SQL Server fills it in.
CREATE VIEW Prescription_Summary_Load AS
SELECT PRACTICE_CODE, TOTAL_ITEMS, TOTAL_QUANTITY, TOTAL_COST, REPORT_MONTH
FROM Prescription_Summary;
GO

-- Load parent tables first, because the foreign keys point at them.
BULK INSERT Medical_Practice
FROM 'C:\nhs-data\Medical_Practice.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, ROWTERMINATOR = '0x0d0a', CHECK_CONSTRAINTS, TABLOCK);

BULK INSERT Drugs
FROM 'C:\nhs-data\Drugs.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, ROWTERMINATOR = '0x0d0a', CHECK_CONSTRAINTS, TABLOCK);

BULK INSERT Prescriptions
FROM 'C:\nhs-data\Prescriptions.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, ROWTERMINATOR = '0x0d0a', CHECK_CONSTRAINTS, TABLOCK);

BULK INSERT Prescription_Summary_Load
FROM 'C:\nhs-data\Prescription Summary.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, ROWTERMINATOR = '0x0d0a', CHECK_CONSTRAINTS, TABLOCK);
GO

DROP VIEW Prescription_Summary_Load;
GO
