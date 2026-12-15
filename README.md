# Marketing Campaign Performance Database

A relational database and SQL query set that tracks fictional pharmaceutical marketing campaigns and how they perform across advertising channels. Built for a Database Management Systems course at San José State University.

> **All brands, campaigns, and numbers are fictional.** This is a class project, not real client data.

## The scenario

Imagine a marketing analytics team that supports pharmaceutical clients. The team needs to answer questions like:

- Which campaigns went over budget?
- Which channels turn impressions into clicks most efficiently?
- Can we trust the data behind the spend numbers?

This database stores clients and brands, campaigns, advertising channels, the reporting sources the numbers come from, and the daily or monthly performance results.

## Database design

Five tables connected by primary and foreign keys:

| Table | What it stores |
|---|---|
| `ClientBrand` | Client company, brand, drug, therapeutic area, and target market |
| `MarketingCampaign` | Campaign name, dates, budget, objective, and status (linked to a brand) |
| `MarketingChannel` | Advertising channels such as TV, Google Search, LinkedIn, and email |
| `DataSource` | Where performance data comes from, how often it refreshes, and its QA status |
| `CampaignPerformance` | Impressions, clicks, conversions, and spend for a campaign on a channel from a data source |

`CampaignPerformance` is the central table. Each row links one campaign, one channel, and one data source.

```
ClientBrand 1──< MarketingCampaign 1──< CampaignPerformance >──1 MarketingChannel
                                                  │
                                                  └──1 DataSource
```

## Repository contents

| Folder or file | Purpose |
|---|---|
| `DDL` | Drops and creates the five tables |
| `SampleData` | INSERT statements for all tables (12 brands, 16 campaigns, 10 channels, 9 data sources, 45 performance rows) |
| `Queries` | Seven commented queries (listed below) |

## How to run it

Written in Oracle SQL. Run the files in this order:

1. DDL (creates the tables)
2. SampleData (loads the data)
3. Queries (run any query you like)

## What the queries answer

| # | Business question | SQL concepts |
|---|---|---|
| 1 | Which campaigns under $400K reached over 1M impressions? | JOIN, SUM, GROUP BY, HAVING |
| 2 | Which campaigns went over budget, and by how much? | JOIN, calculated column, HAVING |
| 3 | How do digital channels compare on click-through rate and cost per click? | Calculated metrics, NULL handling |
| 4 | Which campaigns have no performance data yet? | LEFT JOIN, IS NULL |
| 5 | How much spend relies on data sources that have not passed QA? | Multi-table JOIN, data-quality filtering |
| 6 | How do campaigns rank by spend within each therapeutic area? | CTE, window function (RANK) |
| 7 | A reusable campaign summary view | CREATE VIEW, COALESCE |

## Sample output

**Query 2: campaigns over budget**

| Campaign | Budget | Total spend | Amount over budget |
|---|---|---|---|
| Ozempic and Diabetes Awareness Campaign | 285,000 | 1,250,000 | 965,000 |
| Keytruda Oncology Provider Outreach Campaign | 640,000 | 655,000 | 15,000 |
| Shingrix Vaccination Awareness Campaign | 275,000 | 287,000 | 12,000 |

**Query 4: campaigns with no performance data**

| Campaign | Status | Start date | Budget |
|---|---|---|---|
| Keytruda Lung Cancer Awareness Campaign | Planned | 2027-01-15 | 600,000 |

## Skills demonstrated

Relational database design, primary and foreign keys, SQL (JOINs, aggregation, GROUP BY/HAVING, LEFT JOIN, CTEs, window functions, views), data quality checks, and budget variance analysis.

## Possible improvements

- Split client names into their own `Client` table to fully normalize the design
- Add CHECK constraints (for example, spend and budget must be non-negative)
- Connect the query results to Excel or Power BI for charts
