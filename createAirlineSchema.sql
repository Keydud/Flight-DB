-- Milestone 2 script (MariaDB/MySQL)
-- Creates schema, loads CSV data, and adds query procedures.

DROP DATABASE IF EXISTS Airline_Schema;
CREATE DATABASE Airline_Schema;
USE Airline_Schema;

-- =========================
-- Core schema (Milestone 1)
-- =========================
CREATE TABLE Airport (
  Airport_code CHAR(5) PRIMARY KEY,
  City VARCHAR(60) NOT NULL,
  State VARCHAR(5),
  Name VARCHAR(60) NOT NULL
);

CREATE TABLE Airplane_Type (
  Type_name VARCHAR(20) PRIMARY KEY,
  Company VARCHAR(40) NOT NULL,
  Max_Seats INT NOT NULL
);

CREATE TABLE Airplane (
  Airplane_ID VARCHAR(20) PRIMARY KEY,
  Total_no_of_seats INT NOT NULL,
  Type_name VARCHAR(20) NOT NULL,
  CONSTRAINT fk_airplane_type
    FOREIGN KEY (Type_name) REFERENCES Airplane_Type(Type_name)
);

CREATE TABLE Flight (
  Number INT PRIMARY KEY,
  Airline VARCHAR(20) NOT NULL,
  Weekdays VARCHAR(20)
);

CREATE TABLE Flight_Leg (
  Number INT NOT NULL,
  Leg_no INT NOT NULL,
  Departure_airport_code CHAR(5) NOT NULL,
  Arrival_airport_code CHAR(5) NOT NULL,
  Scheduled_dep_time TIME NOT NULL,
  Scheduled_arr_time TIME NOT NULL,
  PRIMARY KEY (Number, Leg_no),
  CONSTRAINT fk_flight_leg_flight
    FOREIGN KEY (Number) REFERENCES Flight(Number),
  CONSTRAINT fk_flight_leg_dep_airport
    FOREIGN KEY (Departure_airport_code) REFERENCES Airport(Airport_code),
  CONSTRAINT fk_flight_leg_arr_airport
    FOREIGN KEY (Arrival_airport_code) REFERENCES Airport(Airport_code)
);

CREATE TABLE Fare (
  Number INT NOT NULL,
  Code VARCHAR(15) NOT NULL,
  Amount DECIMAL(10,2) NOT NULL,
  Restrictions VARCHAR(100),
  PRIMARY KEY (Number, Code),
  CONSTRAINT fk_fare_flight
    FOREIGN KEY (Number) REFERENCES Flight(Number)
);

CREATE TABLE Leg_Instance (
  Instance_Date DATE NOT NULL,
  Number INT NOT NULL,
  Leg_no INT NOT NULL,
  No_of_avail_seats INT,
  Airplane_ID VARCHAR(20) NOT NULL,
  Dep_Airport_code CHAR(5) NULL,
  Arr_Airport_code CHAR(5) NULL,
  Dep_time TIME,
  Arr_time TIME,
  PRIMARY KEY (Instance_Date, Number, Leg_no),
  CONSTRAINT fk_leg_instance_leg
    FOREIGN KEY (Number, Leg_no) REFERENCES Flight_Leg(Number, Leg_no),
  CONSTRAINT fk_leg_instance_airplane
    FOREIGN KEY (Airplane_ID) REFERENCES Airplane(Airplane_ID),
  CONSTRAINT fk_leg_instance_dep_airport
    FOREIGN KEY (Dep_Airport_code) REFERENCES Airport(Airport_code),
  CONSTRAINT fk_leg_instance_arr_airport
    FOREIGN KEY (Arr_Airport_code) REFERENCES Airport(Airport_code)
);

CREATE TABLE Seat (
  Airplane_ID VARCHAR(20) NOT NULL,
  Seat_no VARCHAR(5) NOT NULL,
  Seat_class VARCHAR(20),
  PRIMARY KEY (Airplane_ID, Seat_no),
  CONSTRAINT fk_seat_airplane
    FOREIGN KEY (Airplane_ID) REFERENCES Airplane(Airplane_ID)
);

CREATE TABLE Can_Land (
  Airport_code CHAR(5) NOT NULL,
  Type_name VARCHAR(20) NOT NULL,
  PRIMARY KEY (Airport_code, Type_name),
  CONSTRAINT fk_can_land_airport
    FOREIGN KEY (Airport_code) REFERENCES Airport(Airport_code),
  CONSTRAINT fk_can_land_type
    FOREIGN KEY (Type_name) REFERENCES Airplane_Type(Type_name)
);

-- =======================================
-- Milestone 2 additions (booking support)
-- =======================================
CREATE TABLE Customer (
  Customer_ID INT AUTO_INCREMENT PRIMARY KEY,
  Customer_name VARCHAR(80) NOT NULL,
  Cphone VARCHAR(20),
  UNIQUE KEY uq_customer_phone (Cphone)
);

