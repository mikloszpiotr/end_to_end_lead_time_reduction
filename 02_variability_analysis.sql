-- ============================================================
-- 02_variability_analysis.sql
-- P50 / P90 Variability Analysis by Segment
-- ============================================================
-- Purpose:
--   Distinguish structural delays (high median) from
--   unreliability (large P50→P90 gap). These require
--   different interventions: renegotiation vs. process control.
-- ============================================================


-- ------------------------------------------------------------
-- A. Percentile distribution — full portfolio
-- ------------------------------------------------------------
SELECT
    ROUND(PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY total_lead_time_d), 1) AS p25,
    ROUND(PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY total_lead_time_d), 1) AS p50,
    ROUND(PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY total_lead_time_d), 1) AS p75,
    ROUND(PERCENTILE_CONT(0.90) WITHIN GROUP (ORDER BY total_lead_time_d), 1) AS p90,
    ROUND(PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY total_lead_time_d), 1) AS p95,

    -- Variability ratio: high ratio = unreliable supplier, not just slow
    ROUND(
        PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY total_lead_time_d) /
        NULLIF(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY total_lead_time_d), 0)
    , 2) AS p90_p50_ratio

FROM synthetic_orders;


-- ------------------------------------------------------------
-- B. Variability by supplier — rank by unreliability
-- ------------------------------------------------------------
SELECT
    supplier_id,
    supplier_name,
    supplier_tier,
    COUNT(*) AS orders,

    ROUND(PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY supplier_lead_time_d), 1) AS p50_supplier_lt,
    ROUND(PERCENTILE_CONT(0.90) WITHIN GROUP (ORDER BY supplier_lead_time_d), 1) AS p90_supplier_lt,

    -- P90-P50 gap in days: the "unreliability premium"
    ROUND(
        PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY supplier_lead_time_d) -
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY supplier_lead_time_d)
    , 1) AS unreliability_premium_d,

    -- Safety stock implication: higher variability → more buffer needed
    -- Simplified proxy using normal approximation: z * sigma
    -- (z=1.645 for 95% service level)
    ROUND(1.645 * STDDEV(supplier_lead_time_d), 1) AS safety_stock_buffer_proxy_d

FROM synthetic_orders
GROUP BY supplier_id, supplier_name, supplier_tier
ORDER BY unreliability_premium_d DESC;


-- ------------------------------------------------------------
-- C. Variability by incoterms — does trade term affect reliability?
-- ------------------------------------------------------------
SELECT
    incoterms,
    COUNT(*) AS orders,
    ROUND(AVG(supplier_lead_time_d), 1)                                         AS avg_supplier_lt,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY supplier_lead_time_d), 1) AS p50,
    ROUND(PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY supplier_lead_time_d), 1) AS p90,
    ROUND(STDDEV(supplier_lead_time_d), 1)                                      AS std_dev,
    ROUND(100.0 * SUM(CASE WHEN delayed THEN 1 ELSE 0 END) / COUNT(*), 1)      AS delay_rate_pct
FROM synthetic_orders
GROUP BY incoterms
ORDER BY p90 DESC;


-- ------------------------------------------------------------
-- D. Combined risk matrix — supplier tier x peak season
--    Reveals where variability compounds
-- ------------------------------------------------------------
SELECT
    supplier_tier,
    peak_season,
    COUNT(*)                                                                     AS orders,
    ROUND(AVG(total_lead_time_d), 1)                                             AS avg_total_lt,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY total_lead_time_d), 1)    AS p50,
    ROUND(PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY total_lead_time_d), 1)    AS p90,
    ROUND(100.0 * SUM(CASE WHEN sla_met  THEN 1 ELSE 0 END) / COUNT(*), 1)     AS sla_attainment_pct,
    ROUND(100.0 * SUM(CASE WHEN delayed  THEN 1 ELSE 0 END) / COUNT(*), 1)     AS delay_rate_pct
FROM synthetic_orders
GROUP BY supplier_tier, peak_season
ORDER BY supplier_tier, peak_season;
