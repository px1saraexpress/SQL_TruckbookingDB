create database TruckBooking 
use TruckBooking 

--Truck booking database --

-- Basic setup --
-- table for truck booking --

create table BookingStatus 
(BookingStatusId TINYINT PRIMARY KEY,Name NVARCHAR (50) NOT NULL,Description NVARCHAR (200) NULL)

insert into BookingStatus (BookingStatusId, Name, Description) values 
(0,'Draft','Booking created but not confirmed'),
(1,'Pending','Waiting for confirmation'),
(2,'Confirmed','Confirmed and scheduled'),
(3,'InTransit','Goods are on the way'),
(4,'Delivered','Delivery Done'),
(5,'Cancelled','Booking cancled'),
(6,'Completed','Completed and archived')

-- select * from BookingStatus --

CREATE TABLE Vehicles
(VehicleTypeId NVARCHAR (50) PRIMARY KEY,VehicleNo NVARCHAR(15)NOT NULL UNIQUE,VehicleCapacityKG INT NOT NULL)

INSERT INTO Vehicles (vehicleTypeId, VehicleNo,VehicleCapacityKG) VALUES 

('TATA ACE','MH 14 HG 7683',800),
('Mahindra Pickup','MH 12 TV 0975',1200),
('10 FT (407)','MH 14 HU 4527',1400),
('17 FT','MH 12 UM 9500',2200),
('22 FT','MH 14 JL 5619',7000),
('32 FT','MH 14 HG 8317',9000)



/*
--select * From Vehicles
--drop table Vehicles 

--
/******************************************************
 * TruckBookingDB - Full SQL Server schema + procedures
 * Author: ChatGPT
 * Date: 2025-11-25
 ******************************************************/

-- 1) Create database (skip if you already have one)
IF DB_ID('TruckBookingDB') IS NULL
BEGIN
    CREATE DATABASE TruckBookingDB;
END
GO

USE TruckBookingDB;
GO

-- 2) Create schemas and basic setup
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'logistics')
    EXEC('CREATE SCHEMA logistics'); 
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'auth')
    EXEC('CREATE SCHEMA auth'); 
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'finance')
    EXEC('CREATE SCHEMA finance'); 
GO

-- 3) Types / lookup tables
-- BookingStatus enumerations
CREATE TABLE logistics.BookingStatus (
    BookingStatusId TINYINT PRIMARY KEY,
    Name NVARCHAR(50) NOT NULL,
    Description NVARCHAR(200) NULL
);
INSERT INTO logistics.BookingStatus (BookingStatusId, Name, Description)
VALUES
 (0, 'Draft', 'Booking created but not confirmed'),
 (1, 'Pending', 'Waiting for assignment/confirmation'),
 (2, 'Confirmed', 'Confirmed and scheduled'),
 (3, 'InTransit', 'Goods are in transit'),
 (4, 'Delivered', 'Delivery completed'),
 (5, 'Cancelled', 'Booking cancelled'),
 (6, 'Completed', 'Completed and archived');
GO

CREATE TABLE logistics.TruckType (
    TruckTypeId INT IDENTITY(1,1) PRIMARY KEY,
    Code NVARCHAR(10) NOT NULL UNIQUE,
    Description NVARCHAR(100) NOT NULL,
    CapacityKg INT NOT NULL,   -- capacity weight in KG
    VolumeCbm DECIMAL(10,2) NULL  -- volume in cubic meters
);
INSERT INTO logistics.TruckType (Code, Description, CapacityKg, VolumeCbm)
VALUES
 ('LTL', 'Light Truck - small loads', 2000, 12.0),
 ('MTL', 'Medium Truck', 7000, 35.0),
 ('HTL', 'Heavy Truck', 20000, 80.0);
GO

-- 4) Auth / users
CREATE TABLE auth.Role (
    RoleId INT IDENTITY(1,1) PRIMARY KEY,
    Name NVARCHAR(50) UNIQUE NOT NULL,
    Description NVARCHAR(200) NULL
);
INSERT INTO auth.Role (Name, Description) VALUES
('Admin','System Administrator'), ('Dispatcher','Dispatcher role'), ('Driver','Driver role'), ('Customer','Customer role');
GO

