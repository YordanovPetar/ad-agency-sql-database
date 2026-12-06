/*
===============================================================================
 Advertising Agency Database - Schema Definition (Part I)
 Target DBMS: Microsoft SQL Server (T-SQL)
===============================================================================
*/

-- Create the advertising agency database
CREATE DATABASE ad_agency_en;
GO

-- Switch the active session context to the new database
USE ad_agency_en;
GO

/* ============================================================================
   Tables, Primary Keys, Foreign Keys, and Integrity Constraints
   ============================================================================ */

-- 1. Service categories: groups advertising services into high-level categories
--    (e.g., Print Advertising, Web Design & Development, Outdoor, Digital).
CREATE TABLE service_categories (
    id INT IDENTITY(1,1) NOT NULL,
    category_name NVARCHAR(60) NOT NULL,
    CONSTRAINT PK_service_categories PRIMARY KEY (id),
    CONSTRAINT UQ_service_categories_name UNIQUE (category_name)
);

-- 2. Services: stores the agency's service catalog, VAT-inclusive unit prices (EUR),
--    unit of measure, optional description, and foreign key to service_categories.
CREATE TABLE services (
    id INT IDENTITY(1,1) NOT NULL,
    service_name NVARCHAR(100) NOT NULL,
    category_id INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    unit_measure NVARCHAR(30) NOT NULL,
    description NVARCHAR(255) NULL,
    CONSTRAINT PK_services PRIMARY KEY (id),
    CONSTRAINT UQ_services_name UNIQUE (service_name),
    CONSTRAINT FK_services_category FOREIGN KEY (category_id) REFERENCES service_categories(id),
    CONSTRAINT CK_services_unit_price CHECK (unit_price > 0)
);

-- 3. Positions: stores employee job roles and base monthly salaries (EUR).
CREATE TABLE positions (
    id INT IDENTITY(1,1) NOT NULL,
    position_name NVARCHAR(50) NOT NULL,
    salary DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_positions PRIMARY KEY (id),
    CONSTRAINT UQ_positions_name UNIQUE (position_name),
    CONSTRAINT CK_positions_salary CHECK (salary > 0)
);

-- 4. Employees: stores agency staff members responsible for client orders,
--    linked to their job role in positions via position_id.
CREATE TABLE employees (
    id INT IDENTITY(1,1) NOT NULL,
    first_name NVARCHAR(30) NOT NULL,
    last_name NVARCHAR(30) NOT NULL,
    position_id INT NOT NULL,
    phone NVARCHAR(20) NOT NULL,
    email NVARCHAR(100) NULL,
    CONSTRAINT PK_employees PRIMARY KEY (id),
    CONSTRAINT FK_employees_position FOREIGN KEY (position_id) REFERENCES positions(id)
);

-- 5. Clients: stores client companies and their primary contact details.
CREATE TABLE clients (
    id INT IDENTITY(1,1) NOT NULL,
    company_name NVARCHAR(100) NOT NULL,
    contact_first_name NVARCHAR(30) NOT NULL,
    contact_last_name NVARCHAR(30) NOT NULL,
    city NVARCHAR(40) NOT NULL,
    address NVARCHAR(100) NOT NULL,
    phone NVARCHAR(20) NOT NULL,
    email NVARCHAR(100) NULL,
    CONSTRAINT PK_clients PRIMARY KEY (id)
);

-- 6. Order statuses: lookup table of allowed workflow statuses
--    (e.g., unfinished, completed, in progress, cancelled).
CREATE TABLE order_statuses (
    id INT IDENTITY(1,1) NOT NULL,
    status_name NVARCHAR(30) NOT NULL,
    CONSTRAINT PK_order_statuses PRIMARY KEY (id),
    CONSTRAINT UQ_order_statuses_name UNIQUE (status_name)
);