CREATE TABLE Reservation (
  Reservation_ID INT AUTO_INCREMENT PRIMARY KEY,
  Customer_ID INT NOT NULL,
  Booking_ts DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  Status VARCHAR(20) NOT NULL DEFAULT 'CONFIRMED',
  CONSTRAINT fk_reservation_customer
    FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID)
);

CREATE TABLE Reservation_Leg (
  Reservation_ID INT NOT NULL,
  Instance_Date DATE NOT NULL,
  Number INT NOT NULL,
  Leg_no INT NOT NULL,
  Seat_no VARCHAR(5) NULL,
  PRIMARY KEY (Reservation_ID, Instance_Date, Number, Leg_no),
  CONSTRAINT fk_res_leg_reservation
    FOREIGN KEY (Reservation_ID) REFERENCES Reservation(Reservation_ID),
  CONSTRAINT fk_res_leg_leg_instance
    FOREIGN KEY (Instance_Date, Number, Leg_no)
      REFERENCES Leg_Instance(Instance_Date, Number, Leg_no)
);

CREATE INDEX idx_flight_leg_route
  ON Flight_Leg (Departure_airport_code, Arrival_airport_code);
CREATE INDEX idx_leg_instance_date
  ON Leg_Instance (Instance_Date, Airplane_ID);
CREATE INDEX idx_customer_name
  ON Customer (Customer_name);

-- =========================
-- CSV data loading section
-- =========================
-- IMPORTANT:
-- 1) Put all provided CSV files in the same directory you run this script from.
-- 2) Enable local infile in your client/server if needed.

LOAD DATA LOCAL INFILE 'AIRPORT.csv'
INTO TABLE Airport
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(Airport_code, City, State, Name);

LOAD DATA LOCAL INFILE 'AIRPLANE_TYPE.csv'
INTO TABLE Airplane_Type
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(Type_name, Company, Max_Seats);

LOAD DATA LOCAL INFILE 'AIRPLANE.csv'
INTO TABLE Airplane
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(Airplane_ID, Total_no_of_seats, Type_name);

LOAD DATA LOCAL INFILE 'FLIGHT.csv'
INTO TABLE Flight
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(Number, Airline, Weekdays);

LOAD DATA LOCAL INFILE 'FLIGHT_LEG.csv'
INTO TABLE Flight_Leg
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(Number, Leg_no, Departure_airport_code, Arrival_airport_code, Scheduled_dep_time, Scheduled_arr_time);

LOAD DATA LOCAL INFILE 'FARE.csv'
INTO TABLE Fare
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(Number, Code, Amount, Restrictions);

LOAD DATA LOCAL INFILE 'LEG_INSTANCE.csv'
INTO TABLE Leg_Instance
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(Number, Leg_no, Instance_Date, No_of_avail_seats, Airplane_ID, Dep_time, Arr_time);

LOAD DATA LOCAL INFILE 'SEAT.csv'
INTO TABLE Seat
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(Airplane_ID, Seat_no, Seat_class);

LOAD DATA LOCAL INFILE 'CAN_LAND.csv'
INTO TABLE Can_Land
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(Airport_code, Type_name);

-- =======================================
-- Milestone 2 stored procedures / reports
-- =======================================
DELIMITER //

CREATE PROCEDURE sp_flight_by_number(IN p_flight_number INT)
BEGIN
  SELECT f.Number, f.Airline, f.Weekdays
  FROM Flight f
  WHERE f.Number = p_flight_number;

  SELECT fl.Number, fl.Leg_no, fl.Departure_airport_code, fl.Arrival_airport_code,
         fl.Scheduled_dep_time, fl.Scheduled_arr_time
  FROM Flight_Leg fl
  WHERE fl.Number = p_flight_number
  ORDER BY fl.Leg_no;

  SELECT fa.Number, fa.Code, fa.Amount, fa.Restrictions
  FROM Fare fa
  WHERE fa.Number = p_flight_number
  ORDER BY fa.Code;
END //