CREATE TABLE auth.[User] (
    UserId UNIQUEIDENTIFIER DEFAULT NEWID() PRIMARY KEY,
    Email NVARCHAR(256) NOT NULL UNIQUE,
    FullName NVARCHAR(200) NOT NULL,
    Phone NVARCHAR(30) NULL,
    PasswordHash NVARCHAR(512) NULL, -- hashed password
    RoleId INT NOT NULL REFERENCES auth.Role(RoleId),
    CreatedAt DATETIME2 DEFAULT SYSUTCDATETIME(),
    IsActive BIT DEFAULT 1
);
GO

-- 5) Drivers and Trucks
CREATE TABLE logistics.Driver (
    DriverId UNIQUEIDENTIFIER DEFAULT NEWID() PRIMARY KEY,
    UserId UNIQUEIDENTIFIER NOT NULL UNIQUE REFERENCES auth.[User](UserId),
    LicenseNumber NVARCHAR(50) NOT NULL UNIQUE,
    LicenseExpiry DATE NULL,
    IsAvailable BIT DEFAULT 1,
    CreatedAt DATETIME2 DEFAULT SYSUTCDATETIME()
);
GO

CREATE TABLE logistics.Truck (
    TruckId UNIQUEIDENTIFIER DEFAULT NEWID() PRIMARY KEY,
    RegistrationNo NVARCHAR(50) NOT NULL UNIQUE,
    TruckTypeId INT NOT NULL REFERENCES logistics.TruckType(TruckTypeId),
    Make NVARCHAR(100) NULL,
    Model NVARCHAR(100) NULL,
    Year INT NULL,
    CurrentKm BIGINT NULL,
    IsActive BIT DEFAULT 1,
    IsAvailable BIT DEFAULT 1,
    CreatedAt DATETIME2 DEFAULT SYSUTCDATETIME()
);
GO

-- Optional: Truck <-> Driver assignment history
CREATE TABLE logistics.TruckDriverAssignment (
    AssignmentId INT IDENTITY(1,1) PRIMARY KEY,
    TruckId UNIQUEIDENTIFIER NOT NULL REFERENCES logistics.Truck(TruckId),
    DriverId UNIQUEIDENTIFIER NOT NULL REFERENCES logistics.Driver(DriverId),
    AssignedFrom DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    AssignedTo DATETIME2 NULL
);
GO

-- 6) Customers & Locations
CREATE TABLE logistics.Customer (
    CustomerId UNIQUEIDENTIFIER DEFAULT NEWID() PRIMARY KEY,
    Name NVARCHAR(200) NOT NULL,
    ContactName NVARCHAR(200) NULL,
    Email NVARCHAR(256) NULL,
    Phone NVARCHAR(50) NULL,
    CreatedAt DATETIME2 DEFAULT SYSUTCDATETIME()
);
GO

CREATE TABLE logistics.Location (
    LocationId UNIQUEIDENTIFIER DEFAULT NEWID() PRIMARY KEY,
    LocationName NVARCHAR(200) NULL,
    AddressLine1 NVARCHAR(300) NOT NULL,
    AddressLine2 NVARCHAR(300) NULL,
    City NVARCHAR(100) NOT NULL,
    State NVARCHAR(100) NULL,
    PostalCode NVARCHAR(20) NULL,
    Country NVARCHAR(100) NULL,
    Latitude DECIMAL(10,7) NULL,
    Longitude DECIMAL(10,7) NULL
);
GO

