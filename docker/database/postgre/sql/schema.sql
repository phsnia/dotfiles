-- Schema + data for testing queries over Tailscale.
-- Run from a client (the CSV is read on the client side by \copy):
--   cd sql && psql -h <server> -p $PG_PORT -U admin -d app -f schema.sql
DROP SCHEMA IF EXISTS lab CASCADE;
CREATE SCHEMA lab;

CREATE TABLE lab.orders (
    id         integer PRIMARY KEY,
    customer   text          NOT NULL,
    country    char(2)       NOT NULL,
    product    text          NOT NULL,
    qty        integer       NOT NULL CHECK (qty > 0),
    unit_price numeric(10,2) NOT NULL,
    status     text          NOT NULL CHECK (status IN ('new', 'paid', 'shipped', 'cancelled')),
    created_at timestamp     NOT NULL
);

\copy lab.orders FROM 'orders.csv' WITH (FORMAT csv, HEADER)

CREATE INDEX orders_customer_idx ON lab.orders (customer);
CREATE INDEX orders_created_at_idx ON lab.orders (created_at);
ANALYZE lab.orders;

SELECT count(*) AS rows_loaded FROM lab.orders;
