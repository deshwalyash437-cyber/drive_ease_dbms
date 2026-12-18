-- DRIVEEASE | CAR RENTAL MANAGEMENT SYSTEM
-- Complete SQL source and viva reference
-- Student: Yas Deshwal | Roll No. 2510993293 | Section G9
-- Course: Database Management Systems (24CSE0209)
--
-- IMPORTANT: Your database is already installed. Open this file to explain it.
-- Do NOT run the complete file on your existing database.
-- Part A + Part B are original setup/program scripts; Part C is demonstration only.
-- For a fresh installation, execute Parts A and B in order in a fresh schema
-- named DriveEase_Phase4 on MySQL 8.0.16+. Never delete your existing database.
-- Definitions are preserved from the saved project files; extra comments explain them.
--
-- VIVA ORDER: database -> tables and sample data -> keys/constraints ->
-- procedures -> functions -> cursors -> triggers -> transaction/error handling.
-- ========================================================================
-- PART A: DATABASE, 13 TABLES AND SAMPLE DATA
-- ========================================================================
-- Primary keys identify rows. Foreign keys reference related tables.
-- Separate phone/contact tables allow multiple numbers without a list in one cell.
-- Vehicle_Category stores daily rate once, avoiding repeated category facts.
-- Booking is the central transaction table; pickup and return may be different branches.
-- Payment and Maintenance use owner-inclusive composite primary keys.
-- Inspection_Report also has UNIQUE(Booking_ID), allowing at most one report per booking.
-- Customer_Preference resolves the many-to-many customer/category relationship.
-- Run ONCE on a fresh MySQL 8.0.16+ server. No existing database is deleted.
-- Source: DriveEase Phase 3, sections 6 and 7. Pending status added for Phase 4.
CREATE DATABASE DriveEase_Phase4;
USE DriveEase_Phase4;
CREATE TABLE Customer (
  Customer_ID INT PRIMARY KEY,
  Name VARCHAR(100) NOT NULL,
  Email VARCHAR(120) NOT NULL UNIQUE,
  Street VARCHAR(120) NOT NULL,
  City VARCHAR(60) NOT NULL,
  State VARCHAR(60) NOT NULL,
  Pincode VARCHAR(10) NOT NULL,
  License_Number VARCHAR(40) NOT NULL UNIQUE,
  License_Expiry_Date DATE NOT NULL
) ENGINE=InnoDB;
CREATE TABLE Branch (
  Branch_ID INT PRIMARY KEY,
  Branch_Name VARCHAR(100) NOT NULL,
  City VARCHAR(60) NOT NULL,
  Street VARCHAR(120) NOT NULL,
  State VARCHAR(60) NOT NULL,
  Pincode VARCHAR(10) NOT NULL,
  CONSTRAINT uq_branch_city_name UNIQUE (City, Branch_Name)
) ENGINE=InnoDB;
CREATE TABLE Customer_Phone (
  Customer_ID INT NOT NULL,
  Phone_Number VARCHAR(20) NOT NULL,
  PRIMARY KEY (Customer_ID, Phone_Number),
  CONSTRAINT fk_customer_phone_customer
    FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;
CREATE TABLE Branch_Contact (
  Branch_ID INT NOT NULL,
  Contact_Number VARCHAR(20) NOT NULL,
  PRIMARY KEY (Branch_ID, Contact_Number),
  CONSTRAINT fk_branch_contact_branch
    FOREIGN KEY (Branch_ID) REFERENCES Branch(Branch_ID)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;
CREATE TABLE Staff (
  Staff_ID INT PRIMARY KEY,
  Name VARCHAR(100) NOT NULL,
  Phone_Number VARCHAR(20) NOT NULL,
  Branch_ID INT NOT NULL,
  CONSTRAINT fk_staff_branch FOREIGN KEY (Branch_ID)
    REFERENCES Branch(Branch_ID)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;
CREATE TABLE Vehicle_Category (
  Category_ID INT PRIMARY KEY,
  Category_Name VARCHAR(50) NOT NULL UNIQUE,
  Base_Rate_Per_Day DECIMAL(10,2) NOT NULL,
  CONSTRAINT chk_category_rate CHECK (Base_Rate_Per_Day > 0)
) ENGINE=InnoDB;
CREATE TABLE Vehicle (
  Vehicle_ID INT PRIMARY KEY,
  Registration_Number VARCHAR(20) NOT NULL UNIQUE,
  Model VARCHAR(80) NOT NULL,
  Manufacture_Year YEAR NOT NULL,
  Fuel_Type VARCHAR(20) NOT NULL,
  Category_ID INT NOT NULL,
  Branch_ID INT NOT NULL,
  Availability_Status ENUM('Available','Booked','Under Maintenance')
    NOT NULL DEFAULT 'Available',
  CONSTRAINT fk_vehicle_category FOREIGN KEY (Category_ID)
    REFERENCES Vehicle_Category(Category_ID)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_vehicle_branch FOREIGN KEY (Branch_ID)
    REFERENCES Branch(Branch_ID)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;
CREATE TABLE Booking (
  Booking_ID INT PRIMARY KEY,
  Customer_ID INT NOT NULL,
  Vehicle_ID INT NOT NULL,
  Pickup_Branch_ID INT NOT NULL,
  Return_Branch_ID INT NOT NULL,
  Staff_ID INT NOT NULL,
  Pickup_Date DATETIME NOT NULL,
  Return_Date DATETIME NOT NULL,
  Booking_Status ENUM('Pending','Confirmed','Ongoing','Completed','Cancelled')
    NOT NULL DEFAULT 'Pending',
  CONSTRAINT fk_booking_customer FOREIGN KEY (Customer_ID)
    REFERENCES Customer(Customer_ID) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_booking_vehicle FOREIGN KEY (Vehicle_ID)
    REFERENCES Vehicle(Vehicle_ID) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_booking_pickup_branch FOREIGN KEY (Pickup_Branch_ID)
    REFERENCES Branch(Branch_ID) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_booking_return_branch FOREIGN KEY (Return_Branch_ID)
    REFERENCES Branch(Branch_ID) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_booking_staff FOREIGN KEY (Staff_ID)
    REFERENCES Staff(Staff_ID) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_booking_dates CHECK (Return_Date > Pickup_Date)
) ENGINE=InnoDB;
CREATE TABLE Payment (
  Booking_ID INT NOT NULL,
  Payment_ID INT NOT NULL,
  Amount DECIMAL(10,2) NOT NULL,
  Payment_Date DATETIME NOT NULL,
  Payment_Mode ENUM('Cash','Card','UPI','NetBanking') NOT NULL,
  Payment_Status ENUM('Pending','Completed','Failed') NOT NULL DEFAULT 'Pending',
  PRIMARY KEY (Booking_ID, Payment_ID),
  CONSTRAINT fk_payment_booking FOREIGN KEY (Booking_ID)
    REFERENCES Booking(Booking_ID) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT chk_payment_amount CHECK (Amount > 0)
) ENGINE=InnoDB;
CREATE TABLE Maintenance (
  Vehicle_ID INT NOT NULL,
  Maintenance_ID INT NOT NULL,
  Service_Date DATE NOT NULL,
  Description VARCHAR(255) NOT NULL,
  Cost DECIMAL(10,2) NOT NULL DEFAULT 0,
  Next_Due_Date DATE NULL,
  PRIMARY KEY (Vehicle_ID, Maintenance_ID),
  CONSTRAINT fk_maintenance_vehicle FOREIGN KEY (Vehicle_ID)
    REFERENCES Vehicle(Vehicle_ID) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT chk_maintenance_cost CHECK (Cost >= 0),
  CONSTRAINT chk_maintenance_dates CHECK
    (Next_Due_Date IS NULL OR Next_Due_Date >= Service_Date)
) ENGINE=InnoDB;
CREATE TABLE Insurance (
  Policy_Number VARCHAR(40) PRIMARY KEY,
  Vehicle_ID INT NOT NULL UNIQUE,
  Provider_Name VARCHAR(100) NOT NULL,
  Start_Date DATE NOT NULL,
  Expiry_Date DATE NOT NULL,
  Coverage_Amount DECIMAL(12,2) NOT NULL,
  CONSTRAINT fk_insurance_vehicle FOREIGN KEY (Vehicle_ID)
    REFERENCES Vehicle(Vehicle_ID) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT chk_insurance_dates CHECK (Expiry_Date > Start_Date),
  CONSTRAINT chk_coverage CHECK (Coverage_Amount > 0)
) ENGINE=InnoDB;
CREATE TABLE Inspection_Report (
  Booking_ID INT NOT NULL,
  Report_ID INT NOT NULL,
  Staff_ID INT NOT NULL,
  Damage_Description VARCHAR(255),
  Extra_Charges DECIMAL(10,2) NOT NULL DEFAULT 0,
  Fuel_Level_At_Return DECIMAL(5,2) NOT NULL,
  PRIMARY KEY (Booking_ID, Report_ID),
  UNIQUE (Booking_ID),
  CONSTRAINT fk_report_booking FOREIGN KEY (Booking_ID)
    REFERENCES Booking(Booking_ID) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_report_staff FOREIGN KEY (Staff_ID)
    REFERENCES Staff(Staff_ID) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_extra_charges CHECK (Extra_Charges >= 0),
  CONSTRAINT chk_fuel_level CHECK
    (Fuel_Level_At_Return >= 0 AND Fuel_Level_At_Return <= 100)
) ENGINE=InnoDB;
CREATE TABLE Customer_Preference (
  Customer_ID INT NOT NULL,
  Category_ID INT NOT NULL,
  Preference_Rank INT NOT NULL,
  Date_Marked DATE NOT NULL,
  PRIMARY KEY (Customer_ID, Category_ID),
  CONSTRAINT fk_preference_customer FOREIGN KEY (Customer_ID)
    REFERENCES Customer(Customer_ID) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_preference_category FOREIGN KEY (Category_ID)
    REFERENCES Vehicle_Category(Category_ID) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_preference_rank CHECK (Preference_Rank > 0)
) ENGINE=InnoDB;

USE DriveEase_Phase4;
INSERT INTO Customer VALUES
(1,'Aarav Sharma','aarav@example.com','12 Model Town','Hisar','Haryana','125001','HR-0420200012345',DATE_ADD(CURDATE(), INTERVAL 2 YEAR)),
(2,'Meera Verma','meera@example.com','8 Sector 14','Hisar','Haryana','125005','HR-0520200067890',DATE_ADD(CURDATE(), INTERVAL 1 YEAR));
INSERT INTO Branch VALUES
(10,'DriveEase Hisar Central','Hisar','Main Market Road','Haryana','125001'),
(11,'DriveEase Delhi South','New Delhi','Saket Road','Delhi','110017');
INSERT INTO Customer_Phone VALUES
(1,'9876500001'),(1,'9876500002'),(2,'9876500003');
INSERT INTO Branch_Contact VALUES
(10,'01662-220001'),(10,'9876500100'),(11,'011-41002000');
INSERT INTO Staff VALUES
(100,'Rohan Singh','9876500200',10),
(101,'Ananya Rao','9876500201',11);
INSERT INTO Vehicle_Category VALUES
(1,'Economy',1800.00),(2,'SUV',3200.00);
INSERT INTO Vehicle VALUES
(200,'HR20AB1234','Maruti Swift',2022,'Petrol',1,10,'Available'),
(201,'DL8CAF5678','Hyundai Creta',2023,'Diesel',2,11,'Available');
INSERT INTO Booking VALUES
(300,1,200,10,10,100,DATE_ADD(CURDATE(), INTERVAL 5 DAY),DATE_ADD(CURDATE(), INTERVAL 7 DAY),'Confirmed'),
(301,2,201,11,10,101,DATE_SUB(CURDATE(), INTERVAL 5 DAY),DATE_SUB(CURDATE(), INTERVAL 3 DAY),'Completed');
INSERT INTO Payment VALUES
(300,1,3600.00,NOW(),'UPI','Completed'),
(301,1,6400.00,DATE_SUB(NOW(), INTERVAL 6 DAY),'Card','Completed');
INSERT INTO Maintenance VALUES
(200,1,DATE_SUB(CURDATE(), INTERVAL 30 DAY),'Routine oil and filter service',2500.00,DATE_ADD(CURDATE(), INTERVAL 10 DAY)),
(201,1,DATE_SUB(CURDATE(), INTERVAL 45 DAY),'Brake inspection and servicing',1800.00,DATE_ADD(CURDATE(), INTERVAL 25 DAY));
INSERT INTO Insurance VALUES
('POL-HR-200-2026',200,'SafeDrive Insurance',DATE_SUB(CURDATE(), INTERVAL 1 YEAR),DATE_ADD(CURDATE(), INTERVAL 1 YEAR),500000.00),
('POL-DL-201-2026',201,'SecureRide Insurance',DATE_SUB(CURDATE(), INTERVAL 1 YEAR),DATE_ADD(CURDATE(), INTERVAL 1 YEAR),700000.00);
INSERT INTO Inspection_Report VALUES
(301,1,101,'Minor scratch on rear bumper',500.00,75.00);
INSERT INTO Customer_Preference VALUES
(1,1,1,DATE_SUB(CURDATE(), INTERVAL 30 DAY)),(1,2,2,DATE_SUB(CURDATE(), INTERVAL 30 DAY)),(2,2,1,'2026-10-03');

SHOW TABLES;
SELECT * FROM Booking;

-- ========================================================================
-- PART B: EIGHT STORED PROGRAMS (dependency order)
-- ========================================================================
-- The two cursor programs are implemented as stored procedures too.
-- Therefore MySQL lists FOUR procedures, TWO functions and TWO triggers.
-- DELIMITER $$ prevents internal semicolons from ending the program definition.
-- These DROP statements only remove named stored programs before recreating them;
-- they do not delete the database or table records. Do not reinstall unnecessarily.
-- Run after 01_DriveEase_Setup.sql. MySQL 8.0.16+.
USE DriveEase_Phase4;

DROP PROCEDURE IF EXISTS OutstandingPaymentReport;
DROP PROCEDURE IF EXISTS MaintenanceDueReport;
DROP PROCEDURE IF EXISTS RecordPaymentAndConfirm;
DROP PROCEDURE IF EXISTS CreateBooking;
DROP TRIGGER IF EXISTS ValidateBookingUpdate;
DROP TRIGGER IF EXISTS ValidateBookingInsert;
DROP FUNCTION IF EXISTS RentalCost;
DROP FUNCTION IF EXISTS RentalDuration;

DELIMITER $$

-- Function 1 | Calculate rental duration
-- VIVA: Input: pickup/return times. TIMESTAMPDIFF calculates seconds; CEIL rounds up partial days. SIGNAL rejects invalid dates.
CREATE FUNCTION RentalDuration(
    p_pickup DATETIME, p_return DATETIME
) RETURNS INT
DETERMINISTIC NO SQL
BEGIN
    IF p_pickup IS NULL OR p_return IS NULL
       OR p_return <= p_pickup THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid rental dates';
    END IF;
    RETURN CEIL(TIMESTAMPDIFF(SECOND,
        p_pickup, p_return) / 86400.0);
END$$

-- Function 2 | Calculate rental cost
-- VIVA: Input: booking ID. JOIN Booking, Vehicle and Vehicle_Category to get current daily rate; multiply by rental days.
CREATE FUNCTION RentalCost(p_booking_id INT)
RETURNS DECIMAL(12,2)
NOT DETERMINISTIC READS SQL DATA
BEGIN
    DECLARE v_count INT;
    DECLARE v_pickup, v_return DATETIME;
    DECLARE v_rate DECIMAL(10,2);

    SELECT COUNT(*), MAX(b.Pickup_Date),
           MAX(b.Return_Date), MAX(c.Base_Rate_Per_Day)
    INTO v_count, v_pickup, v_return, v_rate
    FROM Booking b
    JOIN Vehicle v ON v.Vehicle_ID = b.Vehicle_ID
    JOIN Vehicle_Category c ON c.Category_ID = v.Category_ID
    WHERE b.Booking_ID = p_booking_id;

    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Booking not found';
    END IF;
    RETURN RentalDuration(v_pickup, v_return) * v_rate;
END$$

-- Trigger 1 | Validate a new booking
-- VIVA: BEFORE INSERT runs automatically. NEW is the proposed row. Check Pending, dates, licence, maintenance, insurance and overlaps.
CREATE TRIGGER ValidateBookingInsert
BEFORE INSERT ON Booking
FOR EACH ROW
BEGIN
    IF NEW.Booking_Status <> 'Pending' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'New booking must be Pending';
    END IF;
    IF NEW.Return_Date <= NEW.Pickup_Date THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Return must be after pickup';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM Customer
        WHERE Customer_ID = NEW.Customer_ID
          AND License_Expiry_Date >= CURRENT_DATE()
          AND License_Expiry_Date >= DATE(NEW.Pickup_Date)) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid customer or expired licence';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM Vehicle
        WHERE Vehicle_ID = NEW.Vehicle_ID
          AND Availability_Status <> 'Under Maintenance') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Vehicle unavailable for booking';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM Insurance
        WHERE Vehicle_ID = NEW.Vehicle_ID
          AND Expiry_Date >= CURRENT_DATE()
          AND Start_Date <= DATE(NEW.Pickup_Date)
          AND Expiry_Date >= DATE(NEW.Return_Date)) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Insurance does not cover rental';
    END IF;
    IF EXISTS (SELECT 1 FROM Booking b
        WHERE b.Vehicle_ID = NEW.Vehicle_ID
          AND b.Booking_Status IN ('Confirmed','Ongoing')
          AND b.Pickup_Date < NEW.Return_Date
          AND b.Return_Date > NEW.Pickup_Date) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Overlapping vehicle booking';
    END IF;
END$$

-- Trigger 2 | Validate booking updates
-- VIVA: BEFORE UPDATE checks payment and booking eligibility for Confirmed/Ongoing and requires inspection before Completed. OLD excludes the current booking.
CREATE TRIGGER ValidateBookingUpdate
BEFORE UPDATE ON Booking
FOR EACH ROW
BEGIN
    IF NEW.Booking_Status IN ('Confirmed','Ongoing') THEN
        IF NOT EXISTS (SELECT 1 FROM Payment
            WHERE Booking_ID = NEW.Booking_ID
              AND Payment_Status = 'Completed') THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Completed payment required';
        END IF;
        IF NOT EXISTS (SELECT 1 FROM Customer
            WHERE Customer_ID = NEW.Customer_ID
              AND License_Expiry_Date >= CURRENT_DATE()
              AND License_Expiry_Date >= DATE(NEW.Pickup_Date))
           OR NOT EXISTS (SELECT 1 FROM Vehicle
            WHERE Vehicle_ID = NEW.Vehicle_ID
              AND Availability_Status <> 'Under Maintenance')
           OR NOT EXISTS (SELECT 1 FROM Insurance
            WHERE Vehicle_ID = NEW.Vehicle_ID
              AND Expiry_Date >= CURRENT_DATE()
              AND Start_Date <= DATE(NEW.Pickup_Date)
              AND Expiry_Date >= DATE(NEW.Return_Date)) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Booking eligibility failed';
        END IF;
        IF EXISTS (SELECT 1 FROM Booking b
            WHERE b.Vehicle_ID = NEW.Vehicle_ID
              AND b.Booking_ID <> OLD.Booking_ID
              AND b.Booking_Status IN ('Confirmed','Ongoing')
              AND b.Pickup_Date < NEW.Return_Date
              AND b.Return_Date > NEW.Pickup_Date) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Overlapping vehicle booking';
        END IF;
    END IF;
    IF NEW.Booking_Status = 'Completed'
       AND NOT EXISTS (SELECT 1 FROM Inspection_Report
           WHERE Booking_ID = NEW.Booking_ID) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Inspection report required';
    END IF;
END$$

-- Procedure 1 | Create booking
-- VIVA: IN parameters receive booking details; OUT returns the ID. INSERT invokes the insert trigger. COMMIT saves; handler ROLLBACK undoes errors.
CREATE PROCEDURE CreateBooking(
    IN p_id INT, IN p_customer INT, IN p_vehicle INT,
    IN p_pickup_branch INT, IN p_return_branch INT,
    IN p_staff INT, IN p_pickup DATETIME,
    IN p_return DATETIME, OUT p_created_id INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_created_id = NULL;
        RESIGNAL;
    END;

    SET p_created_id = NULL;
    START TRANSACTION;
    INSERT INTO Booking
    (Booking_ID, Customer_ID, Vehicle_ID, Pickup_Branch_ID,
     Return_Branch_ID, Staff_ID, Pickup_Date, Return_Date,
     Booking_Status)
    VALUES (p_id, p_customer, p_vehicle, p_pickup_branch,
            p_return_branch, p_staff, p_pickup, p_return,
            'Pending');
    COMMIT;
    SET p_created_id = p_id;
END$$

-- Procedure 2 | Record payment and confirm
-- VIVA: Lock the booking with FOR UPDATE; insert a completed payment and update status in one transaction. Roll back both if either fails.
CREATE PROCEDURE RecordPaymentAndConfirm(
    IN p_booking INT, IN p_payment INT,
    IN p_amount DECIMAL(10,2), IN p_mode VARCHAR(15),
    OUT p_status VARCHAR(20)
)
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE EXIT HANDLER FOR NOT FOUND
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Booking not found';
    END;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_status = NULL;
    START TRANSACTION;
    SELECT Booking_Status INTO v_status FROM Booking
        WHERE Booking_ID = p_booking FOR UPDATE;
    IF v_status <> 'Pending' OR p_amount IS NULL
       OR p_amount <= 0 OR p_mode IS NULL
       OR p_mode NOT IN ('Cash','Card','UPI','NetBanking') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid booking status or payment';
    END IF;
    INSERT INTO Payment VALUES
        (p_booking,p_payment,p_amount,NOW(),p_mode,'Completed');
    UPDATE Booking SET Booking_Status = 'Confirmed'
        WHERE Booking_ID = p_booking;
    COMMIT;
    SET p_status = 'Confirmed';
END$$

-- Cursor 1 | Maintenance due report
-- VIVA: Cursor iterates the latest maintenance records for eligible vehicles. FETCH one row at a time; NOT FOUND terminates the loop.
CREATE PROCEDURE MaintenanceDueReport(IN p_days INT)
BEGIN
    DECLARE done BOOLEAN DEFAULT FALSE;
    DECLARE v_id INT;
    DECLARE v_model VARCHAR(80);
    DECLARE v_due DATE;
    DECLARE cur CURSOR FOR
        SELECT v.Vehicle_ID, v.Model, MIN(m.Next_Due_Date)
        FROM Vehicle v JOIN Maintenance m
          ON v.Vehicle_ID = m.Vehicle_ID
        WHERE m.Next_Due_Date <= CURDATE() + INTERVAL p_days DAY
          AND m.Service_Date = (SELECT MAX(m2.Service_Date)
             FROM Maintenance m2 WHERE m2.Vehicle_ID = v.Vehicle_ID)
        GROUP BY v.Vehicle_ID, v.Model ORDER BY v.Vehicle_ID;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS tmp_maintenance_due;
        RESIGNAL;
    END;
    IF p_days IS NULL OR p_days < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid days';
    END IF;
    DROP TEMPORARY TABLE IF EXISTS tmp_maintenance_due;
    CREATE TEMPORARY TABLE tmp_maintenance_due (
        Vehicle_ID INT, Model VARCHAR(80), Due_Date DATE,
        Days_Left INT, Priority VARCHAR(15));
    OPEN cur;
    read_loop: LOOP
        FETCH cur INTO v_id, v_model, v_due;
        IF done THEN LEAVE read_loop; END IF;
        INSERT INTO tmp_maintenance_due VALUES
          (v_id,v_model,v_due,DATEDIFF(v_due,CURDATE()),
           IF(v_due < CURDATE(),'Overdue','Upcoming'));
    END LOOP;
    CLOSE cur;
    SELECT * FROM tmp_maintenance_due ORDER BY Vehicle_ID;
    DROP TEMPORARY TABLE tmp_maintenance_due;
END$$

-- Cursor 2 | Outstanding payment report
-- VIVA: Cursor calculates base rent plus inspection charges, completed payments and nonnegative balance. COALESCE converts missing amounts to zero.
CREATE PROCEDURE OutstandingPaymentReport()
BEGIN
    DECLARE done BOOLEAN DEFAULT FALSE;
    DECLARE v_id INT;
    DECLARE v_paid, v_extra, v_total DECIMAL(14,2);
    DECLARE cur CURSOR FOR
        SELECT b.Booking_ID,
          COALESCE((SELECT SUM(p.Amount) FROM Payment p
            WHERE p.Booking_ID = b.Booking_ID
              AND p.Payment_Status = 'Completed'),0),
          COALESCE((SELECT i.Extra_Charges FROM Inspection_Report i
            WHERE i.Booking_ID = b.Booking_ID),0)
        FROM Booking b
        WHERE b.Booking_Status IN ('Confirmed','Ongoing','Completed')
        ORDER BY b.Booking_ID;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS tmp_payment_report;
        RESIGNAL;
    END;
    DROP TEMPORARY TABLE IF EXISTS tmp_payment_report;
    CREATE TEMPORARY TABLE tmp_payment_report (
        Booking_ID INT, Total_Charge DECIMAL(14,2),
        Paid DECIMAL(14,2), Balance DECIMAL(14,2));
    OPEN cur;
    read_loop: LOOP
        FETCH cur INTO v_id, v_paid, v_extra;
        IF done THEN LEAVE read_loop; END IF;
        SET v_total = RentalCost(v_id) + v_extra;
        INSERT INTO tmp_payment_report VALUES
           (v_id,v_total,v_paid,GREATEST(v_total-v_paid,0));
    END LOOP;
    CLOSE cur;
    SELECT * FROM tmp_payment_report ORDER BY Booking_ID;
    DROP TEMPORARY TABLE tmp_payment_report;
END$$

DELIMITER ;
SHOW PROCEDURE STATUS WHERE Db = 'DriveEase_Phase4';
SHOW FUNCTION STATUS WHERE Db = 'DriveEase_Phase4';
SHOW TRIGGERS;

-- ========================================================================
-- PART C: VIVA DEMONSTRATION (read-only queries you can safely run separately)
-- ========================================================================
-- Select individual statements and run; do not rerun Parts A and B.
USE DriveEase_Phase4;

SHOW TABLES;
SHOW CREATE TABLE Booking;
SHOW CREATE TABLE Payment;
SHOW PROCEDURE STATUS WHERE Db = DATABASE();
SHOW FUNCTION STATUS WHERE Db = DATABASE();
SHOW TRIGGERS;

-- JOIN: fetch full booking summary instead of repeating names in Booking.
SELECT b.Booking_ID, c.Name AS Customer_Name, v.Model,
       vc.Category_Name, pb.Branch_Name AS Pickup_Branch,
       rb.Branch_Name AS Return_Branch, b.Booking_Status
FROM Booking b
JOIN Customer c ON c.Customer_ID = b.Customer_ID
JOIN Vehicle v ON v.Vehicle_ID = b.Vehicle_ID
JOIN Vehicle_Category vc ON vc.Category_ID = v.Category_ID
JOIN Branch pb ON pb.Branch_ID = b.Pickup_Branch_ID
JOIN Branch rb ON rb.Branch_ID = b.Return_Branch_ID
ORDER BY b.Booking_ID;

SELECT RentalCost(300) AS Rental_Cost;
CALL MaintenanceDueReport(30);
CALL OutstandingPaymentReport();

-- Completed demo booking from the submitted screenshots.
SELECT b.Booking_ID, b.Booking_Status, p.Amount, p.Payment_Status
FROM Booking b JOIN Payment p ON b.Booking_ID = p.Booking_ID
WHERE b.Booking_ID = 9302;

-- LIMITATIONS TO KNOW IN VIVA:
-- Payment confirmation requires at least one positive completed payment,
-- not necessarily full settlement. RentalCost uses current category rates.
-- Date overlap checks are suited to the demonstrated workflow; concurrent
-- booking serialization and all possible direct edits are not fully covered.
-- Vehicle availability is not automatically updated by these eight programs.
-- The project is a MySQL database demo, not a payment gateway or website.

-- ========================================================================
-- PART D: ORIGINAL 15 SCREENSHOT COMMANDS (REFERENCE ONLY)
-- ========================================================================
-- These commands are inside a comment to prevent repeat booking/payment inserts.
-- Copy a single command to a new tab only when needed.
-- Negative tests deliberately raise error 1644 (SQLSTATE 45000).
-- Booking 9302 was already created during the submitted demo.
-- Use read-only Part C for the live viva on your existing database.
 /*
-- DriveEase Phase 4: run one numbered block at a time, then capture its screenshot.
-- Prerequisite: setup and programs scripts have been successfully executed.
-- Do NOT rerun the setup. Use a fresh booking ID if 9302 already exists.
USE DriveEase_Phase4;

-- 1A. Cursor 1: MaintenanceDueReport
-- The report lists vehicle IDs, models, due dates, days left and priority. The setup includes vehicles 200 and 201, due 10 and 25 days after setup. Actual days depend on the execution date.
CALL MaintenanceDueReport(30);

-- 1B. Error 1644: Invalid days.
-- Intentional error: uncomment and run separately.
-- CALL MaintenanceDueReport(-1);

-- 2A. Cursor 2: OutstandingPaymentReport
-- Booking 300: total 3600, paid 3600, balance 0. Booking 301: total 6900, paid 6400, balance 500. Extra rows may appear if earlier demonstrations were run.
CALL OutstandingPaymentReport();

-- 3A. Stored Procedure 1: CreateBooking
-- Created_Booking = 9302; booking 9302 has status Pending. Capture the booking result grid (and the OUT value if desired).
CALL CreateBooking(9302,1,200,10,10,100,
    CURDATE() + INTERVAL 30 DAY,
    CURDATE() + INTERVAL 32 DAY,@created_id);
SELECT @created_id AS Created_Booking;
SELECT Booking_ID, Booking_Status FROM Booking
WHERE Booking_ID = 9302;

-- 3B. Error 1644: Return must be after pickup. No invalid booking is inserted.
-- Intentional error: uncomment and run separately.
-- CALL CreateBooking(9904,1,200,10,10,100,
--     CURDATE() + INTERVAL 32 DAY,
--     CURDATE() + INTERVAL 30 DAY,@bad);

-- 4A. Stored Procedure 2: RecordPaymentAndConfirm
-- Final_Status = Confirmed; booking 9302 is Confirmed with a Completed payment of 3600. Execute only after creating booking 9302.
CALL RecordPaymentAndConfirm(9302,1,3600,
    'UPI',@status);
SELECT @status AS Final_Status;
SELECT b.Booking_ID, b.Booking_Status, p.Amount,
       p.Payment_Status
FROM Booking b JOIN Payment p
ON b.Booking_ID = p.Booking_ID
WHERE b.Booking_ID = 9302;

-- 4B. Error 1644: Booking not found.
-- Intentional error: uncomment and run separately.
-- CALL RecordPaymentAndConfirm(9999,1,100,
--     'UPI',@status);

-- 5A. Function 1: RentalDuration
-- Rental_Days = 3 (49 hours rounded up to three days).
SELECT RentalDuration('2026-12-10 10:00:00',
    '2026-12-12 11:00:00') AS Rental_Days;

-- 5B. Error 1644: Invalid rental dates.
-- Intentional error: uncomment and run separately.
-- SELECT RentalDuration('2026-12-12',
--     '2026-12-10');

-- 6A. Function 2: RentalCost
-- Rental_Cost = 3600.00 for the original two-day Economy booking (2 x 1800). This is the base charge, excluding inspection extras.
SELECT RentalCost(300) AS Rental_Cost;

-- 6B. Error 1644: Booking not found.
-- Intentional error: uncomment and run separately.
-- SELECT RentalCost(9999);

-- 7A. Trigger 1: ValidateBookingInsert
-- The insert is rejected automatically: Error 1644, Return must be after pickup. The earlier CreateBooking call demonstrates a successful insert.
-- Intentional error: remove the leading -- from each command line and run separately.
-- INSERT INTO Booking VALUES (9903,1,200,10,10,100,
--     CURDATE() + INTERVAL 7 DAY,
--     CURDATE() + INTERVAL 6 DAY,
--     'Pending');

-- 7B. Invalid_Booking_Count = 0 (assuming the ID was unused).
SELECT COUNT(*) AS Invalid_Booking_Count
FROM Booking WHERE Booking_ID = 9903;

-- 8A. Trigger 2: ValidateBookingUpdate
-- Error 1644: Inspection report required. The earlier RecordPaymentAndConfirm call demonstrates a valid update to Confirmed.
-- Intentional error: remove the leading -- from each command line and run separately.
-- UPDATE Booking SET Booking_Status = 'Completed'
-- WHERE Booking_ID = 9302;

-- 8B. Booking 9302 remains Confirmed after the rejected update.
SELECT Booking_ID, Booking_Status FROM Booking
WHERE Booking_ID = 9302;

 */