-- 7) Bookings and Booking items
CREATE TABLE logistics.Booking (
    BookingId UNIQUEIDENTIFIER DEFAULT NEWID() PRIMARY KEY,
    BookingNumber AS ('BK-'+CONVERT(NVARCHAR(10),DATEPART(YYYY,CreatedAt))+'-'+RIGHT('000000'+CONVERT(NVARCHAR(6),ABS(CHECKSUM(NEWID()))%1000000),6)) PERSISTED,
    CustomerId UNIQUEIDENTIFIER NOT NULL REFERENCES logistics.Customer(CustomerId),
    PickupLocationId UNIQUEIDENTIFIER NOT NULL REFERENCES logistics.Location(LocationId),
    DropLocationId UNIQUEIDENTIFIER NOT NULL REFERENCES logistics.Location(LocationId),
    PickupDateTime DATETIME2 NOT NULL,
    DeliveryDateTime DATETIME2 NULL,
    TotalWeightKg INT NULL,
    TotalVolumeCbm DECIMAL(10,2) NULL,
    TruckTypeId INT NULL REFERENCES logistics.TruckType(TruckTypeId),
    AssignedTruckId UNIQUEIDENTIFIER NULL REFERENCES logistics.Truck(TruckId),
    AssignedDriverId UNIQUEIDENTIFIER NULL REFERENCES logistics.Driver(DriverId),
    StatusId TINYINT NOT NULL DEFAULT 0 REFERENCES logistics.BookingStatus(BookingStatusId),
    CreatedByUserId UNIQUEIDENTIFIER NULL REFERENCES auth.[User](UserId),
    CreatedAt DATETIME2 DEFAULT SYSUTCDATETIME(),
    UpdatedAt DATETIME2 NULL
);
GO

CREATE TABLE logistics.BookingItem (
    BookingItemId INT IDENTITY(1,1) PRIMARY KEY,
    BookingId UNIQUEIDENTIFIER NOT NULL REFERENCES logistics.Booking(BookingId) ON DELETE CASCADE,
    Description NVARCHAR(400) NOT NULL,
    Quantity INT NOT NULL DEFAULT 1,
    WeightKg INT NULL,
    VolumeCbm DECIMAL(10,2) NULL,
    Remarks NVARCHAR(500) NULL
);
GO

-- 8) Payments / Invoices
CREATE TABLE finance.Invoice (
    InvoiceId UNIQUEIDENTIFIER DEFAULT NEWID() PRIMARY KEY,
    BookingId UNIQUEIDENTIFIER NOT NULL REFERENCES logistics.Booking(BookingId),
    InvoiceNumber NVARCHAR(50) NOT NULL UNIQUE,
    Amount DECIMAL(18,2) NOT NULL,
    PaidAmount DECIMAL(18,2) DEFAULT 0,
    CreatedAt DATETIME2 DEFAULT SYSUTCDATETIME(),
    DueDate DATE NULL,
    Status NVARCHAR(50) DEFAULT 'Unpaid'
);
GO

-- 9) Audit & Activity Log
CREATE TABLE dbo.AuditLog (
    AuditLogId BIGINT IDENTITY(1,1) PRIMARY KEY,
    TableName NVARCHAR(128) NOT NULL,
    KeyValues NVARCHAR(4000) NULL,
    Event NVARCHAR(50) NOT NULL,
    OldValues NVARCHAR(MAX) NULL,
    NewValues NVARCHAR(MAX) NULL,
    ChangedBy UNIQUEIDENTIFIER NULL,
    ChangedAt DATETIME2 DEFAULT SYSUTCDATETIME()
);
GO

-- 10) Indexes to improve performance
CREATE NONCLUSTERED INDEX IX_Booking_Customer_Pickup ON logistics.Booking (CustomerId, PickupDateTime);
CREATE NONCLUSTERED INDEX IX_Booking_Status ON logistics.Booking (StatusId, PickupDateTime);
CREATE NONCLUSTERED INDEX IX_Truck_Available_Type ON logistics.Truck (IsAvailable, IsActive, TruckTypeId);
CREATE NONCLUSTERED INDEX IX_Driver_Available ON logistics.Driver (IsAvailable);
GO

