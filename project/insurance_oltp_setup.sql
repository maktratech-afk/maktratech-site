-- ============================================================
-- Insurance OLTP schema + sample data generator
-- Run this AFTER connecting to the 'insurance_oltp' database
-- ============================================================

-- 1. AGENTS (20 agents)
CREATE TABLE agents (
    agent_id     SERIAL PRIMARY KEY,
    agent_name   VARCHAR(100),
    region       VARCHAR(50),
    hire_date    DATE
);

INSERT INTO agents (agent_name, region, hire_date)
SELECT
    (ARRAY['James Miller','Sarah Chen','Robert Davis','Emily Wilson','Michael Brown',
           'Linda Garcia','David Martinez','Jennifer Lee','William Clark','Jessica Lewis',
           'Daniel Walker','Ashley Hall','Christopher Young','Amanda King','Matthew Wright',
           'Elizabeth Scott','Joshua Green','Megan Adams','Andrew Baker','Nicole Nelson'])[s],
    (ARRAY['Northeast','Southeast','Midwest','Southwest','West'])[1 + floor(random()*5)::int],
    CURRENT_DATE - (floor(random()*3650)::int || ' days')::interval
FROM generate_series(1,20) AS s;

-- 2. CUSTOMERS (120 customers)
CREATE TABLE customers (
    customer_id   SERIAL PRIMARY KEY,
    first_name    VARCHAR(50),
    last_name     VARCHAR(50),
    date_of_birth DATE,
    city          VARCHAR(50),
    state         VARCHAR(2),
    phone         VARCHAR(20),
    email         VARCHAR(100)
);

INSERT INTO customers (first_name, last_name, date_of_birth, city, state, phone, email)
SELECT
    fn.name,
    ln.name,
    CURRENT_DATE - (floor(random()*18250 + 6570)::int || ' days')::interval, -- age 18-68
    c.city, c.state,
    '(' || (200 + floor(random()*799)::int) || ') ' || (100 + floor(random()*899)::int) || '-' || (1000 + floor(random()*8999)::int),
    lower(fn.name || '.' || ln.name || s || '@example.com')
FROM generate_series(1,120) AS s
CROSS JOIN LATERAL (SELECT (ARRAY['James','Mary','John','Patricia','Robert','Jennifer','Michael','Linda',
    'William','Elizabeth','David','Barbara','Richard','Susan','Joseph','Jessica','Thomas','Sarah',
    'Charles','Karen','Christopher','Nancy','Daniel','Lisa','Matthew','Betty','Anthony','Margaret',
    'Mark','Sandra'])[1 + floor(random()*30)::int] AS name) fn
CROSS JOIN LATERAL (SELECT (ARRAY['Smith','Johnson','Williams','Brown','Jones','Garcia','Miller','Davis',
    'Rodriguez','Martinez','Hernandez','Lopez','Wilson','Anderson','Thomas','Taylor','Moore','Jackson',
    'Martin','Lee','Perez','Thompson','White','Harris','Sanchez','Clark','Ramirez','Lewis','Robinson',
    'Walker'])[1 + floor(random()*30)::int] AS name) ln
CROSS JOIN LATERAL (SELECT * FROM (VALUES
    ('Houston','TX'),('Dallas','TX'),('Austin','TX'),('Phoenix','AZ'),('Denver','CO'),
    ('Atlanta','GA'),('Miami','FL'),('Chicago','IL'),('Columbus','OH'),('Charlotte','NC')
) AS cities(city, state) ORDER BY random() LIMIT 1) c;

-- 3. POLICIES (150 policies, each linked to a customer + agent)
CREATE TABLE policies (
    policy_id       SERIAL PRIMARY KEY,
    customer_id     INT REFERENCES customers(customer_id),
    agent_id        INT REFERENCES agents(agent_id),
    policy_type     VARCHAR(20),
    premium_amount  NUMERIC(10,2),
    start_date      DATE,
    end_date        DATE
);

INSERT INTO policies (customer_id, agent_id, policy_type, premium_amount, start_date, end_date)
SELECT
    1 + floor(random()*120)::int,
    1 + floor(random()*20)::int,
    (ARRAY['Auto','Home','Life','Health','Renters'])[1 + floor(random()*5)::int],
    round((150 + random()*1350)::numeric, 2),
    d.start_date,
    d.start_date + interval '1 year'
FROM generate_series(1,150) AS s
CROSS JOIN LATERAL (SELECT CURRENT_DATE - (floor(random()*1460)::int || ' days')::interval AS start_date) d;

-- 4. CLAIMS (200 claims, each linked to a policy)
CREATE TABLE claims (
    claim_id      SERIAL PRIMARY KEY,
    policy_id     INT REFERENCES policies(policy_id),
    claim_date    DATE,
    claim_amount  NUMERIC(10,2),
    claim_status  VARCHAR(20),
    claim_type    VARCHAR(50)
);

INSERT INTO claims (policy_id, claim_date, claim_amount, claim_status, claim_type)
SELECT
    1 + floor(random()*150)::int,
    CURRENT_DATE - (floor(random()*730)::int || ' days')::interval,
    round((300 + random()*14700)::numeric, 2),
    (ARRAY['Submitted','Under Review','Approved','Rejected','Paid'])[1 + floor(random()*5)::int],
    (ARRAY['Collision','Fire Damage','Theft','Water Damage','Medical','Liability'])[1 + floor(random()*6)::int]
FROM generate_series(1,200) AS s;

-- 5. PAYMENTS (180 payments, each linked to a claim)
CREATE TABLE payments (
    payment_id      SERIAL PRIMARY KEY,
    claim_id        INT REFERENCES claims(claim_id),
    payment_date    DATE,
    payment_amount  NUMERIC(10,2),
    payment_method  VARCHAR(30)
);

INSERT INTO payments (claim_id, payment_date, payment_amount, payment_method)
SELECT
    1 + floor(random()*200)::int,
    CURRENT_DATE - (floor(random()*365)::int || ' days')::interval,
    round((200 + random()*9800)::numeric, 2),
    (ARRAY['Direct Deposit','Check','Wire Transfer'])[1 + floor(random()*3)::int]
FROM generate_series(1,180) AS s;

-- ============================================================
-- Quick check: row counts per table
-- ============================================================
SELECT 'agents' AS table_name, COUNT(*) FROM agents
UNION ALL SELECT 'customers', COUNT(*) FROM customers
UNION ALL SELECT 'policies', COUNT(*) FROM policies
UNION ALL SELECT 'claims', COUNT(*) FROM claims
UNION ALL SELECT 'payments', COUNT(*) FROM payments;