-- 7. Orders: stores order headers linking each order to a client, an assigned
--    employee, and a status, along with order date, discount %, and notes.
CREATE TABLE orders (
    id INT IDENTITY(1,1) NOT NULL,
    client_id INT NOT NULL,
    employee_id INT NOT NULL,
    status_id INT NOT NULL,
    order_date DATE NOT NULL CONSTRAINT DF_orders_order_date DEFAULT CAST(GETDATE() AS DATE),
    discount_percent DECIMAL(5,2) NOT NULL CONSTRAINT DF_orders_discount_percent DEFAULT 0,
    notes NVARCHAR(255) NULL,
    CONSTRAINT PK_orders PRIMARY KEY (id),
    CONSTRAINT FK_orders_client FOREIGN KEY (client_id) REFERENCES clients(id),
    CONSTRAINT FK_orders_employee FOREIGN KEY (employee_id) REFERENCES employees(id),
    CONSTRAINT FK_orders_status FOREIGN KEY (status_id) REFERENCES order_statuses(id),
    CONSTRAINT CK_orders_discount_percent CHECK (discount_percent BETWEEN 0 AND 100)
);

-- 8. Order items: junction table resolving the many-to-many (M:N) relationship
--    between orders and services using a composite PK (order_id, service_id).
--    Snapshots unit_price at order time so later price updates do not alter past orders.
--    ON DELETE CASCADE automatically removes line items when a parent order is deleted.
CREATE TABLE order_items (
    order_id INT NOT NULL,
    service_id INT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_order_items PRIMARY KEY (order_id, service_id),
    CONSTRAINT FK_order_items_order FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
    CONSTRAINT FK_order_items_service FOREIGN KEY (service_id) REFERENCES services(id),
    CONSTRAINT CK_order_items_quantity CHECK (quantity > 0),
    CONSTRAINT CK_order_items_unit_price CHECK (unit_price > 0)
);

-- 9. Order logs: audit log populated automatically by INSERT/DELETE triggers on orders.
--    Intentionally has NO foreign keys so historical audit entries remain preserved
--    even after an order is deleted.
CREATE TABLE order_logs (
    id INT IDENTITY(1,1) NOT NULL,
    order_id INT NOT NULL,
    client_id INT NOT NULL,
    employee_id INT NOT NULL,
    action_type NVARCHAR(20) NOT NULL,
    action_date DATETIME NOT NULL CONSTRAINT DF_order_logs_action_date DEFAULT GETDATE(),
    details NVARCHAR(255) NULL,
    CONSTRAINT PK_order_logs PRIMARY KEY (id)
);
GO

/* ============================================================================
   Sample Test Data
   ============================================================================ */

-- Populate service categories (parent lookup for services)
INSERT INTO service_categories (category_name)
VALUES
    (N'Print Advertising'),
    (N'Web Design & Development'),
    (N'Outdoor Advertising'),
    (N'Digital Marketing');

-- Populate offered services (prices are in EUR and include 20% VAT for Task II.9)
INSERT INTO services (service_name, category_id, unit_price, unit_measure, description)
VALUES
    (N'Advertising Brochure Design & Print', 1, 1.20,   N'piece',    N'Design and full-color double-sided A4 advertising brochure printing'),
    (N'Business Card Printing',              1, 0.36,   N'piece',    N'Design and printing of custom business cards'),
    (N'Website Creation',                    2, 960.00, N'project',  N'Custom responsive corporate website design and development'),
    (N'Billboard Design & Print',            3, 360.00, N'piece',    N'Design and wide-format vinyl printing for 4x3 m billboards'),
    (N'Logo Design',                         1, 240.00, N'project',  N'Corporate logo creation and brand identity guidelines'),
    (N'Flyer Printing',                      1, 0.24,   N'piece',    N'Full-color A5 promotional flyer printing'),
    (N'Social Media Advertising',            4, 420.00, N'campaign', N'Monthly paid ad campaign management on Facebook and Instagram'),
    (N'Vehicle Branding',                    3, 480.00, N'project',  N'Custom vinyl wrap design and installation for company vehicles');

-- Populate staff positions and base monthly salaries (EUR)
INSERT INTO positions (position_name, salary)
VALUES
    (N'Account Manager',            1400.00),
    (N'Graphic Designer',           1300.00),
    (N'Web Developer',              1800.00),
    (N'Digital Marketing Specialist', 1500.00);