-- 11) Sample data (customers, users, trucks, drivers)
-- Users
INSERT INTO auth.[User] (Email, FullName, Phone, PasswordHash, RoleId)
VALUES
('admin@logi.com','System Admin','+911234567890',NULL,1),
('disp@logi.com','Dispatcher One','+911234567891',NULL,2),
('driver1@logi.com','Driver One','+911234567892',NULL,3),
('cust1@logi.com','Customer One','+911234567893',NULL,4);
GO

-- Customers
INSERT INTO logistics.Customer (Name, ContactName, Email, Phone)
VALUES ('Acme Industries','Ravi Kumar','acme@ind.com','+911122334455'),
       ('Blue Trading','Suresh Rao','blue@trade.com','+919876543210');
GO

-- Locations
INSERT INTO logistics.Location (LocationName, AddressLine1, City, State, PostalCode, Country)
VALUES
('Acme Warehouse','12 Industrial Area, Phase 1','Bengaluru','Karnataka','560001','India'),
('Blue Receiving','45 Market Road','Chennai','Tamil Nadu','600002','India');
GO

-- Trucks
INSERT INTO logistics.Truck (RegistrationNo, TruckTypeId, Make, Model, Year, CurrentKm, IsAvailable)
VALUES
('MH12AB1234', 2, 'Tata', '407', 2018, 120000, 1),
('KA05CD5678', 3, 'Ashok Leyland', 'Ecomet', 2020, 80000, 1);
GO

-- Drivers
-- Map driver user -> driver profile
DECLARE @driverUserId UNIQUEIDENTIFIER = (SELECT UserId FROM auth.[User] WHERE Email='driver1@logi.com');
INSERT INTO logistics.Driver (UserId, LicenseNumber, LicenseExpiry, IsAvailable)
VALUES (@driverUserId, 'DL-AB-123456', DATEADD(YEAR,2,GETDATE()), 1);
GO

-- 12) Utility functions / procedures
-- PROCEDURE: Get available trucks for a truck type between date windows
CREATE PROCEDURE logistics.usp_GetAvailableTrucks
    @TruckTypeId INT = NULL,
    @FromDate DATETIME2 = NULL,
    @ToDate DATETIME2 = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Basic: filter trucks that are active and marked available
    SELECT t.TruckId, t.RegistrationNo, tt.Code, tt.Description, t.Make, t.Model, t.Year, t.CurrentKm
    FROM logistics.Truck t
    JOIN logistics.TruckType tt ON tt.TruckTypeId = t.TruckTypeId
    WHERE t.IsActive = 1
      AND t.IsAvailable = 1
      AND (@TruckTypeId IS NULL OR t.TruckTypeId = @TruckTypeId);
    -- NOTE: For production you'd check schedule conflicts using Booking table
END
GO

-- PROCEDURE: Create booking (basic validation + return BookingId)
CREATE PROCEDURE logistics.usp_CreateBooking
    @CustomerId UNIQUEIDENTIFIER,
    @PickupLocationId UNIQUEIDENTIFIER,
    @DropLocationId UNIQUEIDENTIFIER,
    @PickupDateTime DATETIME2,
    @DeliveryDateTime DATETIME2 = NULL,
    @TruckTypeId INT = NULL,
    @CreatedByUserId UNIQUEIDENTIFIER = NULL,
    @TotalWeightKg INT = NULL,
    @TotalVolumeCbm DECIMAL(10,2) = NULL,
    @BookingId UNIQUEIDENTIFIER OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        -- Basic checks
        IF @PickupDateTime IS NULL
        BEGIN
            THROW 50001, 'PickupDateTime is required.', 1;
        END

        INSERT INTO logistics.Booking
        (
            CustomerId, PickupLocationId, DropLocationId, PickupDateTime, DeliveryDateTime,
            TruckTypeId, CreatedByUserId, TotalWeightKg, TotalVolumeCbm, StatusId
        )
        VALUES
        (
            @CustomerId, @PickupLocationId, @DropLocationId, @PickupDateTime, @DeliveryDateTime,
            @TruckTypeId, @CreatedByUserId, @TotalWeightKg, @TotalVolumeCbm, 1 -- Pending
        );

        SET @BookingId = SCOPE_IDENTITY(); -- not correct for GUID, so get last inserted
        -- For GUID PK, fetch the last by CreatedAt for same user/time window
        SELECT TOP (1) @BookingId = BookingId
        FROM logistics.Booking
        WHERE CustomerId = @CustomerId
          AND PickupLocationId = @PickupLocationId
          AND PickupDateTime = @PickupDateTime
        ORDER BY CreatedAt DESC;

        -- Audit
        INSERT INTO dbo.AuditLog (TableName, KeyValues, Event, NewValues, ChangedBy)
        VALUES ('logistics.Booking', CONVERT(NVARCHAR(100), @BookingId), 'INSERT', CONCAT('Customer=',@CustomerId,',Pickup=',@PickupLocationId), @CreatedByUserId);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        DECLARE @ErrMsg NVARCHAR(4000) = ERROR_MESSAGE();
        THROW;
    END CATCH
