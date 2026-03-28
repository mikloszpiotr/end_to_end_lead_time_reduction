-- ============================================================
-- 03_root_cause_flags.sql
-- Delay Root Cause Segmentation & Prioritisation
-- ============================================================
-- Purpose:
--   Classify orders into delay buckets, identify the most
--   impactful root cause segments, and produce a ranked
--   opportunity list for targeted intervention.
-- ============================================================


-- ------------------------------------------------------------
-- A. Classify every order into a delay severity bucket
-- ------------------------------------------------------------
WITH order_classified AS (
    SELECT
        *,
        total_lead_time_d - sla_days AS sla_variance_d,

        CASE
            WHEN total_lead_time_d <= sla_days                          THEN 'On Time'
            WHEN total_lead_time_d <= sla_days * 1.10                   THEN 'Minor Delay (<10%)'
            WHEN total_lead_time_d <= sla_days * 1.25                   THEN 'Moderate Delay (10–25%)'
            ELSE                                                              'Severe Delay (>25%)'
        END AS delay_bucket,

        -- Primary root cause flag (simplified single-cause attribution)
        CASE
            WHEN supplier_lead_time_d > sla_days * 0.80
                 AND supplier_lead_time_d = (
                     supplier_lead_time_d +
                     GREATEST(inbound_processing_d, internal_transit_d, last_mile_d)
                 )                                                       THEN 'Supplier Lead Time'
            WHEN inbound_processing_d >= 4                              THEN 'Inbound Processing'
            WHEN internal_transit_d   >= 5                              THEN 'Internal Transit'
            WHEN last_mile_d          >= 4                              THEN 'Last Mile'
            ELSE                                                              'Compounded / Multi-Stage'
        END AS primary_root_cause

    FROM synthetic_orders
)

-- ------------------------------------------------------------
-- B. Summary: delay bucket distribution
-- ------------------------------------------------------------
SELECT
    delay_bucket,
    COUNT(*)                                                             AS orders,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)                  AS pct_of_total,
    ROUND(AVG(sla_variance_d), 1)                                        AS avg_days_over_sla,
    ROUND(AVG(total_lead_time_d), 1)                                     AS avg_total_lt
FROM order_classified
GROUP BY delay_bucket
ORDER BY avg_days_over_sla;


-- ------------------------------------------------------------
-- C. Root cause frequency among delayed orders only
-- ------------------------------------------------------------
SELECT
    primary_root_cause,
    COUNT(*)                                                             AS delayed_orders,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)                  AS pct_of_delayed,
    ROUND(AVG(sla_variance_d), 1)                                        AS avg_days_over_sla,
    ROUND(AVG(total_lead_time_d), 1)                                     AS avg_total_lt
FROM order_classified
WHERE delay_bucket != 'On Time'
GROUP BY primary_root_cause
ORDER BY delayed_orders DESC;


-- ------------------------------------------------------------
-- D. Ranked opportunity table
--    Which supplier + category combos drive the most delay?
--    Prioritise by: volume × avg days over SLA
-- ------------------------------------------------------------
SELECT
    supplier_name,
    supplier_tier,
    product_category,
    COUNT(*)                                                              AS orders,
    SUM(CASE WHEN NOT sla_met THEN 1 ELSE 0 END)                         AS delayed_orders,
    ROUND(100.0 * SUM(CASE WHEN NOT sla_met THEN 1 ELSE 0 END)
          / COUNT(*), 1)                                                  AS delay_rate_pct,
    ROUND(AVG(CASE WHEN NOT sla_met THEN sla_variance_d END), 1)         AS avg_days_over_sla,

    -- Impact score: delayed orders × avg days over SLA
    -- Higher = bigger opportunity for intervention
    ROUND(
        SUM(CASE WHEN NOT sla_met THEN 1 ELSE 0 END) *
        AVG(CASE WHEN NOT sla_met THEN sla_variance_d END)
    , 0)                                                                  AS impact_score

FROM order_classified
GROUP BY supplier_name, supplier_tier, product_category
HAVING SUM(CASE WHEN NOT sla_met THEN 1 ELSE 0 END) > 0
ORDER BY impact_score DESC
LIMIT 20;
