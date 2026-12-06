/*
===============================================================================
 Advertising Agency Database - Sample Test Data
 Target DBMS: Microsoft SQL Server (T-SQL)
===============================================================================
*/

USE ad_agency_en;
GO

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