END
GO

-- PROCEDURE: Assign truck + driver to booking (atomic)
CREATE PROCEDURE logistics.usp_AssignTruckDriver
    @BookingId UNIQUEIDENTIFIER,
    @TruckId UNIQUEIDENTIFIER,
    @DriverId UNIQUEIDENTIFIER,
    @AssignedBy UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        -- Validate booking
        IF NOT EXISTS (SELECT 1 FROM logistics.Booking WHERE BookingId = @BookingId) 
        BEGIN
            THROW 51000, 'Booking not found.', 1;
        END

        -- Check truck availability
        IF NOT EXISTS (SELECT 1 FROM logistics.Truck WHERE TruckId = @TruckId AND IsActive = 1 AND IsAvailable = 1)
        BEGIN
            THROW 51001, 'Truck not available.', 1;
        END

        -- Check driver availability
        IF NOT EXISTS (SELECT 1 FROM logistics.Driver WHERE DriverId = @DriverId AND IsAvailable = 1)
        BEGIN
            THROW 51002, 'Driver not available.', 1;
        END

        -- Assign
        UPDATE logistics.Booking
        SET AssignedTruckId = @TruckId,
            AssignedDriverId = @DriverId,
            StatusId = 2, -- Confirmed
            UpdatedAt = SYSUTCDATETIME()
        WHERE BookingId = @BookingId;

        -- Mark truck/driver unavailable
        UPDATE logistics.Truck SET IsAvailable = 0 WHERE TruckId = @TruckId;
        UPDATE logistics.Driver SET IsAvailable = 0 WHERE DriverId = @DriverId;

        -- Insert assignment history
        INSERT INTO logistics.TruckDriverAssignment (TruckId, DriverId, AssignedFrom)
        VALUES (@TruckId, @DriverId, SYSUTCDATETIME());

        -- Audit
        INSERT INTO dbo.AuditLog (TableName, KeyValues, Event, NewValues, ChangedBy)
        VALUES ('logistics.Booking', CONVERT(NVARCHAR(100), @BookingId), 'ASSIGN', CONCAT('Truck=',@TruckId,',Driver=',@DriverId), @AssignedBy);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

-- PROCEDURE: Cancel booking
CREATE PROCEDURE logistics.usp_CancelBooking
    @BookingId UNIQUEIDENTIFIER,
    @CancelledBy UNIQUEIDENTIFIER = NULL,
    @Reason NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @assignedTruck UNIQUEIDENTIFIER, @assignedDriver UNIQUEIDENTIFIER;
        SELECT @assignedTruck = AssignedTruckId, @assignedDriver = AssignedDriverId
        FROM logistics.Booking WHERE BookingId = @BookingId;

        UPDATE logistics.Booking
        SET StatusId = 5, UpdatedAt = SYSUTCDATETIME()
        WHERE BookingId = @BookingId;

        -- Release truck/driver if assigned
        IF @assignedTruck IS NOT NULL
            UPDATE logistics.Truck SET IsAvailable = 1 WHERE TruckId = @assignedTruck;
        IF @assignedDriver IS NOT NULL
            UPDATE logistics.Driver SET IsAvailable = 1 WHERE DriverId = @assignedDriver;

        -- Close assignment history
        UPDATE logistics.TruckDriverAssignment
        SET AssignedTo = SYSUTCDATETIME()
        WHERE TruckId = @assignedTruck AND DriverId = @assignedDriver AND AssignedTo IS NULL;

        INSERT INTO dbo.AuditLog (TableName, KeyValues, Event, NewValues, OldValues, ChangedBy)
        VALUES ('logistics.Booking', CONVERT(NVARCHAR(100), @BookingId), 'CANCEL', @Reason, NULL, @CancelledBy);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