CREATE PROCEDURE sp_trip(IN p_from VARCHAR(60), IN p_to VARCHAR(60))
BEGIN
  -- Direct flights (single leg).
  SELECT 'DIRECT' AS Itinerary_Type,
         fl.Number AS Flight1,
         fl.Leg_no AS Leg1,
         fl.Departure_airport_code AS Origin,
         fl.Arrival_airport_code AS Destination,
         fl.Scheduled_dep_time AS Departure_Time,
         fl.Scheduled_arr_time AS Arrival_Time,
         NULL AS Flight2,
         NULL AS Leg2,
         NULL AS Connection_Airport
  FROM Flight_Leg fl
  JOIN Airport a_from ON a_from.Airport_code = fl.Departure_airport_code
  JOIN Airport a_to   ON a_to.Airport_code = fl.Arrival_airport_code
  WHERE (fl.Departure_airport_code = p_from OR a_from.City = p_from)
    AND (fl.Arrival_airport_code = p_to OR a_to.City = p_to)

  UNION ALL

  -- One-stop itineraries (two legs).
  SELECT 'ONE_STOP' AS Itinerary_Type,
         fl1.Number AS Flight1,
         fl1.Leg_no AS Leg1,
         fl1.Departure_airport_code AS Origin,
         fl2.Arrival_airport_code AS Destination,
         fl1.Scheduled_dep_time AS Departure_Time,
         fl2.Scheduled_arr_time AS Arrival_Time,
         fl2.Number AS Flight2,
         fl2.Leg_no AS Leg2,
         fl1.Arrival_airport_code AS Connection_Airport
  FROM Flight_Leg fl1
  JOIN Flight_Leg fl2
    ON fl1.Arrival_airport_code = fl2.Departure_airport_code
  JOIN Airport a_from ON a_from.Airport_code = fl1.Departure_airport_code
  JOIN Airport a_to   ON a_to.Airport_code = fl2.Arrival_airport_code
  WHERE (fl1.Departure_airport_code = p_from OR a_from.City = p_from)
    AND (fl2.Arrival_airport_code = p_to OR a_to.City = p_to)
    -- Keep only meaningful one-stop connections.
    AND fl1.Arrival_airport_code <> fl1.Departure_airport_code
    AND fl1.Arrival_airport_code <> fl2.Arrival_airport_code
    -- Ensure second leg departs after first leg arrives.
    AND fl2.Scheduled_dep_time > fl1.Scheduled_arr_time;
END //

CREATE PROCEDURE sp_aircraft_utilization(IN p_start_date DATE, IN p_end_date DATE)
BEGIN
  SELECT li.Airplane_ID,
         a.Type_name,
         COUNT(*) AS Assigned_Flight_Legs
  FROM Leg_Instance li
  JOIN Airplane a ON a.Airplane_ID = li.Airplane_ID
  WHERE li.Instance_Date BETWEEN p_start_date AND p_end_date
  GROUP BY li.Airplane_ID, a.Type_name
  ORDER BY Assigned_Flight_Legs DESC, li.Airplane_ID;
END //

CREATE PROCEDURE sp_seat_availability(
  IN p_number INT,
  IN p_leg_no INT,
  IN p_instance_date DATE
)
BEGIN
  SELECT li.Instance_Date,
         li.Number,
         li.Leg_no,
         li.Airplane_ID,
         (SELECT COUNT(*)
          FROM Seat s
          WHERE s.Airplane_ID = li.Airplane_ID) AS Total_Seats_On_Airplane,
         (SELECT COUNT(*)
          FROM Reservation_Leg rl
          JOIN Reservation r ON r.Reservation_ID = rl.Reservation_ID
          WHERE rl.Instance_Date = li.Instance_Date
            AND rl.Number = li.Number
            AND rl.Leg_no = li.Leg_no
            AND r.Status = 'CONFIRMED') AS Confirmed_Reservations,
         (SELECT COUNT(*)
          FROM Seat s
          WHERE s.Airplane_ID = li.Airplane_ID)
         -
         (SELECT COUNT(*)
          FROM Reservation_Leg rl
          JOIN Reservation r ON r.Reservation_ID = rl.Reservation_ID
          WHERE rl.Instance_Date = li.Instance_Date
            AND rl.Number = li.Number
            AND rl.Leg_no = li.Leg_no
            AND r.Status = 'CONFIRMED') AS Remaining_Seats
  FROM Leg_Instance li
  WHERE li.Number = p_number
    AND li.Leg_no = p_leg_no
    AND li.Instance_Date = p_instance_date;
END //

CREATE PROCEDURE sp_passenger_itinerary(IN p_customer_lookup VARCHAR(100))
BEGIN
  SELECT c.Customer_ID,
         c.Customer_name,
         c.Cphone,
         r.Reservation_ID,
         r.Status,
         rl.Instance_Date,
         rl.Number AS Flight_Number,
         rl.Leg_no,
         fl.Departure_airport_code,
         fl.Arrival_airport_code,
         fl.Scheduled_dep_time,
         fl.Scheduled_arr_time,
         rl.Seat_no
  FROM Customer c
  JOIN Reservation r
    ON r.Customer_ID = c.Customer_ID
  JOIN Reservation_Leg rl
    ON rl.Reservation_ID = r.Reservation_ID
  JOIN Flight_Leg fl
    ON fl.Number = rl.Number
   AND fl.Leg_no = rl.Leg_no
  WHERE c.Customer_name LIKE CONCAT('%', p_customer_lookup, '%')
     OR CAST(c.Customer_ID AS CHAR) = p_customer_lookup
  ORDER BY c.Customer_ID, r.Reservation_ID, rl.Instance_Date, rl.Number, rl.Leg_no;
END //

DELIMITER ;

-- Example calls:
-- CALL sp_flight_by_number(101);
-- CALL sp_trip('DFW', 'SFO');
-- CALL sp_aircraft_utilization('2026-01-01', '2026-03-31');
-- CALL sp_seat_availability(101, 1, '2026-04-29');
-- CALL sp_passenger_itinerary('1');
