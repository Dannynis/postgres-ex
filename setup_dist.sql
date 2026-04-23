-- ============================================================
-- Setup for DISTRIBUTED BY demo
-- ============================================================
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS customers CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS status_lookup CASCADE;
DROP TABLE IF EXISTS orders_skewed CASCADE;

-- DISTRIBUTION KEY CHOICE: order_id
--   High cardinality (1 unique value per row), used in the most
--   frequent JOIN between orders and order_items → keeps those
--   joins fully co-located with zero network motion.
CREATE TABLE orders (
    order_id    INT          NOT NULL,
    customer_id INT          NOT NULL,
    order_date  DATE         NOT NULL,
    status      TEXT         NOT NULL,
    total       NUMERIC(12,2)
) DISTRIBUTED BY (order_id);

-- Same dist key as orders → co-located, joins require no motion
CREATE TABLE order_items (
    item_id    INT          NOT NULL,
    order_id   INT          NOT NULL,  -- matches orders dist key
    product_id INT          NOT NULL,
    qty        INT,
    unit_price NUMERIC(10,2)
) DISTRIBUTED BY (order_id);

-- Different dist key (customer_id) → joining to orders forces Redistribute Motion
CREATE TABLE customers (
    customer_id INT  NOT NULL,
    name        TEXT NOT NULL,
    city        TEXT
) DISTRIBUTED BY (customer_id);

-- Only 5 rows → joining forces Broadcast Motion (cheaper than redistribute)
CREATE TABLE products (
    product_id INT  NOT NULL,
    name       TEXT NOT NULL,
    category   TEXT NOT NULL
) DISTRIBUTED BY (product_id);

-- Only 3 rows → always broadcast when joined
CREATE TABLE status_lookup (
    status TEXT NOT NULL,
    label  TEXT NOT NULL
) DISTRIBUTED BY (status);

-- LOW-CARDINALITY dist key (status = 3 values) → demonstrates data skew
CREATE TABLE orders_skewed (
    order_id    INT          NOT NULL,
    customer_id INT          NOT NULL,
    status      TEXT         NOT NULL,
    total       NUMERIC(12,2)
) DISTRIBUTED BY (status);

-- ---- Data -------------------------------------------------------
INSERT INTO orders
SELECT i,
       (random()*1999+1)::INT,
       DATE '2026-01-01' + (random()*90)::INT,
       CASE (i % 3)
           WHEN 0 THEN 'pending'
           WHEN 1 THEN 'active'
           ELSE        'inactive'
       END,
       (random()*990+10)::NUMERIC(12,2)
FROM generate_series(1, 1000) i;

INSERT INTO order_items
SELECT i,
       (random()*999+1)::INT,
       (random()*4+1)::INT,
       (random()*9+1)::INT,
       (random()*95+5)::NUMERIC(10,2)
FROM generate_series(1, 5000) i;

INSERT INTO customers
SELECT i, 'Customer_' || i, 'City_' || (i % 20 + 1)
FROM generate_series(1, 2000) i;

INSERT INTO products VALUES
    (1, 'Widget A',  'Electronics'),
    (2, 'Widget B',  'Electronics'),
    (3, 'Gadget X',  'Tools'),
    (4, 'Gadget Y',  'Tools'),
    (5, 'Doohickey', 'Misc');

INSERT INTO status_lookup VALUES
    ('active',   'Active Order'),
    ('inactive', 'Inactive Order'),
    ('pending',  'Pending Order');

-- Skewed table: balanced 1/3 split (333 each) from balanced source
INSERT INTO orders_skewed
SELECT order_id, customer_id, status, total FROM orders;

-- Skew it heavily: add 9000 more 'active' rows → ~90% of data is one status value
INSERT INTO orders_skewed
SELECT i,
       (random()*1999+1)::INT,
       'active',
       (random()*990+10)::NUMERIC(12,2)
FROM generate_series(1001, 10000) i;

-- ANALYZE everything EXCEPT orders_skewed (left for the skew demo)
ANALYZE orders;
ANALYZE order_items;
ANALYZE customers;
ANALYZE products;
ANALYZE status_lookup;