-- PROCEDURE: Mark Booking In Transit
CREATE PROCEDURE logistics.usp_MarkInTransit
    @BookingId UNIQUEIDENTIFIER,
    @ChangedBy UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE logistics.Booking
    SET StatusId = 3, UpdatedAt = SYSUTCDATETIME()
    WHERE BookingId = @BookingId;
    INSERT INTO dbo.AuditLog (TableName, KeyValues, Event, NewValues, ChangedBy)
    VALUES ('logistics.Booking', CONVERT(NVARCHAR(100), @BookingId), 'InTransit', NULL, @ChangedBy);
END
GO

-- PROCEDURE: Mark Delivered
CREATE PROCEDURE logistics.usp_MarkDelivered
    @BookingId UNIQUEIDENTIFIER,
    @ChangedBy UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    UPDATE logistics.Booking
    SET StatusId = 4, DeliveryDateTime = SYSUTCDATETIME(), UpdatedAt = SYSUTCDATETIME()
    WHERE BookingId = @BookingId;

    -- free truck and driver
    DECLARE @truck UNIQUEIDENTIFIER, @driver UNIQUEIDENTIFIER;
    SELECT @truck = AssignedTruckId, @driver = AssignedDriverId FROM logistics.Booking WHERE BookingId = @BookingId;

    IF @truck IS NOT NULL
        UPDATE logistics.Truck SET IsAvailable = 1 WHERE TruckId = @truck;
    IF @driver IS NOT NULL
        UPDATE logistics.Driver SET IsAvailable = 1 WHERE DriverId = @driver;

    -- close assignment record
    UPDATE logistics.TruckDriverAssignment
    SET AssignedTo = SYSUTCDATETIME()
    WHERE TruckId = @truck AND DriverId = @driver AND AssignedTo IS NULL;

    INSERT INTO dbo.AuditLog (TableName, KeyValues, Event, NewValues, ChangedBy)
    VALUES ('logistics.Booking', CONVERT(NVARCHAR(100), @BookingId), 'DELIVERED', NULL, @ChangedBy);

    COMMIT TRANSACTION;
END
GO

-- 13) Views for common queries
CREATE VIEW logistics.vw_BookingDetails AS
SELECT b.BookingId, b.BookingNumber, c.Name AS CustomerName, b.PickupDateTime, b.DeliveryDateTime,
       pl.City AS PickupCity, dl.City AS DropCity,
       tt.Code AS TruckTypeCode, s.Name AS Status,
       t.RegistrationNo, d.UserId AS DriverUserId, u.FullName AS DriverName
FROM logistics.Booking b
LEFT JOIN logistics.Customer c ON c.CustomerId = b.CustomerId
LEFT JOIN logistics.Location pl ON pl.LocationId = b.PickupLocationId
LEFT JOIN logistics.Location dl ON dl.LocationId = b.DropLocationId
LEFT JOIN logistics.TruckType tt ON tt.TruckTypeId = b.TruckTypeId
LEFT JOIN logistics.BookingStatus s ON s.BookingStatusId = b.StatusId
LEFT JOIN logistics.Truck t ON t.TruckId = b.AssignedTruckId
LEFT JOIN logistics.Driver d ON d.DriverId = b.AssignedDriverId
LEFT JOIN auth.[User] u ON u.UserId = d.UserId;
GO

