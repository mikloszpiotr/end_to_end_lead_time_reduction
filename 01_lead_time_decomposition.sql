-- ============================================================
-- 01_lead_time_decomposition.sql
-- Lead Time Decomposition by Stage, Supplier, and Category
-- ============================================================
-- Purpose:
--   Break total order-to-delivery lead time into four
--   measurable stages. Identifies where time is lost and
--   which segments drive the most variability.
-- ============================================================

-- ------------------------------------------------------------
-- A. Stage-level summary — overall portfolio
-- ------------------------------------------------------------
SELECT
    COUNT(*)                                         AS total_orders,

    -- Average days per stage
    ROUND(AVG(supplier_lead_time_d), 1)              AS avg_supplier_lt_d,
    ROUND(AVG(inbound_processing_d), 1)              AS avg_inbound_d,
    ROUND(AVG(internal_transit_d),   1)              AS avg_transit_d,
    ROUND(AVG(last_mile_d),          1)              AS avg_last_mile_d,
    ROUND(AVG(total_lead_time_d),    1)              AS avg_total_lt_d,

    -- Stage share of total (%)
    ROUND(AVG(supplier_lead_time_d) / AVG(total_lead_time_d) * 100, 1) AS pct_supplier,
    ROUND(AVG(inbound_processing_d) / AVG(total_lead_time_d) * 100, 1) AS pct_inbound,
    ROUND(AVG(internal_transit_d)   / AVG(total_lead_time_d) * 100, 1) AS pct_transit,
    ROUND(AVG(last_mile_d)          / AVG(total_lead_time_d) * 100, 1) AS pct_last_mile,

    -- SLA performance
    ROUND(100.0 * SUM(CASE WHEN sla_met THEN 1 ELSE 0 END) / COUNT(*), 1) AS sla_attainment_pct

FROM synthetic_orders;


-- ------------------------------------------------------------
-- B. Lead time decomposition by supplier
-- ------------------------------------------------------------
SELECT
    supplier_id,
    supplier_name,
    supplier_tier,
    supplier_region,
    COUNT(*)                                          AS orders,

    ROUND(AVG(supplier_lead_time_d), 1)               AS avg_supplier_lt_d,
    ROUND(AVG(total_lead_time_d),    1)               AS avg_total_lt_d,

    -- Variability: gap between median and 90th percentile signals unreliability
    ROUND(PERCENTILE_CONT(0.5)  WITHIN GROUP (ORDER BY total_lead_time_d), 1) AS p50_total_lt,
    ROUND(PERCENTILE_CONT(0.9)  WITHIN GROUP (ORDER BY total_lead_time_d), 1) AS p90_total_lt,

    ROUND(100.0 * SUM(CASE WHEN sla_met THEN 1 ELSE 0 END) / COUNT(*), 1)    AS sla_attainment_pct,
    ROUND(100.0 * SUM(CASE WHEN delayed THEN 1 ELSE 0 END) / COUNT(*),  1)   AS delay_rate_pct

FROM synthetic_orders
GROUP BY supplier_id, supplier_name, supplier_tier, supplier_region
ORDER BY avg_total_lt_d DESC;


-- ------------------------------------------------------------
-- C. Lead time decomposition by product category
-- ------------------------------------------------------------
SELECT
    product_category,
    COUNT(*)                                           AS orders,
    ROUND(AVG(supplier_lead_time_d), 1)                AS avg_supplier_lt_d,
    ROUND(AVG(total_lead_time_d),    1)                AS avg_total_lt_d,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY total_lead_time_d), 1) AS p50,
    ROUND(PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY total_lead_time_d), 1) AS p90,
    ROUND(100.0 * SUM(CASE WHEN sla_met THEN 1 ELSE 0 END) / COUNT(*), 1)   AS sla_attainment_pct
FROM synthetic_orders
GROUP BY product_category
ORDER BY avg_total_lt_d DESC;


-- ------------------------------------------------------------
-- D. Monthly trend — spot seasonal deterioration
-- ------------------------------------------------------------
SELECT
    DATE_TRUNC('month', order_date::DATE)              AS order_month,
    COUNT(*)                                           AS orders,
    ROUND(AVG(supplier_lead_time_d), 1)                AS avg_supplier_lt_d,
    ROUND(AVG(total_lead_time_d),    1)                AS avg_total_lt_d,
    ROUND(100.0 * SUM(CASE WHEN sla_met   THEN 1 ELSE 0 END) / COUNT(*), 1) AS sla_attainment_pct,
    ROUND(100.0 * SUM(CASE WHEN delayed   THEN 1 ELSE 0 END) / COUNT(*), 1) AS delay_rate_pct,
    ROUND(100.0 * SUM(CASE WHEN peak_season THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_peak_season_orders
FROM synthetic_orders
GROUP BY 1
ORDER BY 1;
