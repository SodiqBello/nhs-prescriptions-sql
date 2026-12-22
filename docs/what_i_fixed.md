# What I fixed, and why

After my MSc I re-ran every query and compared the totals with the source tables. These are the problems I found.

## 1. Question 4: a join that multiplied the totals

**Question:** what was the most prescribed substance each month?

The product is in one table and the month is in another, so they have to be joined. I had joined them on the practice alone:

```sql
FROM Prescription_Summary PS
JOIN Prescriptions P ON PS.PRACTICE_CODE = P.PRACTICE_CODE
```

A practice has thousands of rows in both tables, so every summary row matched every prescription row from the same practice. This is a **many-to-many join**, and it counts the same items thousands of times.

| | Original | Corrected |
|---|---|---|
| Total items in April | 143,008,729 | 48,655 |
| Top substance | Colecalciferol, in all 12 months | Atorvastatin in 8 of 12 months |

The answer was wrong, not just the size of the numbers. Within each practice, every substance was credited with the practice's whole monthly total once for each row it had. That rewarded the substance with the **most rows**, not the most items. Colecalciferol (vitamin D) comes in many products and quantities, so it has the most rows: 2,407.

**The fix.** Row N of the summary file describes row N of the prescriptions file, so I number the summary rows as they load and join one row to one row:

```sql
FROM Prescriptions P
JOIN Prescription_Summary PS ON PS.SummaryID = P.PRESCRIPTION_CODE
```

This relies on the two files being in the same order, so [check 2](../sql/02_data_checks.sql) tests it. Practice, items, quantity and cost agree on all 116,815 rows.

Joining on those four columns instead would not work. 7,654 rows share all four values with a row for a different product, so some would still match the wrong one.

**How to catch it next time:** add up the total before and after a join. If it grows, rows are being repeated.

## 2. Question 7A: an unfinished query

The submitted file stopped partway through `COUNT(P.PRESCRIPTION_CODE) AS`. I wrote a new query for the question it was meant to answer: does a practice specialise?

A plain count would mostly find the biggest practices. Instead, I compare each BNF chapter's share of a practice's items with its share across Bolton. An index of 2 means twice the usual share. The out-of-hours GP service scores 12.8 for infections, which makes sense for urgent care.

## 3. Question 7B: quantity without items

`QUANTITY` is the amount in **one** item. The original added up `QUANTITY` and ignored how many items there were. Atorvastatin came to 34,024 units, when the true figure is 836,162.

```sql
SUM(P.QUANTITY)             -- original
SUM(P.ITEMS * P.QUANTITY)   -- corrected
```

I also changed the grouping. The original grouped by substance, which can add tablets to millilitres. The new version lists individual tablet and capsule products, so the units match.

## 4. Question 7C: checks that could never find anything

The original looked for costs or items of zero or below, and for prescriptions from unknown practices. There are none of the first, and the foreign key makes the second impossible.

The new version compares each price per unit with the median for the same product. It finds 23 rows worth a look. Most are a few creams that show the same price gap at several practices, which points to pack pricing. The single rows are more interesting, such as 18 sumatriptan tablets costing £69.71 when the typical price would give £2.94.

I use the median because one extreme price can drag an average towards itself.

## 5. Questions 5 and 7D: labels that promised too much

- **Question 5** counted rows and called them prescriptions. There are 116,815 rows but 541,871 items. I kept the row figures under accurate names and added items and cost per item.
- **Question 7D** was titled "Comparison of Current with Previous", but it compares each row with its practice's average. I renamed it. A real comparison over time needs reliable months.

## Questions 2, 3 and 6

These gave correct results. I added sorting to 2 and 3. Question 6 now also names the product, which shows that the biggest costs are usually many items added together rather than one expensive prescription.
