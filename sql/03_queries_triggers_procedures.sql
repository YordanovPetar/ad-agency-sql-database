/*
===============================================================================
 Advertising Agency Database - Queries, Triggers, Transactions & Procedures (Part II)
 Target DBMS: Microsoft SQL Server (T-SQL)
===============================================================================
*/

USE ad_agency_en;
GO

-- Task II.1: Compile a price list of all offered services, sorted in alphabetical order.
-- What it does: Selects each service name, its unit price, and unit of measure from the services catalog.
-- Why: Gives clients and staff a clean, easy-to-scan alphabetical price list using ORDER BY ... ASC.
SELECT service_name, unit_price, unit_measure
FROM services
ORDER BY service_name ASC;


-- Task II.2: Report all registered orders for advertising brochures and calculate how many there are (as separate orders).
-- 2a) List every order containing the brochure service.
-- What it does: Joins orders, order_items, and services and filters to 'Advertising Brochure Design & Print'.
-- Why: Shows each brochure order's date, quantity, and unit price across the normalized tables.
SELECT o.id AS order_id, o.order_date, s.service_name, oi.quantity, oi.unit_price
FROM orders o
INNER JOIN order_items oi ON o.id = oi.order_id
INNER JOIN services s ON oi.service_id = s.id
WHERE s.service_name = N'Advertising Brochure Design & Print';

-- 2b) Count how many distinct orders include advertising brochures.
-- What it does: Uses COUNT(DISTINCT oi.order_id) over the filtered brochure line items.
-- Why: Ensures multi-item orders are counted once per order rather than once per line item.
SELECT COUNT(DISTINCT oi.order_id) AS brochure_orders_count
FROM order_items oi
INNER JOIN services s ON oi.service_id = s.id
WHERE s.service_name = N'Advertising Brochure Design & Print';


-- Task II.3: Report all orders placed on a given day and find the average turnover of their prices.
-- 3a) List all orders on a target day (e.g., 2026-11-10) with each order's total value.
-- What it does: Sums (quantity * unit_price) per order for the requested date using GROUP BY.
-- Why: Shows the individual order totals that make up that day's revenue.
SELECT o.id AS order_id, o.order_date, SUM(oi.quantity * oi.unit_price) AS order_total
FROM orders o
INNER JOIN order_items oi ON o.id = oi.order_id
WHERE o.order_date = '2026-11-10'
GROUP BY o.id, o.order_date;

-- 3b) Calculate the average turnover per order on that day.
-- What it does: Divides the day's total revenue by the count of distinct orders on that date.
-- Why: Computes the true average revenue per order without averaging individual line items.
SELECT SUM(oi.quantity * oi.unit_price) / COUNT(DISTINCT o.id) AS avg_daily_turnover
FROM orders o
INNER JOIN order_items oi ON o.id = oi.order_id
WHERE o.order_date = '2026-11-10';


-- Task II.4: Report all orders over 200 EUR and apply an X percent discount.
-- What it does: Groups line items by order_id, filters to totals > 200 via HAVING, and calculates a 10% discount (* 0.90).
-- Why: Non-destructive SELECT previews discounted totals for qualifying orders without altering stored data.
SELECT
    order_id,
    SUM(quantity * unit_price) AS order_total,
    SUM(quantity * unit_price) * 0.90 AS discounted_total
FROM order_items
GROUP BY order_id
HAVING SUM(quantity * unit_price) > 200;


-- Task II.5: Write a query displaying the orders handled by employee X (e.g., John Carter).
-- What it does: Joins orders with employees and filters by first_name and last_name.
-- Why: Lets managers track workload and active orders assigned to a specific staff member.
SELECT o.id AS order_id, o.order_date, e.first_name, e.last_name, o.notes
FROM orders o
INNER JOIN employees e ON o.employee_id = e.id
WHERE e.first_name = N'John' AND e.last_name = N'Carter';


-- Task II.6: Report all orders for business cards in quantities from 50 to 100 pieces and calculate the total price.
-- What it does: Filters order_items for 'Business Card Printing' with quantity BETWEEN 50 AND 100 and multiplies quantity * unit_price.
-- Why: Demonstrates inclusive range filtering (BETWEEN includes 50 and 100) and line-total calculation.
SELECT oi.order_id, s.service_name, oi.quantity, oi.unit_price, oi.quantity * oi.unit_price AS total_price
FROM order_items oi
INNER JOIN services s ON oi.service_id = s.id
WHERE s.service_name = N'Business Card Printing'
  AND oi.quantity BETWEEN 50 AND 100;


-- Task II.7: Report all orders having the status "unfinished".
-- What it does: Joins orders with order_statuses and filters where status_name = 'unfinished'.
-- Why: Identifies open orders that still require work or follow-up by the agency team.
SELECT o.id AS order_id, o.order_date, os.status_name, o.notes
FROM orders o
INNER JOIN order_statuses os ON o.status_id = os.id
WHERE os.status_name = N'unfinished';


-- Task II.8: Compile a list of all orders excluding those for website creation.
-- What it does: Selects orders whose id is NOT IN the set of order_ids containing 'Website Creation'.
-- Why: Using NOT IN on order_id excludes an entire multi-service order (like Order 8) if any item is a website.
SELECT id AS order_id, order_date, notes
FROM orders
WHERE id NOT IN (
    SELECT oi.order_id
    FROM order_items oi
    INNER JOIN services s ON oi.service_id = s.id
    WHERE s.service_name = N'Website Creation'
);


