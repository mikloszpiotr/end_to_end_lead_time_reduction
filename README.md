# End-to-End Lead Time Reduction
### Supply Chain Analytics | Strategic Optimization

---

## The Business Problem

In complex, multi-tier supply chains, lead time is rarely a single number — it's a distribution hidden inside dozens of process handoffs, supplier dependencies, and demand variability patterns. When operations leadership flagged a growing gap between committed and actual delivery performance, the question wasn't *how long* things were taking. It was *where* time was disappearing, and *why*.

This project defines, measures, and attacks lead time at each stage of the order-to-delivery cycle — turning a lagging performance metric into an actionable diagnostic framework.

---

## Approach

Rather than treating lead time as a monolithic KPI, the analysis disaggregates it into four controllable components:

| Stage | Definition |
|---|---|
| **Supplier Lead Time** | Order placement → goods receipt at DC |
| **Inbound Processing** | Goods receipt → available in WMS |
| **Internal Transit** | DC dispatch → regional hub arrival |
| **Last-Mile Delivery** | Hub departure → confirmed delivery |

Each stage is benchmarked against contractual SLAs, modelled for variability (P50 vs P90), and segmented by supplier, product category, and region to isolate where the biggest opportunities lie.

---

## Key Outputs

- **Lead Time Decomposition Model** — SQL-based stage-level breakdown across 12 months of order history
- **Variability Analysis** — percentile distributions per supplier and category to distinguish structural vs. noise-driven delays
- **Root Cause Segmentation** — flags delay patterns by supplier tier, incoterms, and seasonality
- **Business Case Summary** — quantified impact of reducing P90 lead times on safety stock requirements and working capital

---

## Impact

> Reducing P90 supplier lead time by 20% across top-10 SKUs by volume translates to a ~15% reduction in required safety stock for those items — freeing working capital without increasing stockout risk.

This finding reframed the conversation from *"we need more buffer stock"* to *"we need more reliable suppliers"* — shifting the solution from a finance problem to a procurement strategy problem.

---

## Repository Structure

```
lead-time-reduction/
├── data/
│   └── synthetic_orders.csv          # Synthetic order-to-delivery dataset (1,000 orders)
├── sql/
│   ├── 01_lead_time_decomposition.sql # Stage-level lead time calculation
│   ├── 02_variability_analysis.sql    # P50/P90 distributions by segment
│   └── 03_root_cause_flags.sql        # Delay pattern identification
├── analysis/
│   └── lead_time_analysis.py          # Python EDA and visualisations
├── dashboard/
│   └── README.md                      # Tableau dashboard description + embed
└── docs/
    └── business_case.md               # Executive summary — the "so what"
```

---

## Tools

SQL (PostgreSQL-compatible) · Python (pandas, matplotlib, seaborn) · Tableau

---

## About

Part of the [Supply Chain Optimization Hub](https://mikloszpiotr.github.io) — a portfolio of analytics work translating supply chain complexity into strategic business decisions.
