---
title: Loading data with COPY INTO
tag: Fabric
date: 2026-12-07
summary: Load CSV and Parquet files into a warehouse table with one SQL command.
---

## Before you start

- A warehouse (see "Fabric Data Warehouse basics").
- Files in storage, for example Azure Data Lake Storage, with a way to read them (a URL and a key or a Microsoft Entra login).

> Note: Microsoft changes button names and menus now and then. If a name on your screen is a little different, look for the same icon or the same word. The idea stays the same.

## The idea in plain words

`COPY INTO` reads files from storage and writes them into a warehouse table. It is the fast way to load a lot of data using SQL only.

## Steps: load a Parquet file

1. In your warehouse, make the table first:

```sql
CREATE TABLE dbo.stg_orders (
    order_id    INT,
    customer_id INT,
    amount      DECIMAL(18,2),
    order_date  DATE
);
```

2. Run the copy command:

```sql
COPY INTO dbo.stg_orders
FROM 'https://mystorage.dfs.core.windows.net/raw/orders/*.parquet'
WITH (
    FILE_TYPE = 'PARQUET'
);
```

If your Microsoft Entra login can read that storage, no key is needed.

## Steps: load a CSV file

```sql
COPY INTO dbo.stg_orders
FROM 'https://mystorage.dfs.core.windows.net/raw/orders/orders.csv'
WITH (
    FILE_TYPE = 'CSV',
    FIRSTROW  = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0A'
);
```

`FIRSTROW = 2` skips the header line.

## Using a key

```sql
WITH (
    FILE_TYPE = 'CSV',
    CREDENTIAL = (IDENTITY = 'Shared Access Signature', SECRET = '<your-sas-token>')
)
```

> Warning: do not paste real secrets into code you share or save in Git. Use a pipeline connection or an Entra login when you can.

## After the load

1. Check the count: `SELECT COUNT(*) FROM dbo.stg_orders;`
2. Compare with the file count.
3. Move the data from staging to the final table with `INSERT ... SELECT`, and clean it on the way.

## If it fails

| Error type | Likely cause |
|---|---|
| Cannot access the file | Wrong path, or no permission on the storage |
| Conversion error | Column type does not match the data, or wrong delimiter |
| Zero rows | Wrong wildcard path, or header row problem |

You can also use a **Copy data** activity in a pipeline with the warehouse as the destination. It does the same job with a screen.

## Words you will hear

| Word | Simple meaning |
|---|---|
| COPY INTO | The SQL command to bulk load files. |
| Staging table | A temporary landing table before the final one. |
| SAS token | A temporary key to read a storage folder. |

## Where you use this in the projects

- [Gold star schema](https://maktratech.com/#/post/proj-10-gold-star) loads Gold tables from Silver.

## Check yourself

Try to answer first. Then open the answer.

??? What does FIRSTROW = 2 do?
It skips the header line of a CSV file.
???

??? Why load into a staging table first?
So you can check and clean the data before it goes into the final table.
???

??? What is another way to load a warehouse without SQL?
A Copy data activity in a pipeline.
???
