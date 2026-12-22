# Problem statement: Olist delivery performance

**Aim:** check whether late deliveries really hurt the business, find what causes them, and recommend where to act first.

## Stakeholder request (simulated)
> "Our review scores have dropped and customers are complaining about late deliveries. Find out how big the problem is, what is causing it, and where we should act first." — Head of Operations

## Background
Olist is a Brazilian e-commerce marketplace that lets small sellers list their products on large online stores. The seller packs the order, a carrier delivers it, and the customer leaves a review. Between 2016 and 2018 the platform handled about 100,000 orders.

For three years I worked as a Sortation Associate at an Amazon UK fulfillment centre, supporting CPT (Critical Pull Time) targets to keep outgoing shipments on schedule. I saw first-hand that when a parcel misses its handover time, it's the customer who ends up waiting. This project measures that effect with data.

## Business questions
1. What percentage of orders arrive late, and is it improving month by month?
2. Do late orders get significantly worse reviews?
3. Are delays caused by sellers (late handover) or by carriers (slow transit)?
4. Which sellers, states and product categories cause the most delays?
5. How much of revenue goes to shipping cost, and which product categories and states have the highest share?

## Stakeholders (simulated)
Head of Operations (Q1, Q3) · Seller Success team (Q4) · Customer Experience lead (Q2) · Finance (Q5)

## KPIs
- **Delivery:** on-time delivery rate, average delivery days, average delay, seller handover delay rate
- **Customer:** average review score, bad review rate (1–2 stars), repeat customer rate
- **Sales:** revenue, average order value, freight-to-price ratio

## Scope
- **In:** delivered orders, full months only
- **Out:** profit (no product cost in the data), marketing spend

## Deliverables
| Deliverable | Built with |
| --- | --- |
| Cleaned, validated database | Python (pandas, NumPy), PostgreSQL |
| SQL analysis and views | SQL |
| Statistical report with charts | Python (SciPy, statsmodels, Matplotlib, Seaborn) |
| Validation, seller scorecard, what-if model | Excel |
| Interactive dashboard | Power BI |

**Data sources:**
- [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle, anonymised): 9 linked tables of orders, sellers, customers and reviews
- [Olist Marketing Funnel](https://www.kaggle.com/datasets/olistbr/marketing-funnel-olist) (Kaggle): how each seller was recruited
- Brazilian public holidays (Python `holidays` library) and Black Friday dates: peak-season flags