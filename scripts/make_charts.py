"""Draw the charts in charts/ from the CSV files in results/.

Usage (after run_queries.py):
    python scripts/make_charts.py

Needs matplotlib:  pip install matplotlib
"""
import csv
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "results"
OUT = ROOT / "charts"
OUT.mkdir(exist_ok=True)

BLUE, ORANGE = "#257de0", "#f47230"
TEXT, MUTED, GRID = "#191919", "#666666", "#e6e6e6"

plt.rcParams.update({
    "font.family": "DejaVu Sans", "font.size": 10,
    "axes.edgecolor": GRID, "axes.labelcolor": MUTED,
    "xtick.color": MUTED, "ytick.color": MUTED,
    "axes.spines.top": False, "axes.spines.right": False,
    "axes.grid": True, "grid.color": GRID, "grid.linewidth": 0.8,
    "axes.axisbelow": True, "figure.dpi": 150,
})


def read(name):
    with open(RES / f"{name}.csv") as f:
        return list(csv.DictReader(f))


def title(ax, main, sub):
    ax.set_title(main, loc="left", fontsize=12, fontweight="bold", color=TEXT, pad=22)
    ax.text(0, 1.02, sub, transform=ax.transAxes, fontsize=9, color=MUTED)


# 1. Monthly revenue and late-delivery share (two panels, one x axis)
sales = read("monthly_sales")
late = read("late_delivery_trend")
months = [r["month"] for r in sales]
fig, (a1, a2) = plt.subplots(2, 1, figsize=(9, 6), sharex=True,
                             gridspec_kw={"height_ratios": [3, 2]})
a1.plot(months, [float(r["revenue_brl"]) / 1e6 for r in sales], color=BLUE, lw=2,
        marker="o", ms=4)
a1.set_ylabel("Revenue (BRL millions)")
a1.set_ylim(0)
nov = months.index("2017-11")
a1.annotate("Nov 2017 (Black Friday month)", (nov, float(sales[nov]["revenue_brl"]) / 1e6),
            xytext=(-175, -40), textcoords="offset points", color=TEXT, fontsize=9,
            arrowprops=dict(arrowstyle="-", color=MUTED, lw=0.8))
title(a1, "Revenue grew fast, and late deliveries spiked in busy months",
      "Delivered orders by month of purchase, Jan 2017 - Aug 2018")
a2.bar([r["month"] for r in late], [float(r["pct_late"]) for r in late], color=BLUE, width=0.7)
a2.set_ylabel("% delivered late")
for i, r in enumerate(late):
    if float(r["pct_late"]) >= 14:
        a2.text(i, float(r["pct_late"]) + 0.5, f'{float(r["pct_late"]):.0f}%', ha="center",
                fontsize=8, color=TEXT)
a2.tick_params(axis="x", rotation=60, labelsize=8)
fig.tight_layout()
fig.savefig(OUT / "1_revenue_and_late_deliveries.png")
plt.close(fig)

# 2. Review score by how late the delivery was
bands = read("review_by_days_late")
labels = [r["delivery_band"].split(". ", 1)[1] for r in bands]
vals = [float(r["pct_1_or_2_star"]) for r in bands]
fig, ax = plt.subplots(figsize=(8, 4.2))
ax.bar(labels, vals, color=BLUE, width=0.6)
for i, v in enumerate(vals):
    ax.text(i, v + 1.5, f"{v:.0f}%", ha="center", fontsize=9, color=TEXT)
ax.set_ylabel("% of orders rated 1 or 2 stars")
ax.set_ylim(0, 90)
title(ax, "Once an order is 4+ days late, most reviews turn negative",
      "Delivered orders by actual vs promised delivery date")
fig.tight_layout()
fig.savefig(OUT / "2_bad_reviews_by_days_late.png")
plt.close(fig)

# 3. Top 15 categories by item revenue
cats = read("category_revenue")[:15][::-1]
fig, ax = plt.subplots(figsize=(8, 5.2))
ax.barh([c["category"].replace("_", " ") for c in cats],
        [float(c["revenue_brl"]) / 1e6 for c in cats], color=BLUE, height=0.65)
for i, c in enumerate(cats):
    ax.text(float(c["revenue_brl"]) / 1e6 + 0.01, i, f'{float(c["pct_of_revenue"]):.1f}%',
            va="center", fontsize=8, color=TEXT)
ax.set_xlabel("Item revenue (BRL millions); label = share of all item revenue")
ax.grid(axis="y", visible=False)
title(ax, "18 of 74 categories make up 80% of item revenue",
      "Top 15 categories, delivered orders")
fig.tight_layout()
fig.savefig(OUT / "3_top_categories.png")
plt.close(fig)

# 4. RFM segments: share of customers vs share of revenue
seg = read("rfm_segments")[::-1]
names = [s["segment"].split(". ", 1)[1] for s in seg]
y = range(len(seg))
fig, ax = plt.subplots(figsize=(8, 4.6))
ax.barh([i + 0.19 for i in y], [float(s["pct_customers"]) for s in seg], height=0.36,
        color=BLUE, label="% of customers")
ax.barh([i - 0.19 for i in y], [float(s["pct_revenue"]) for s in seg], height=0.36,
        color=ORANGE, label="% of revenue")
for i, s in enumerate(seg):
    ax.text(float(s["pct_customers"]) + 0.5, i + 0.19, f'{float(s["pct_customers"]):.0f}%',
            va="center", fontsize=8, color=TEXT)
    ax.text(float(s["pct_revenue"]) + 0.5, i - 0.19, f'{float(s["pct_revenue"]):.0f}%',
            va="center", fontsize=8, color=TEXT)
ax.set_yticks(list(y))
ax.set_yticklabels(names)
ax.grid(axis="y", visible=False)
ax.legend(loc="upper right", frameon=False)
title(ax, "Lapsed big spenders hold the most revenue",
      "Customers grouped by recency, frequency and spend (RFM)")
fig.tight_layout()
fig.savefig(OUT / "4_rfm_segments.png")
plt.close(fig)

print("Charts saved to", OUT)
