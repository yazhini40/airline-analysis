# Airline Delay & Cancellation Analysis (SQL)

## Overview
A SQL-only analysis of ~175K US domestic flight records, exploring delay patterns, 
cancellation rates, and seasonal trends across airlines and airports.

## Dataset
- Source: [Airline Delay and Cancellation Data (2015), US DOT — Kaggle](https://www.kaggle.com/datasets/usdot/flight-delays)
- Original dataset: ~5.8M rows; sampled to ~175K rows (stratified across all months) for manageable analysis
- Tables: `flights` (core flight-level data), `airports` (airport code → name/location lookup)

## Data Cleaning
- Converted blank/missing delay values (stored as empty strings in the raw CSV) to proper SQL `NULL` using `NULLIF()` during import, rather than letting them silently fail or default to 0
- Trimmed the dataset from 31 to 12 relevant columns to keep the schema focused
- Handled a few incomplete airport records (missing lat/long) without dropping the rows

## Queries & Analysis

### Aggregations
1. Average departure and arrival delay per airline
2. Airports with the highest number of cancelled flights
3. Total flights and cancellation rate (%) per airline
4. Average delay by day of week

### Window Functions
5. Rank airlines by average arrival delay, per month (`RANK()`)
6. Running total of flights per airline across the year (`SUM() OVER`)
7. Month-over-month change in an airline's average delay (`LAG()`)
8. Top 3 worst-delayed routes per airline, with airport names joined in (`ROW_NUMBER()`)

### CTEs
9. Airports appearing in the "top 5 worst for delay" list in more than one month
10. Airports appearing among the worst 5 for both departure delay (as origin) and arrival delay (as destination)

### Self-Joins
11. Airline-vs-airline comparison of average delay on the same shared route
12. Seasonal comparison — an airport's average delay in January vs. July

## Key Insights
- Spirit Airlines (NK) ranked in the bottom 3 for arrival delay in 11 of 12 months — a consistent, not occasional, underperformer
- ORD (Chicago O'Hare) and DFW (Dallas-Fort Worth) accounted for the highest cancellation counts, consistent with their role as major connecting hubs exposed to cascading disruptions
- Smaller regional airports (e.g., HOB, FAY, DRO) showed more persistent delay issues than large hubs, which tend to fluctuate month to month instead
- Some airports show sharp seasonal swings — e.g., Lawton, OK (LAW) went from early departures in January to a 186-minute average delay in July

## Tools
MySQL | SQL (joins, window functions, CTEs, self-joins)
