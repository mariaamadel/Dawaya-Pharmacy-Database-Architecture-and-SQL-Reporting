-- ============================================================================
-- schema.sql - Dawaya Pharmacy normalized schema (Third Normal Form)
-- Target: PostgreSQL 14+ (local install, run with psql)
--
-- Decomposed from the single flat spreadsheet (flat_sales_export.csv, 573 rows)
-- into seven tables: branches, pharmacists, categories, products, customers,
-- sales and sale_items. Every entity from the brief is present, every table
-- has a declared primary key, and every relationship is enforced by a foreign
-- key - which is exactly what the spreadsheet could not do.
-- ============================================================================

DROP TABLE IF EXISTS sale_items;
DROP TABLE IF EXISTS sales;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS pharmacists;
DROP TABLE IF EXISTS branches;

-- ---------------------------------------------------------------------------
-- 1. Branches - one row per branch.
-- ---------------------------------------------------------------------------
CREATE TABLE branches (
    branch_id      VARCHAR(10)  PRIMARY KEY,
    branch_name    VARCHAR(80)  NOT NULL UNIQUE,
    branch_address VARCHAR(160) NOT NULL
);

-- ---------------------------------------------------------------------------
-- 2. Pharmacists - one row per pharmacist, attached to the branch they work in.
-- ---------------------------------------------------------------------------
CREATE TABLE pharmacists (
    pharmacist_id   VARCHAR(10) PRIMARY KEY,
    pharmacist_name VARCHAR(80) NOT NULL,
    branch_id       VARCHAR(10) NOT NULL,
    CONSTRAINT fk_pharmacists_branch
        FOREIGN KEY (branch_id) REFERENCES branches (branch_id)
);

-- ---------------------------------------------------------------------------
-- 3. Categories - one row per product category.
-- ---------------------------------------------------------------------------
CREATE TABLE categories (
    category_id   SERIAL      PRIMARY KEY,
    category_name VARCHAR(60) NOT NULL UNIQUE
);

-- ---------------------------------------------------------------------------
-- 4. Products - one row per SKU. The category is referenced, not repeated, and
--    the current list price is stored once so a price change is a single-row
--    update instead of thousands of edited spreadsheet rows.
-- ---------------------------------------------------------------------------
CREATE TABLE products (
    product_id         VARCHAR(20)   PRIMARY KEY,
    product_name       VARCHAR(120)  NOT NULL,
    category_id        INTEGER       NOT NULL,
    current_unit_price NUMERIC(10, 2) NOT NULL CHECK (current_unit_price >= 0),
    CONSTRAINT fk_products_category
        FOREIGN KEY (category_id) REFERENCES categories (category_id)
);

-- ---------------------------------------------------------------------------
-- 5. Customers - loyalty customers only. A guest checkout has no row here,
--    which is why sales.customer_id is nullable.
-- ---------------------------------------------------------------------------
CREATE TABLE customers (
    customer_id    VARCHAR(20) PRIMARY KEY,
    customer_name  VARCHAR(120) NOT NULL,
    customer_phone VARCHAR(20)
);

-- ---------------------------------------------------------------------------
-- 6. Sales - one row per checkout (not per product), keyed by transaction.
-- ---------------------------------------------------------------------------
CREATE TABLE sales (
    transaction_id   VARCHAR(20)  PRIMARY KEY,
    transaction_date TIMESTAMP    NOT NULL,
    branch_id        VARCHAR(10)  NOT NULL,
    pharmacist_id    VARCHAR(10)  NOT NULL,
    customer_id      VARCHAR(20),                 -- NULL = guest checkout
    payment_method   VARCHAR(20)  NOT NULL
        CHECK (payment_method IN ('Cash', 'Card', 'InstaPay')),
    CONSTRAINT fk_sales_branch
        FOREIGN KEY (branch_id) REFERENCES branches (branch_id),
    CONSTRAINT fk_sales_pharmacist
        FOREIGN KEY (pharmacist_id) REFERENCES pharmacists (pharmacist_id),
    CONSTRAINT fk_sales_customer
        FOREIGN KEY (customer_id) REFERENCES customers (customer_id)
);

-- ---------------------------------------------------------------------------
-- 7. Sale items - one row per product on a sale. This is the only table whose
--    attributes depend on the whole key (the sale and the product together),
--    which is what puts the design in Second Normal Form.
-- ---------------------------------------------------------------------------
CREATE TABLE sale_items (
    sale_item_id  SERIAL        PRIMARY KEY,
    transaction_id VARCHAR(20)  NOT NULL,
    product_id     VARCHAR(20)  NOT NULL,
    quantity_sold  INTEGER      NOT NULL CHECK (quantity_sold > 0),
    unit_price     NUMERIC(10, 2) NOT NULL CHECK (unit_price >= 0),
    line_total     NUMERIC(10, 2) NOT NULL CHECK (line_total >= 0),
    CONSTRAINT fk_items_sale
        FOREIGN KEY (transaction_id) REFERENCES sales (transaction_id),
    CONSTRAINT fk_items_product
        FOREIGN KEY (product_id) REFERENCES products (product_id)
);

-- ---------------------------------------------------------------------------
-- Indexes for the join paths the ten business questions use.
-- ---------------------------------------------------------------------------
CREATE INDEX idx_sales_branch      ON sales (branch_id);
CREATE INDEX idx_sales_pharmacist  ON sales (pharmacist_id);
CREATE INDEX idx_sales_customer    ON sales (customer_id);
CREATE INDEX idx_sales_date        ON sales (transaction_date);
CREATE INDEX idx_items_transaction ON sale_items (transaction_id);
CREATE INDEX idx_items_product     ON sale_items (product_id);
