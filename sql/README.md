# Bike-Share SQL Analytics (Citi Bike, Jersey City, December 2024)

## Business problem
Where and when should the operator rebalance bikes, and how can casual riders be converted to members?

## Database
- Database: `BikeShareDB`
- Source table: `dbo.City_Bikes_cleaned`
- Created by script 00: `dbo.vw_trips`, `dbo.Dim_Date`, `dbo.Dim_Station`, `dbo.Fact_Trips`

## Run order
1. `00_create_star_schema.sql` (creates the typed view and the star schema)
2. `01_data_quality.sql`
3. `02_overall_kpis.sql`
4. `03_rider_analysis.sql`
5. `04_station_analysis.sql`
6. `05_time_analysis.sql`
7. `06_demand_insights.sql`

Open each file in SSMS and run it. Files 01 to 06 are read-only. Script 00 drops and recreates only the objects it creates; it never modifies the source table.

## Data rules
- Scope: December 2024. Rides before 1 Dec (4 rides on 30 Nov) are excluded.
- Outliers: rides over 120 minutes are flagged with `is_outlier = 1`. They stay in ride counts and are excluded from duration metrics.
- Rides with no end station remain in the data. Stations seen only as end stations are kept in `Dim_Station`.

## Key findings (December 2024)
- About 82% of rides are by members and about 68% are on e-bikes.
- Demand peaks at 8 AM and at 5 to 6 PM, which points to commuter use.
- Hoboken Terminal (River St & Hudson Pl) and Grove St PATH are the busiest start stations.
- Grove St PATH gains about 300 more bikes than it sends out; stations such as Oakland Ave, McGinley Square and River St & 1 St lose bikes.
- Casual riders take slightly longer trips than members (median about 6.5 vs 5.2 minutes).

## Limitations
- One month of winter data, so seasonality cannot be assessed.
- Net flow comes from historical trips, not live station inventory.
- Rides without an end station cannot be counted in net flow.

## Power BI
The dashboard (Overview and Stations pages) uses `Fact_Trips`, `Dim_Station` and `Dim_Date`.