-- 14) Trigger to capture updates on Booking (simple audit)
CREATE TRIGGER trg_Booking_Update_Audit
ON logistics.Booking
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @now DATETIME2 = SYSUTCDATETIME();
    INSERT INTO dbo.AuditLog (TableName, KeyValues, Event, OldValues, NewValues, ChangedAt)
    SELECT 'logistics.Booking',
           CONVERT(NVARCHAR(100), i.BookingId),
           'UPDATE',
           (SELECT TOP 1 CONCAT('Status=', d.StatusId, ',Truck=', d.AssignedTruckId) FROM deleted d WHERE d.BookingId = i.BookingId FOR XML PATH('')),
           CONCAT('Status=', i.StatusId, ',Truck=', i.AssignedTruckId),
           @now
    FROM inserted i;
END
GO

-- 15) Example usage (create booking, assign)
-- Create a booking
DECLARE @bId UNIQUEIDENTIFIER;
EXEC logistics.usp_CreateBooking
    @CustomerId = (SELECT TOP 1 CustomerId FROM logistics.Customer),
    @PickupLocationId = (SELECT TOP 1 LocationId FROM logistics.Location),
    @DropLocationId = (SELECT TOP 1 LocationId FROM logistics.Location WHERE LocationId <> (SELECT TOP 1 LocationId FROM logistics.Location)),
    @PickupDateTime = DATEADD(DAY, 2, SYSUTCDATETIME()),
    @TruckTypeId = 2,
    @CreatedByUserId = (SELECT UserId FROM auth.[User] WHERE Email = 'disp@logi.com'),
    @BookingId = @bId OUTPUT;

SELECT 'CreatedBooking' as Note, @bId as BookingId;

-- Assign truck and driver
DECLARE @truckId UNIQUEIDENTIFIER = (SELECT TOP 1 TruckId FROM logistics.Truck WHERE IsAvailable = 1);
DECLARE @driverId UNIQUEIDENTIFIER = (SELECT TOP 1 DriverId FROM logistics.Driver WHERE IsAvailable = 1);
IF @truckId IS NOT NULL AND @driverId IS NOT NULL AND @bId IS NOT NULL
BEGIN
    EXEC logistics.usp_AssignTruckDriver @BookingId = @bId, @TruckId = @truckId, @DriverId = @driverId, @AssignedBy = (SELECT UserId FROM auth.[User] WHERE Email = 'disp@logi.com');
    SELECT 'Assigned' AS Note, @truckId AS TruckId, @driverId AS DriverId;
END

-- Show booking details
SELECT TOP 10 * FROM logistics.vw_BookingDetails ORDER BY PickupDateTime DESC;
GO

-- 16) Helpful utility: search bookings by filters
CREATE PROCEDURE logistics.usp_SearchBookings
    @CustomerName NVARCHAR(200) = NULL,
    @StatusId TINYINT = NULL,
    @FromDate DATETIME2 = NULL,
    @ToDate DATETIME2 = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT b.BookingId, b.BookingNumber, c.Name AS CustomerName, b.PickupDateTime, b.DeliveryDateTime,
           s.Name AS Status, t.RegistrationNo, u.FullName AS DriverName
    FROM logistics.Booking b
    JOIN logistics.Customer c ON c.CustomerId = b.CustomerId
    JOIN logistics.BookingStatus s ON s.BookingStatusId = b.StatusId
    LEFT JOIN logistics.Truck t ON t.TruckId = b.AssignedTruckId
    LEFT JOIN logistics.Driver d ON d.DriverId = b.AssignedDriverId
    LEFT JOIN auth.[User] u ON u.UserId = d.UserId
    WHERE (@CustomerName IS NULL OR c.Name LIKE '%' + @CustomerName + '%')
      AND (@StatusId IS NULL OR b.StatusId = @StatusId)
      AND (@FromDate IS NULL OR b.PickupDateTime >= @FromDate)
      AND (@ToDate IS NULL OR b.PickupDateTime <= @ToDate)
    ORDER BY b.PickupDateTime DESC;
END
GO

*/
