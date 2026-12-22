# What does Bolton prescribe, and what does it cost?

**Aim:** To build a relational database from NHS prescribing data for Bolton, and use SQL to analyse prescribing patterns and support decisions about medicines.

## Introduction

The NHS publishes prescribing data for England every month. This project uses an extract for Bolton, supplied as four separate files: practices, medicines, prescribing records and summaries. I linked them in one database, so that every record belongs to a known practice and medicine, then wrote queries to find what is prescribed, what it costs and what looks unusual.

I used SQL Server to analyse NHS prescribing data for Bolton: 541,871 prescription items costing £4.5 million, from 60 GP practices and other services.

This is a project coursework for my MSc Data Science. I later re-checked every query, corrected the ones that were wrong and [wrote up what I found](docs/what_i_fixed.md).

## What I found

- **What is prescribed most is not what costs most.** Atorvastatin, for cholesterol, is the most prescribed substance, with 24,540 items costing £28,340. Apixaban, which prevents blood clots, has 4,457 items but costs £225,816. That is 5% of all spending from under 1% of items.
- **Three areas take half the budget.** Central nervous system, endocrine and cardiovascular medicines make up 50% of the cost.
- **The largest single costs are mostly volume, not price.** The highest is £21,571, for 1,709 flu vaccines at one practice, or £12.62 each.
- **Some services stand out for good reason.** 47.5% of the out-of-hours GP service's items are for infections, against 3.7% across Bolton.

| BNF chapter | Items | Cost | Share of cost | Cost per item |
|---|---|---|---|---|
| Central nervous system | 113,488 | £819,777 | 18.0% | £7.22 |
| Endocrine system | 57,647 | £762,252 | 16.8% | £13.22 |
| Cardiovascular system | 146,661 | £690,613 | 15.2% | £4.71 |
| Respiratory system | 39,838 | £535,436 | 11.8% | £13.44 |
| Nutrition and blood | 28,325 | £332,183 | 7.3% | £11.73 |

*The five highest-cost chapters of 20. The full table is in [results/q5.csv](results/q5.csv).*

## The mistake that taught me the most

My original query for the most prescribed substance each month counted 143 million items in April. The real figure is 48,655.

I had joined two tables on the practice alone. Each practice has thousands of rows in both, so every row matched thousands of others. The query ran without an error and named the wrong substance in all twelve months. [What I fixed, and why](docs/what_i_fixed.md) explains this and the other corrections.

## Can the months be trusted?

Probably not. The data has a month column, but three things suggest that it covers a much shorter period, perhaps one month, with the labels added at random:

- **Nothing repeats.** Practices prescribe the same things month after month, yet no combination of practice, product and quantity appears twice in 116,815 rows.
- **Flu vaccines appear all year.** April has 1,953 vaccine items, almost as many as September.
- **The mix barely changes.** Rows are spread almost evenly over the months, and the balance between types of medicine shows no seasonal pattern.

So I answer the monthly question to show the method, but draw no conclusions about trends or seasons.

## How the tables fit together

```mermaid
erDiagram
    Medical_Practice ||--o{ Prescriptions : "prescribes"
    Drugs ||--o{ Prescriptions : "is prescribed in"
    Medical_Practice ||--o{ Prescription_Summary : "is summarised in"
    Medical_Practice {
        varchar PRACTICE_CODE PK
        nvarchar PRACTICE_NAME
    }
    Drugs {
        varchar BNF_CODE PK
        nvarchar CHEMICAL_SUBSTANCE_BNF_DESCR
        nvarchar BNF_DESCRIPTION
        nvarchar BNF_CHAPTER_PLUS_CODE
    }
    Prescriptions {
        int PRESCRIPTION_CODE PK
        varchar PRACTICE_CODE FK
        varchar BNF_CODE FK
        decimal QUANTITY
        int ITEMS
        decimal ACTUAL_COST
    }
    Prescription_Summary {
        int SummaryID PK
        varchar PRACTICE_CODE FK
        int TOTAL_ITEMS
        decimal TOTAL_QUANTITY
        decimal TOTAL_COST
        varchar REPORT_MONTH
    }
```

*Address columns are left out of the diagram.*

## The scripts

| Script | What it does | SQL used |
|---|---|---|
| [01_create_and_load](sql/01_create_and_load.sql) | Builds the database and loads the files | Keys, constraints, `BULK INSERT` |
| [02_data_checks](sql/02_data_checks.sql) | Tests the data before it is used | `CASE`, `HAVING`, subqueries |
| [03_prescribing_questions](sql/03_prescribing_questions.sql) | Volume and cost by substance, chapter and practice | Joins, CTEs, `RANK`, window totals |
| [04_business_questions](sql/04_business_questions.sql) | Specialisation, bulk buying, unusual prices | `IN`, `PERCENTILE_CONT`, `PARTITION BY` |

Each answer is saved in [`results`](results) under its question number. Question 3 returns one line per row of data, so only the first 20 are saved.

## Limitations

- **It is a snapshot.** Without reliable months, I can't say what is rising or falling.
- **Practices are not adjusted for size.** I don't have patient numbers or ages, so a higher total doesn't mean a practice prescribes too much.
- **It shows what was prescribed, not why.** An unusual figure is a reason to ask a question, not evidence of a problem.

**Next steps:** download twelve real months from the NHS, add patient numbers to compare practices fairly, and build a Power BI dashboard.

## Run it yourself

You need SQL Server 2017 or later and the four CSV files described in [data/README.md](data/README.md). They are not included, for the reasons given there.

1. In `01_create_and_load.sql`, change `C:\nhs-data\` to your folder.
2. Run the four scripts in order in SQL Server Management Studio.

I tested the scripts on SQL Server 2022.

## Data source

Contains public sector information licensed under the [Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/). NHSBSA Copyright 2020-2025.
