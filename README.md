# Advertising Agency SQL Server Database

Relational database design, sample dataset, analytical queries, DML triggers, transactions, and stored procedures for managing an advertising agency's service catalog, staff, clients, and orders in **Microsoft SQL Server (T-SQL)**.

Implemented from the [Project Specification](docs/assignment.md).

---

## Tech Stack

- **DBMS:** Microsoft SQL Server (T-SQL)
- **Tools:** SQL Server Management Studio (SSMS) / DBeaver CE
- **Language / Features:** DDL constraints (`PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE`, `CHECK`, `DEFAULT`, `ON DELETE CASCADE`), `JOIN`s, aggregations (`GROUP BY`, `HAVING`, `COUNT(DISTINCT)`), subqueries (`NOT IN`), DML triggers (`AFTER INSERT`, `AFTER DELETE`), transactions (`BEGIN TRAN` / `COMMIT TRAN`), and stored procedures (`RegisterOrder`, `UpdateServicePrice`).

---

## Database Schema & ER Diagram

### SSMS Database Diagram

![Database Diagram](docs/images/database-diagram.png)

### Entity-Relationship Overview (Mermaid)

```mermaid
erDiagram
    service_categories ||--o{ services : "categorizes"
    positions ||--o{ employees : "assigned to"
    clients ||--o{ orders : "places"
    employees ||--o{ orders : "handles"
    order_statuses ||--o{ orders : "tracks"
    orders ||--o{ order_items : "contains (ON DELETE CASCADE)"
    services ||--o{ order_items : "ordered in"

    service_categories {
        int id PK
        nvarchar category_name UK
    }
    services {
        int id PK
        nvarchar service_name UK
        int category_id FK
        decimal unit_price
        nvarchar unit_measure
        nvarchar description
    }
    positions {
        int id PK
        nvarchar position_name UK
        decimal salary
    }
    employees {
        int id PK
        nvarchar first_name
        nvarchar last_name
        int position_id FK
        nvarchar phone
        nvarchar email
    }
    clients {
        int id PK
        nvarchar company_name
        nvarchar contact_first_name
        nvarchar contact_last_name
        nvarchar city
        nvarchar address
        nvarchar phone
        nvarchar email
    }
    order_statuses {
        int id PK
        nvarchar status_name UK
    }
    orders {
        int id PK
        int client_id FK
        int employee_id FK
        int status_id FK
        date order_date
        decimal discount_percent
        nvarchar notes
    }
    order_items {
        int order_id PK,FK
        int service_id PK,FK
        int quantity
        decimal unit_price
    }
    order_logs {
        int id PK
        int order_id
        int client_id
        int employee_id
        nvarchar action_type
        datetime action_date
        nvarchar details
    }
```

### Tables Summary

| Table | Primary Key | Foreign Keys | Role |
|---|---|---|---|
| `service_categories` | `id` (`IDENTITY`) | — | High-level groups of agency services |
| `services` | `id` (`IDENTITY`) | `category_id` → `service_categories(id)` | Offered services with VAT-inclusive EUR prices |
| `positions` | `id` (`IDENTITY`) | — | Employee roles and base monthly salaries |
| `employees` | `id` (`IDENTITY`) | `position_id` → `positions(id)` | Agency staff responsible for orders |
| `clients` | `id` (`IDENTITY`) | — | Client companies and contact details |
| `order_statuses` | `id` (`IDENTITY`) | — | Order workflow states (`unfinished`, `completed`, etc.) |
| `orders` | `id` (`IDENTITY`) | `client_id`, `employee_id`, `status_id` | Order headers with date, discount %, and notes |
| `order_items` | `(order_id, service_id)` | `order_id` (`ON DELETE CASCADE`), `service_id` | M:N line items with order-time unit price snapshot |
| `order_logs` | `id` (`IDENTITY`) | — *(intentionally unlinked)* | Audit history populated by triggers even after deletes |

---

## Implemented Tasks (Part II)

Full project specification: [docs/assignment.md](docs/assignment.md) · SQL solutions: [sql/03_queries_triggers_procedures.sql](sql/03_queries_triggers_procedures.sql)

| Task | Description | Implementation Highlights |
|---|---|---|
| **II.1** | Alphabetical service price list | `SELECT ... FROM services ORDER BY service_name ASC` |
| **II.2** | Brochure orders & distinct order count | `INNER JOIN` + `COUNT(DISTINCT oi.order_id)` |
| **II.3** | Orders on a specific day & average turnover | `GROUP BY` per order + `SUM(...) / COUNT(DISTINCT o.id)` |
| **II.4** | Orders over 200 EUR with X% discount | `GROUP BY` + `HAVING SUM(...) > 200` with 10% preview |
| **II.5** | Orders handled by employee X | `INNER JOIN employees` filtered by employee name |
| **II.6** | Business card orders (50–100 pcs) & total price | `BETWEEN 50 AND 100` + `quantity * unit_price` |
| **II.7** | Orders with status `"unfinished"` | `INNER JOIN order_statuses` filtered on `unfinished` |
| **II.8** | Orders excluding website creation | `WHERE id NOT IN (...)` excludes full multi-item orders |
| **II.9** | Remove 20% VAT from service prices | `unit_price / 1.20` (exact net extraction) |
| **II.10** | Automatic insert & delete handling | `ON DELETE CASCADE` + `trg_orders_after_insert` / `trg_orders_after_delete` + `BEGIN TRAN` test |
| **II.11** | Stored procedure to register an order | `RegisterOrder` (transactional header + item insert using `SCOPE_IDENTITY()`) |
| **II.12** | Stored procedure to update service X's price | `UpdateServicePrice` (`@ServiceName`, `@NewPrice`) |

---

## Quick Start (SQL Server / SSMS)

1. **One-file execution (recommended):**
   - Open [`sql/ad_agency.sql`](sql/ad_agency.sql) in **SQL Server Management Studio (SSMS)**.
   - Press **F5** (Execute). It creates the `ad_agency_en` database, builds all 9 tables, inserts sample data, creates the triggers and stored procedures, and runs every task.

2. **Step-by-step modular execution:**
   Run the scripts in order:
   1. [`sql/01_schema.sql`](sql/01_schema.sql) — creates `ad_agency_en` and all 9 tables
   2. [`sql/02_seed_data.sql`](sql/02_seed_data.sql) — inserts the sample dataset
   3. [`sql/03_queries_triggers_procedures.sql`](sql/03_queries_triggers_procedures.sql) — runs Tasks II.1–II.12, triggers, and stored procedures

> **Note:** SQL Server widens decimal division (`unit_price / 1.20` and average turnover) to 6 decimal places in SSMS result grids (e.g., `200.000000`). The values are exact.

---

## Repository Structure

```text
ad-agency-sql-database/
├── README.md
├── LICENSE
├── .gitignore
├── docs/
│   ├── assignment.md                         # Project requirements and task specification
│   └── images/
│       └── database-diagram.png              # SSMS database diagram (Standard View)
└── sql/
    ├── ad_agency.sql                         # Complete single-file runnable SSMS script
    ├── 01_schema.sql                         # Database and table definitions (Part I)
    ├── 02_seed_data.sql                      # Sample dataset
    └── 03_queries_triggers_procedures.sql    # Queries, triggers, transactions, SPs (Part II)
```

---

## License

Released under the [MIT License](LICENSE).
