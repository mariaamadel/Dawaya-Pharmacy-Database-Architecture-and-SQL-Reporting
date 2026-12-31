Normalized PostgreSQL database for a seven-branch pharmacy chain, with the ERD, migration scripts and ten SQL business reports.

# 16973 - Practice Project: Pharmacy Chain Database & SQL Reporting

Written assignment for the Sprints Data Analysis track (Sprint 1, practice project). The brief is a
consulting engagement from the VP of Operations at Dawaya Pharmacy: replace their flat spreadsheet
with a normalized PostgreSQL database, migrate three months of history, and prove the value by
answering ten business questions.

## What is in here

```
16973/
├── scripts/
│   ├── schema.sql      -- 7 tables, PK/FK/CHECK constraints, indexes
│   ├── seed.sql        -- the data migration, generated from the real CSV
│   └── queries.sql     -- the ten business questions with a business insight each
├── docs/
│   ├── Dawaya_Database_Architecture_and_Insights.pdf
│   ├── data_dictionary.md
│   └── business_questions.md
├── data/
│   └── flat_sales_export.csv
├── erd.dot             -- Graphviz source for the ERD in the report
└── README.md
```

| File | What it is |
| --- | --- |
| `docs/Dawaya_Database_Architecture_and_Insights.pdf` | The report: relational-vs-flat-file justification, the ERD, the 3NF decomposition and how it resolves the update/insert/delete anomalies, the data quality decisions made in the load, and all ten questions with their results and insights. 6 pages, A4. |
| `scripts/schema.sql` | The DDL: `branches`, `pharmacists`, `categories`, `products`, `customers`, `sales`, `sale_items`, with SERIAL/text keys, foreign keys, CHECK constraints and indexes. Verified to execute. |
| `scripts/seed.sql` | The load, generated from the real export: 571 clean sale lines after removing 2 duplicated rows, 7 branches (including BR-07 Dawaya New Capital from the data dictionary), 13 pharmacists, 9 categories, 32 products, 95 loyalty customers, 281 sales. |
| `scripts/queries.sql` | The ten answers, using fundamental SQL only - no window functions, no CTEs, as the engagement constraints require. |

## How to run it

```bash
createdb dawaya
psql -d dawaya -f scripts/schema.sql
psql -d dawaya -f scripts/seed.sql
psql -d dawaya -f scripts/queries.sql
```

PostgreSQL 14 or later, no extensions. Run the three files in that order - the seed relies on the
foreign keys existing.

## Numbers a reviewer can check

| Check | Expected |
| --- | --- |
| Raw rows in the CSV | 573 |
| Rows loaded into `sale_items` | 571 (2 identical lines removed) |
| Sales (checkouts) | 281 |
| Guest checkouts | 55 |
| Branches / pharmacists | 7 / 13 (includes BR-07 and PH-0113 from the data dictionary) |
| Products / categories / customers | 32 / 9 / 95 |
| Lines where quantity x unit price != line total | 4, kept as recorded and listed in the report |

## Notes

The ERD is embedded in the report; `erd.dot` regenerates it with
`dot -Tpng erd.dot -o erd.png`. The two duplicated rows removed at load are fully identical (same
transaction, product, quantity and price), so no genuine second purchase was discarded.
