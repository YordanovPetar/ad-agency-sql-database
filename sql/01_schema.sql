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
