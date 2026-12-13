-- Analytics layer: the only schema MCP Toolbox can read (see 03_roles.sql).
-- The views pre-aggregate AdventureWorks, so the agent's tools return small,
-- business-level result sets instead of raw rows.
--
-- The views run with their owner's privileges. That is how toolbox_reader reads the
-- base tables through them without SELECT on the tables. Do not set security_invoker.
--
-- Safe to run again: CREATE OR REPLACE keeps the grants, but it can only add columns
-- at the end. To rename or drop a column: DROP VIEW, run this file, then 03_roles.sql.
--
-- Data covers orders from 2022-05-30 to 2025-06-29: 2022 and 2025 are partial years.
-- Rejected (status 4) and cancelled (status 6) orders are excluded everywhere.

BEGIN;

CREATE SCHEMA IF NOT EXISTS analytics;
COMMENT ON SCHEMA analytics IS 'Read-only business views for the AI agent tools (MCP Toolbox).';


-- Sales per month, territory and sales channel.
CREATE OR REPLACE VIEW analytics.v_sales_by_territory AS
SELECT
    date_trunc('month', soh.orderdate)::date                         AS order_month,
    extract(year FROM soh.orderdate)::int                            AS order_year,
    st.territoryid                                                   AS territory_id,
    st.name                                                          AS territory_name,
    st.countryregioncode                                             AS country_code,
    st."group"                                                       AS territory_group,
    CASE WHEN soh.onlineorderflag THEN 'online' ELSE 'reseller' END  AS sales_channel,
    count(*)                                                         AS order_count,
    round(sum(soh.subtotal), 2)                                      AS sales_amount,
    round(sum(soh.taxamt), 2)                                        AS tax_amount,
    round(sum(soh.freight), 2)                                       AS freight_amount,
    round(sum(soh.totaldue), 2)                                      AS total_due
FROM sales.salesorderheader AS soh
JOIN sales.salesterritory   AS st ON st.territoryid = soh.territoryid
WHERE soh.status NOT IN (4, 6)
GROUP BY 1, 2, 3, 4, 5, 6, 7;

COMMENT ON VIEW analytics.v_sales_by_territory IS
    'Sales per month, territory and channel (online/reseller). One row per order_month x territory_id x sales_channel.';
COMMENT ON COLUMN analytics.v_sales_by_territory.order_month     IS 'First day of the order month.';
COMMENT ON COLUMN analytics.v_sales_by_territory.territory_group IS 'Region: North America, Europe or Pacific.';
COMMENT ON COLUMN analytics.v_sales_by_territory.sales_amount    IS 'Net sales in USD after discounts, excluding tax and freight.';
COMMENT ON COLUMN analytics.v_sales_by_territory.total_due       IS 'Amount billed in USD: sales + tax + freight.';


-- Product sales per month: units, net sales and discounts.
CREATE OR REPLACE VIEW analytics.v_product_sales AS
SELECT
    date_trunc('month', soh.orderdate)::date                              AS order_month,
    extract(year FROM soh.orderdate)::int                                 AS order_year,
    p.productid                                                           AS product_id,
    p.name                                                                AS product_name,
    p.productnumber                                                       AS product_number,
    pc.name                                                               AS category,
    ps.name                                                               AS subcategory,
    count(DISTINCT sod.salesorderid)                                      AS order_count,
    sum(sod.orderqty)                                                     AS units_sold,
    round(sum(sod.orderqty * sod.unitprice * (1 - sod.unitpricediscount)), 2) AS sales_amount,
    round(sum(sod.orderqty * sod.unitprice * sod.unitpricediscount), 2)       AS discount_amount
FROM sales.salesorderdetail         AS sod
JOIN sales.salesorderheader         AS soh ON soh.salesorderid = sod.salesorderid
JOIN production.product             AS p   ON p.productid = sod.productid
JOIN production.productsubcategory  AS ps  ON ps.productsubcategoryid = p.productsubcategoryid
JOIN production.productcategory     AS pc  ON pc.productcategoryid = ps.productcategoryid
WHERE soh.status NOT IN (4, 6)
GROUP BY 1, 2, 3, 4, 5, 6, 7;

COMMENT ON VIEW analytics.v_product_sales IS
    'Product sales per month. One row per order_month x product_id. Categories: Bikes, Components, Clothing, Accessories.';
COMMENT ON COLUMN analytics.v_product_sales.order_month     IS 'First day of the order month.';
COMMENT ON COLUMN analytics.v_product_sales.order_count     IS 'Orders containing the product. Additive across months, not across products.';
COMMENT ON COLUMN analytics.v_product_sales.sales_amount    IS 'Net sales in USD after discounts.';
COMMENT ON COLUMN analytics.v_product_sales.discount_amount IS 'Discount given in USD (list line value minus sales_amount).';

COMMIT;
