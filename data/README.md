# Data

The CSV files are not in this repository. They came to me as university coursework, and I can't confirm which release they were taken from. The query outputs are in [`results`](../results), so you can see the answers without them.

## Files the scripts expect

| File | Rows | One row is |
|---|---|---|
| `Medical_Practice.csv` | 60 | A GP practice or other prescribing service |
| `Drugs.csv` | 6,148 | A product, such as "Lisinopril 5mg tablets" |
| `Prescriptions.csv` | 116,815 | A practice, product and quantity |
| `Prescription Summary.csv` | 116,815 | The same rows without the product, plus a month |

## What the main columns mean

| Column | Meaning |
|---|---|
| `ITEMS` | How many times the product was prescribed in that quantity |
| `QUANTITY` | Amount in each item: tablets, millilitres or grams, depending on the product |
| `ACTUAL_COST` | Estimated cost to the NHS in pounds, for the whole row |
| `REPORT_MONTH` | Month label. It does not look reliable: see the [main README](../README.md#can-the-months-be-trusted) |

NHS Digital's [glossary](https://nhsd-proxy.openprescribing.net/data-and-information/areas-of-interest/prescribing/practice-level-prescribing-in-england-a-summary/practice-level-prescribing-glossary-of-terms) gives fuller definitions of items, quantity and cost.

## Source and licence

The files are an extract for Bolton of prescribing data published monthly by the NHS in England. The column names match the NHS Business Services Authority's [English Prescribing Dataset](https://opendata.nhsbsa.net/dataset/english-prescribing-data-epd), which is published under the [Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/). That licence allows reuse, including publishing results, if the source is credited.

Contains public sector information licensed under the Open Government Licence v3.0. NHSBSA Copyright 2020-2025.

The data is about practices and products. It contains no patient information.
