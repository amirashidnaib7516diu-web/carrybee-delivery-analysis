# CarryBee Delivery Analysis

SQL and Power BI analysis of 700 CarryBee delivery orders that closed between 2 March and 21 April 2026.

- **Author:** Shaikh Rashid Naib, Daffodil International University
- **Course:** CSE438 Business Intelligence (Data Analyst Technical Assessment)
- **Tools:** MySQL 8.0, Power BI, Excel
![Dashboard: outcomes](images/page1_outcomes.png)

## Main results

| # | Question | Answer |
|---|---|---|
| 1 | Delivery performance | 67.57% delivered, 28.55% average daily return ratio, 282 orders past the time limit |
| 2 | Customers with more than one order in the latest seven days | 34 |
| 3 | Customers with an order sent outside their registered city | 85 |
| 4 | Top three delivery men in each of 12 cities, with ties | 38 people |
| 5 | Delivery men with over 30 days of tenure and a return ratio above 20% | 32 |
| 6 | Orders with a City Change | 111, of which 26 were returned |

The time limit is 24 hours within the same city and 48 hours between cities.

## What the data shows

- Late orders were slow at every stage. They waited 13.8 hours after pickup, against 7.1 for on-time orders.
- Out for delivery has the largest gap in hours: 17.1 for late orders, 6.8 for on-time orders.
- Holds explain only part of the delay. Without hold hours, 45 of the 282 late orders would have been on time.
- Orders that took over 72 hours had a 50% success rate.

These results cover seven weeks. They show which things happen together and do not prove a cause.

## Dashboard

The report has four pages, with filters for date, city, order status and route. A short recording is in [`demo/dashboard_demo.mp4`](demo/dashboard_demo.mp4).

| Hours | Cities | Delivery men |
|---|---|---|
| ![Hours](images/page2_hours.png) | ![Cities](images/page3_cities.png) | ![Delivery men](images/page4_delivery_men.png) |

## Folders

| Folder | Contents |
|---|---|
| `sql/` | Import script, answers to the six questions, stage time analysis |
| `data/` | The four source tables, as CSV (for MySQL) and Excel (for Power BI) |
| `results/` | Query results as CSV |
| `power-bi/` | Dashboard (`.pbix`) and template (`.pbit`) |
| `report/` | Full report (PDF) |
| `images/`, `demo/` | Dashboard screenshots and recording |

## How to run

**MySQL**

1. Copy the files from `data/csv/` to `C:/carrybee/`, or change the four paths in `sql/01_create_and_import.sql`.
2. Allow local file import on the server: `SET GLOBAL local_infile = 1;`
3. Start the client with `mysql --local-infile=1 -u root -p`.
4. Run the files in `sql/` in order: 01, 02, 03. File 01 drops and rebuilds the four tables in the `carrybee` database.

**Power BI**

Open `power-bi/CarryBee_Outcomes.pbix` in Power BI Desktop. The data is already inside. To refresh it, click Transform data, select the `DataFolder` query, open Advanced Editor, and replace the path with the full path of your `data/excel` folder (keep the quotes, no `\` at the end).
