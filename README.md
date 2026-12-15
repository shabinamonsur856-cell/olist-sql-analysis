# Olist E-commerce: What Drives Customer Satisfaction and Repeat Purchases?

A SQL analysis of ~100,000 real online orders from Olist, a Brazilian e-commerce marketplace (2016–2018).

**Author:** Sak Shabina Monsur | **Tools:** SQL (SQLite), Python (to load data and draw charts)

---

## The business question

An online marketplace grew fast. Was that growth healthy? I looked at four questions a commercial team would ask:

1. How fast are sales growing, and when?
2. Which product categories drive revenue?
3. Do customers come back, and who is worth winning back?
4. Does delivery performance affect customer reviews?

## Key findings

**1. Late deliveries are the biggest threat to customer satisfaction.**
Only 8.1% of delivered orders arrived after the promised date. But those late orders averaged a review score of **2.55 out of 5**, against **4.28** for on-time orders. **54.6%** of late orders got a 1 or 2 star review, compared with 9.5% of on-time orders, almost 6 times as many. Once an order is 4 or more days late, most reviews (62%+) are negative.

![Bad reviews by days late](charts/2_bad_reviews_by_days_late.png)

**2. Late deliveries spike in busy months.**
In most months 3–8% of orders arrived late. That rose to **14.3%** in November 2017 (the Black Friday month), **16.0%** in February 2018 and **21.4%** in March 2018. Revenue grew **143%** year on year (Jan–Aug 2017 vs Jan–Aug 2018), and the late-delivery rate rose during the busiest periods.

![Revenue and late deliveries](charts/1_revenue_and_late_deliveries.png)

**3. Some regions wait three times as long.**
São Paulo (42% of orders) averaged **8.8 days** to delivery with 5.9% late. Alagoas averaged **24.5 days** with **23.9%** late, and several other north-eastern states were above 15% late. Rio de Janeiro, the second-largest market (12.8% of orders), had **13.5%** late.

**4. Almost nobody comes back.**
Only **3.0%** of 93,358 customers placed a second delivered order. Repeat customers spent **1.9 times as much** (BRL 308.53 vs BRL 160.73). Of those "second orders", 30.5% were placed on the same day as the first, so they are likely split baskets, and true return visits are even rarer. Fewer than 3.2% of any quarterly group of new customers returned within 180 days.

**5. Revenue is concentrated, and much of it sits with lapsed customers.**
18 of 74 categories (including "unknown") make up 80% of item revenue, led by health & beauty (9.3%) and watches & gifts (8.8%). An RFM segmentation shows that **"lapsed big spenders"** (22% of customers, no order in roughly 11 months) account for **40% of all revenue**.

![RFM segments](charts/4_rfm_segments.png)

## Recommendations

1. **Protect the delivery promise in peak months.** Add buffer days to estimated delivery dates, or secure extra carrier capacity, before Black Friday and in February–March. A late order is almost 6 times more likely to get a bad review.
2. **Set delivery estimates by region.** Promise realistic dates in the north-east and Rio de Janeiro rather than one national standard.
3. **Run a win-back campaign for the ~20,700 lapsed big spenders.** They hold 40% of historical revenue and already trust the platform.
4. **Build a "second order" programme** (e.g. a follow-up voucher after the first delivery). With a 3% repeat rate, even a small increase is valuable, as repeat customers spend about twice as much.

*Limitations:* these are associations, not proof of cause. A bad review after a late delivery could also reflect the product itself. Revenue is in Brazilian reais (BRL) and covers delivered orders only. An A/B test would be the next step to measure the effect of any change.

## Data quality checks (done first)

Before the analysis I checked whether the data could be trusted:

| Check | Result | What I did |
|---|---|---|
| Order status | 97.0% of 99,441 orders delivered | Used delivered orders only |
| Payments vs items + freight (reconciliation) | 99.75% of 98,665 orders match within BRL 1 | Data is reliable for revenue; 232 orders where customers paid more are worth investigating |
| Orders with more than one review | 555 orders | Averaged scores per order so no order counts twice |
| Delivered orders with no delivery date | 8 orders | Excluded from delivery analysis |
| Products with no category | 610 products | Labelled "unknown" |
| Incomplete months | Sep–Dec 2016 and Sep–Oct 2018 | Trends use Jan 2017 – Aug 2018 only |

## SQL skills shown

- **Joins** across 7 tables (`JOIN`, `LEFT JOIN`, `NOT EXISTS`)
- **CTEs** (`WITH ...`) to break problems into readable steps
- **Window functions**: `LAG` (month-on-month growth), `RANK`, running totals (`SUM() OVER`), `NTILE` (RFM scoring), `ROW_NUMBER` (customers' first and second orders)
- **Aggregation and conditional logic**: `GROUP BY`, `HAVING`, `CASE WHEN`
- **Date handling**: `julianday`, `strftime`, cohort building
- **Data validation and reconciliation** before analysis

## Project structure

```
sql/
  00_schema.sql              tables, keys and indexes
  01_data_quality.sql        row counts, missing values, duplicates, reconciliation
  02_sales_trends.sql        monthly revenue, growth, year on year, weekdays
  03_categories.sql          category revenue and concentration (80/20)
  04_customer_retention.sql  repeat rate, time to second order, cohorts
  05_rfm_segmentation.sql    recency / frequency / monetary segments
  06_delivery_and_reviews.sql late delivery vs review scores
  07_regions.sql             delivery time and lateness by state
scripts/
  load_data.py               loads the CSVs into SQLite (olist.db)
  run_queries.py             runs every query, saves results/*.csv
  make_charts.py             draws charts/*.png from the results
results/                     output of every query (CSV)
charts/                      charts used above
```

## How to run it

1. Download the dataset from Kaggle: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) and put the 9 CSV files in `data/`.
2. Then run:

```bash
python scripts/load_data.py     # builds olist.db (needs only Python 3)
python scripts/run_queries.py   # runs all queries, writes results/
pip install matplotlib
python scripts/make_charts.py   # draws the charts
```

You can also open `olist.db` in [DB Browser for SQLite](https://sqlitebrowser.org/) and run any query from the `sql/` folder by hand.

## Data source

Brazilian E-Commerce Public Dataset by Olist, published on Kaggle under the CC BY-NC-SA 4.0 licence. The data is anonymised real commercial data.