-- Task II.9: Write a query removing VAT (20%) from the prices of the offered services.
-- What it does: Divides each VAT-inclusive unit_price by 1.20 to compute the net price without VAT.
-- Why: Because gross = net * 1.20, dividing by 1.20 extracts exact net prices (e.g., 240 / 1.20 = 200) without mutating the catalog.
SELECT
    id,
    service_name,
    unit_price AS price_with_vat,
    unit_price / 1.20 AS price_without_vat
FROM services;


-- Task II.10: The system must allow automatic deletion and insertion of records in the database.
-- Note: Automatic deletion of child order_items when an order is deleted is enforced via ON DELETE CASCADE in the schema.

GO

-- 10a) AFTER INSERT trigger on orders.
-- What it does: Automatically writes an audit entry to order_logs whenever a new row is inserted into orders.
-- Why: Uses the INSERTED pseudo-table so audit logging happens automatically without manual app code.
CREATE TRIGGER trg_orders_after_insert
ON orders
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO order_logs (order_id, client_id, employee_id, action_type, details)
    SELECT i.id, i.client_id, i.employee_id, N'INSERTED', N'Automatically logged new order'
    FROM INSERTED i;
END;
GO

-- 10b) AFTER DELETE trigger on orders.
-- What it does: Automatically writes an audit entry to order_logs whenever an order is deleted.
-- Why: Captures order_id, client_id, and employee_id from the DELETED pseudo-table before the record vanishes.
CREATE TRIGGER trg_orders_after_delete
ON orders
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO order_logs (order_id, client_id, employee_id, action_type, details)
    SELECT d.id, d.client_id, d.employee_id, N'DELETED', N'Automatically logged deleted order'
    FROM DELETED d;
END;
GO

-- 10c) Transactional test demonstrating automatic insert logging, cascade delete, and delete logging.
-- What it does: Inserts a temporary order and line item inside BEGIN TRAN ... COMMIT TRAN, then deletes the order.
-- Why: Proves both triggers fire automatically and ON DELETE CASCADE cleans up order_items cleanly with no orphan rows.
BEGIN TRAN;
    DECLARE @TestOrderId INT;

    INSERT INTO orders (client_id, employee_id, status_id, order_date, notes)
    VALUES (1, 1, 1, '2026-11-28', N'Test order verifying triggers and cascade delete');

    SET @TestOrderId = SCOPE_IDENTITY();

    INSERT INTO order_items (order_id, service_id, quantity, unit_price)
    VALUES (@TestOrderId, 2, 50, 0.36);

    DELETE FROM orders WHERE id = @TestOrderId;
COMMIT TRAN;

-- Verify the automatic INSERTED and DELETED audit records in order_logs
SELECT * FROM order_logs;


GO

-- Task II.11: Write a stored procedure whose execution registers a new order in the database.
-- What it does: Looks up the service's current unit_price and atomically inserts both an order header and its line item.
-- Why: Wrapping both inserts in BEGIN TRAN ... COMMIT TRAN prevents half-created orders; trg_orders_after_insert also fires automatically.
CREATE PROCEDURE RegisterOrder
    @ClientID INT,
    @EmployeeID INT,
    @ServiceID INT,
    @Quantity INT,
    @StatusID INT = 1,
    @Notes NVARCHAR(255) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @NewOrderID INT;
    DECLARE @UnitPrice DECIMAL(10,2);

    SELECT @UnitPrice = unit_price
    FROM services
    WHERE id = @ServiceID;

    BEGIN TRAN;
        INSERT INTO orders (client_id, employee_id, status_id, notes)
        VALUES (@ClientID, @EmployeeID, @StatusID, @Notes);

        SET @NewOrderID = SCOPE_IDENTITY();

        INSERT INTO order_items (order_id, service_id, quantity, unit_price)
        VALUES (@NewOrderID, @ServiceID, @Quantity, @UnitPrice);
    COMMIT TRAN;
END;
GO

-- Helpful lookup queries to inspect valid IDs before calling RegisterOrder:
-- SELECT id, company_name FROM clients;
-- SELECT id, first_name, last_name FROM employees;
-- SELECT id, service_name, unit_price FROM services;
-- SELECT id, status_name FROM order_statuses;

-- 11b) Test RegisterOrder (client 2, employee 3, service 7 'Social Media Advertising', quantity 2, status 3 'in progress').
-- What it does: Executes RegisterOrder to register a real multi-unit order and populate order_logs via the INSERT trigger.
-- Why: Verifies end-to-end order registration and automatic unit_price lookup from services.
EXEC RegisterOrder
    @ClientID = 2,
    @EmployeeID = 3,
    @ServiceID = 7,
    @Quantity = 2,
    @StatusID = 3,
    @Notes = N'New order registered via stored procedure RegisterOrder';


GO

-- Task II.12: Write a stored procedure whose execution modifies the price of service X.
-- What it does: Updates unit_price in services for the matching unique @ServiceName.
-- Why: Centralizes price updates in one reusable procedure while CK_services_unit_price blocks non-positive prices.
CREATE PROCEDURE UpdateServicePrice
    @ServiceName NVARCHAR(100),
    @NewPrice DECIMAL(10,2)
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE services
    SET unit_price = @NewPrice
    WHERE service_name = @ServiceName;
END;
GO

-- Helpful lookup query to inspect current service names and prices before calling UpdateServicePrice:
-- SELECT id, service_name, unit_price FROM services;

-- 12b) Test UpdateServicePrice (update 'Logo Design' from 240.00 to 270.00 EUR) and verify the updated catalog price.
-- What it does: Invokes UpdateServicePrice and queries the updated row from services.
-- Why: Confirms the catalog price changed while historical order_items keep their original snapshot price.
EXEC UpdateServicePrice
    @ServiceName = N'Logo Design',
    @NewPrice = 270.00;

SELECT id, service_name, unit_price
FROM services
WHERE service_name = N'Logo Design';
GO
