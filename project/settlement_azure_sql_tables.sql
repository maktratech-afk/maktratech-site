CREATE SCHEMA stg;
GO
CREATE SCHEMA fin;
GO

CREATE TABLE stg.bank_settlement (
    bank_ref        VARCHAR(30),
    payment_id      INT,
    claim_id        INT,
    amount          DECIMAL(10,2),
    settlement_date DATE,
    status          VARCHAR(20),
    source_file     VARCHAR(200),
    loaded_at       DATETIME2 DEFAULT SYSUTCDATETIME()
);

CREATE TABLE stg.tpa_settlement (
    tpa_ref         VARCHAR(30),
    claim_id        INT,
    provider_name   VARCHAR(100),
    billed_amount   DECIMAL(10,2),
    approved_amount DECIMAL(10,2),
    service_date    DATE,
    source_file     VARCHAR(200),
    loaded_at       DATETIME2 DEFAULT SYSUTCDATETIME()
);

CREATE TABLE stg.repair_invoice (
    invoice_no      VARCHAR(30),
    claim_id        INT,
    shop_name       VARCHAR(100),
    labor_amount    DECIMAL(10,2),
    parts_amount    DECIMAL(10,2),
    total_amount    DECIMAL(10,2),
    invoice_date    DATE,
    source_file     VARCHAR(200),
    loaded_at       DATETIME2 DEFAULT SYSUTCDATETIME()
);

CREATE TABLE fin.claims_ref (
    claim_id      INT PRIMARY KEY,
    claim_amount  DECIMAL(10,2),
    claim_status  VARCHAR(20),
    claim_type    VARCHAR(50)
);

CREATE TABLE fin.settlement_ledger (
    ledger_id      INT IDENTITY PRIMARY KEY,
    source_system  VARCHAR(10),
    external_ref   VARCHAR(30),
    claim_id       INT,
    amount         DECIMAL(10,2),
    txn_date       DATE,
    status         VARCHAR(20),
    recon_status   VARCHAR(20),
    recon_note     VARCHAR(200),
    source_file    VARCHAR(200),
    created_at     DATETIME2 DEFAULT SYSUTCDATETIME(),
    CONSTRAINT uq_ledger UNIQUE (source_system, external_ref)
);

CREATE TABLE fin.file_audit (
    file_name     VARCHAR(200),
    partner       VARCHAR(10),
    rows_loaded   INT,
    status        VARCHAR(20),
    processed_at  DATETIME2 DEFAULT SYSUTCDATETIME()
);




----Check
SELECT s.name AS schema_name, t.name AS table_name
FROM sys.tables t
JOIN sys.schemas s ON t.schema_id = s.schema_id
ORDER BY 1, 2;