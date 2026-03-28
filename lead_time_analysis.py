"""
lead_time_analysis.py
=====================
Exploratory analysis and visualisation for the Lead Time Reduction project.

Produces four charts:
  1. Stage composition — stacked bar by supplier
  2. P50 vs P90 variability by supplier (with unreliability premium)
  3. Monthly SLA attainment trend
  4. Delay root cause distribution (Pareto-style)

Run:
    pip install pandas matplotlib seaborn
    python analysis/lead_time_analysis.py
"""

import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import matplotlib.patches as mpatches
import seaborn as sns
from pathlib import Path

# ── Config ────────────────────────────────────────────────────────────────────
DATA_PATH   = Path(__file__).parent.parent / "data" / "synthetic_orders.csv"
OUTPUT_DIR  = Path(__file__).parent.parent / "dashboard"
OUTPUT_DIR.mkdir(exist_ok=True)

# Palette aligned with portfolio (navy / gold / muted tones)
NAVY   = "#1B2A4A"
GOLD   = "#C9A84C"
TEAL   = "#3A7D7B"
ROSE   = "#C06B6B"
SLATE  = "#6B7A8D"
CREAM  = "#F5F0E8"

plt.rcParams.update({
    "font.family":    "serif",
    "axes.facecolor": CREAM,
    "figure.facecolor": "white",
    "axes.spines.top":    False,
    "axes.spines.right":  False,
    "axes.labelcolor": NAVY,
    "xtick.color":     NAVY,
    "ytick.color":     NAVY,
})

# ── Load data ─────────────────────────────────────────────────────────────────
df = pd.read_csv(DATA_PATH, parse_dates=["order_date"])
print(f"Loaded {len(df):,} orders | columns: {list(df.columns)}\n")

# ── 1. Stage Composition by Supplier ─────────────────────────────────────────
stages = ["supplier_lead_time_d", "inbound_processing_d",
          "internal_transit_d",   "last_mile_d"]
stage_labels = ["Supplier LT", "Inbound Processing", "Internal Transit", "Last Mile"]
stage_colors = [NAVY, GOLD, TEAL, ROSE]

agg = df.groupby("supplier_name")[stages].mean().sort_values("supplier_lead_time_d", ascending=False)

fig, ax = plt.subplots(figsize=(11, 5))
bottoms = np.zeros(len(agg))
for col, label, color in zip(stages, stage_labels, stage_colors):
    ax.barh(agg.index, agg[col], left=bottoms, color=color, label=label, height=0.6)
    bottoms += agg[col].values

ax.set_xlabel("Average Lead Time (days)", color=NAVY, fontsize=11)
ax.set_title("Lead Time Stage Composition by Supplier", fontsize=14, fontweight="bold", color=NAVY, pad=14)
ax.legend(loc="lower right", framealpha=0.6, fontsize=9)
ax.tick_params(axis="y", labelsize=9)
plt.tight_layout()
plt.savefig(OUTPUT_DIR / "01_stage_composition.png", dpi=150, bbox_inches="tight")
plt.close()
print("Saved 01_stage_composition.png")

# ── 2. P50 vs P90 Variability by Supplier ────────────────────────────────────
var = df.groupby("supplier_name")["supplier_lead_time_d"].agg(
    p50=lambda x: x.quantile(0.5),
    p90=lambda x: x.quantile(0.9),
).reset_index().sort_values("p90", ascending=True)
var["premium"] = var["p90"] - var["p50"]

fig, ax = plt.subplots(figsize=(9, 4))
ax.barh(var["supplier_name"], var["p50"],    color=NAVY,  height=0.5, label="P50 (median)")
ax.barh(var["supplier_name"], var["premium"], left=var["p50"], color=GOLD, height=0.5, label="P50→P90 gap (unreliability premium)", alpha=0.85)
ax.set_xlabel("Supplier Lead Time (days)", color=NAVY, fontsize=11)
ax.set_title("Supplier Lead Time — Median vs 90th Percentile", fontsize=13, fontweight="bold", color=NAVY, pad=12)
ax.legend(fontsize=9, framealpha=0.6)
plt.tight_layout()
plt.savefig(OUTPUT_DIR / "02_variability_p50_p90.png", dpi=150, bbox_inches="tight")
plt.close()
print("Saved 02_variability_p50_p90.png")

# ── 3. Monthly SLA Attainment Trend ──────────────────────────────────────────
monthly = (
    df.assign(month=df["order_date"].dt.to_period("M"))
      .groupby("month")
      .agg(sla_attainment=("sla_met", "mean"), orders=("order_id", "count"))
      .reset_index()
)
monthly["month_dt"] = monthly["month"].dt.to_timestamp()
monthly["sla_pct"]  = monthly["sla_attainment"] * 100

fig, ax = plt.subplots(figsize=(12, 4))
ax.fill_between(monthly["month_dt"], monthly["sla_pct"], alpha=0.15, color=NAVY)
ax.plot(monthly["month_dt"], monthly["sla_pct"], color=NAVY, linewidth=2.2, marker="o", markersize=5)
ax.axhline(80, color=GOLD, linestyle="--", linewidth=1.4, label="80% target")
ax.set_ylim(50, 100)
ax.set_ylabel("SLA Attainment (%)", color=NAVY, fontsize=11)
ax.set_title("Monthly SLA Attainment — Order-to-Delivery", fontsize=13, fontweight="bold", color=NAVY, pad=12)
ax.legend(fontsize=9)
ax.tick_params(axis="x", labelsize=8)
plt.tight_layout()
plt.savefig(OUTPUT_DIR / "03_monthly_sla_trend.png", dpi=150, bbox_inches="tight")
plt.close()
print("Saved 03_monthly_sla_trend.png")

# ── 4. Delay Root Cause Pareto ────────────────────────────────────────────────
def root_cause(row):
    stages_d = {
        "Supplier Lead Time":    row["supplier_lead_time_d"],
        "Inbound Processing":    row["inbound_processing_d"],
        "Internal Transit":      row["internal_transit_d"],
        "Last Mile":             row["last_mile_d"],
    }
    return max(stages_d, key=stages_d.get)

delayed = df[~df["sla_met"]].copy()
delayed["root_cause"] = delayed.apply(root_cause, axis=1)
rc = delayed["root_cause"].value_counts().reset_index()
rc.columns = ["cause", "count"]
rc["pct_cum"] = rc["count"].cumsum() / rc["count"].sum() * 100

fig, ax1 = plt.subplots(figsize=(9, 4))
ax2 = ax1.twinx()
colors = [NAVY, GOLD, TEAL, ROSE]
ax1.bar(rc["cause"], rc["count"], color=colors[:len(rc)], width=0.55)
ax2.plot(rc["cause"], rc["pct_cum"], color=SLATE, marker="D", linewidth=1.8, markersize=6, label="Cumulative %")
ax2.yaxis.set_major_formatter(plt.FuncFormatter(lambda y, _: f"{y:.0f}%"))
ax2.set_ylim(0, 115)
ax1.set_ylabel("Delayed Orders", color=NAVY, fontsize=11)
ax2.set_ylabel("Cumulative Share", color=SLATE, fontsize=11)
ax1.set_title("Delay Root Cause Distribution (Pareto)", fontsize=13, fontweight="bold", color=NAVY, pad=12)
ax2.legend(fontsize=9, loc="lower right")
plt.tight_layout()
plt.savefig(OUTPUT_DIR / "04_root_cause_pareto.png", dpi=150, bbox_inches="tight")
plt.close()
print("Saved 04_root_cause_pareto.png")

print("\nAll charts saved to /dashboard/")