-- Populate agency employees across the four positions
INSERT INTO employees (first_name, last_name, position_id, phone, email)
VALUES
    (N'John',    N'Carter', 1, N'+1-555-0101', N'j.carter@adagency.example'),
    (N'Emily',   N'Brooks', 2, N'+1-555-0102', N'e.brooks@adagency.example'),
    (N'Daniel',  N'Reed',   3, N'+1-555-0103', N'd.reed@adagency.example'),
    (N'Sophia',  N'Hayes',  4, N'+1-555-0104', N's.hayes@adagency.example'),
    (N'Michael', N'Turner', 1, N'+1-555-0105', N'm.turner@adagency.example');

-- Populate client companies (row 6 intentionally leaves email NULL to verify NULL handling)
INSERT INTO clients (company_name, contact_first_name, contact_last_name, city, address, phone, email)
VALUES
    (N'Coastal Breeze Ltd.',  N'David',  N'Miller',  N'Boston',   N'45 Harbor Ave',    N'+1-555-0201', N'office@coastalbreeze.example'),
    (N'TechWorld LLC',        N'Claire', N'Bennett', N'Austin',   N'112 Congress Ave', N'+1-555-0202', N'contact@techworld.example'),
    (N'Golden Harvest Corp.', N'Robert', N'Foster',  N'Denver',   N'18 Market St',     N'+1-555-0203', N'r.foster@goldenharvest.example'),
    (N'SeaTaste Foods Ltd.',  N'Hannah', N'Morris',  N'Seattle',  N'74 Pier Way',      N'+1-555-0204', N'orders@seataste.example'),
    (N'BuildInvest Group',    N'Kevin',  N'Clark',   N'Chicago',  N'12 Lake Shore Dr', N'+1-555-0205', N'k.clark@buildinvest.example'),
    (N'EcoFarm Organics',     N'Laura',  N'Adams',   N'Portland', N'90 Greenway Blvd', N'+1-555-0206', NULL);

-- Populate allowed order statuses (includes 'unfinished' required by Task II.7)
INSERT INTO order_statuses (status_name)
VALUES
    (N'unfinished'),
    (N'completed'),
    (N'in progress'),
    (N'cancelled');

-- Populate 10 orders spanning multiple dates (3 on 2026-11-10 for Task II.3),
-- multiple employees (Task II.5), and multiple statuses (3 'unfinished' for Task II.7)
INSERT INTO orders (client_id, employee_id, status_id, order_date, discount_percent, notes)
VALUES
    (1, 1, 2, '2026-11-10', 0, N'Autumn ad campaign - brochures and business cards'),
    (2, 2, 1, '2026-11-10', 0, N'Business cards for new hires'),
    (3, 3, 2, '2026-11-10', 0, N'Corporate website build'),
    (4, 1, 1, '2026-11-12', 0, N'Promotional brochures for winter menu'),
    (5, 2, 2, '2026-11-14', 0, N'Business cards for executive team'),
    (6, 2, 3, '2026-11-15', 0, N'Printed materials for trade expo'),
    (1, 4, 2, '2026-11-18', 0, N'Black Friday social media campaign'),
    (2, 3, 1, '2026-11-20', 0, N'Rebranding - new website and logo'),
    (3, 5, 2, '2026-11-22', 0, N'Outdoor and print ads - billboard and brochures'),
    (4, 1, 2, '2026-11-25', 0, N'Company vehicle wrap and business cards');

-- Populate 15 line items across the 10 orders:
-- covers orders both under and over 200 EUR (Task II.4), business cards <50, 50-100, and >100 (Task II.6),
-- and multi-service orders combining websites or brochures with other services (Tasks II.2 & II.8)
INSERT INTO order_items (order_id, service_id, quantity, unit_price)
VALUES
    (1,  1, 200, 1.20),
    (1,  2, 80,  0.36),
    (2,  2, 50,  0.36),
    (3,  3, 1,   960.00),
    (4,  1, 100, 1.20),
    (5,  2, 100, 0.36),
    (6,  2, 200, 0.36),
    (6,  6, 600, 0.24),
    (7,  7, 1,   420.00),
    (8,  3, 1,   960.00),
    (8,  5, 1,   240.00),
    (9,  1, 150, 1.20),
    (9,  4, 1,   360.00),
    (10, 2, 30,  0.36),
    (10, 8, 1,   480.00);
GO

/* ============================================================================
   Queries, Triggers, Transactions & Stored Procedures (Part II)
   ============================================================================ */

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
