USE Airline_Schema;

-- AIRPORTS
INSERT IGNORE INTO Airport (Airport_code, City, State, Name) VALUES
  ('DFW', 'Dallas',        'TX', 'Dallas/Fort Worth International'),
  ('SFO', 'San Francisco', 'CA', 'San Francisco International'),
  ('LAX', 'Los Angeles',   'CA', 'Los Angeles International'),
  ('ORD', 'Chicago',       'IL', "O'Hare International"),
  ('ATL', 'Atlanta',       'GA', 'Hartsfield-Jackson Atlanta International'),
  ('JFK', 'New York',      'NY', 'John F. Kennedy International'),
  ('MIA', 'Miami',         'FL', 'Miami International'),
  ('SEA', 'Seattle',       'WA', 'Seattle-Tacoma International');

-- AIRPLANE TYPES
INSERT IGNORE INTO Airplane_Type (Type_name, Max_seats, Company) VALUES
  ('Boeing 737',   150, 'Boeing'),
  ('Boeing 777',   300, 'Boeing'),
  ('Airbus A320',  180, 'Airbus'),
  ('Airbus A380',  500, 'Airbus');
  
-- AIRPLANES
INSERT IGNORE INTO Airplane (Airplane_id, Type_name, Total_no_of_seats) VALUES
  ('N101AA', 'Boeing 737',   150),
  ('N202AA', 'Boeing 777',   300),
  ('N303UA', 'Airbus A320',  180),
  ('N404DL', 'Boeing 737',   150),
  ('N505SW', 'Airbus A320',  180),
  ('N606UA', 'Boeing 777',   300);
  
-- FLIGHTS  (Number, Airline, Weekdays bitmask 1=Mon…7=Sun)
INSERT IGNORE INTO Flight (Number, Airline, Weekdays) VALUES
  (1001, 'AA', '1234567'),   -- DFW → SFO  direct
  (1002, 'AA', '1234567'),   -- DFW → LAX  leg 1 of connection to SFO
  (1003, 'UA', '1234567'),   -- LAX → SFO  leg 2 of connection
  (2001, 'DL', '1234567'),   -- DFW → ATL  direct
  (3001, 'SW', '1234567'),   -- DFW → ORD  direct
  (4001, 'AA', '1234567'),   -- SFO → JFK  direct
  (5001, 'UA', '1234567');   -- ORD → SEA  direct
  
-- FLIGHT LEGS
-- (Number, Leg_no, Scheduled_dep_time, Scheduled_arr_time,
--  Departure_airport_code, Arrival_airport_code)
INSERT IGNORE INTO Flight_Leg
  (Number, Leg_no, Scheduled_dep_time, Scheduled_arr_time,
   Departure_airport_code, Arrival_airport_code) VALUES
  -- Flight 1001: DFW → SFO (non-stop)
  (1001, 1, '08:00:00', '10:30:00', 'DFW', 'SFO'),

  -- Flight 1002: DFW → LAX (leg 1 of connection)
  (1002, 1, '07:00:00', '09:00:00', 'DFW', 'LAX'),

  -- Flight 1003: LAX → SFO (leg 2 of connection, departs 2h after 1002 arrives)
  (1003, 1, '11:00:00', '12:15:00', 'LAX', 'SFO'),

  -- Flight 2001: DFW → ATL
  (2001, 1, '09:00:00', '12:30:00', 'DFW', 'ATL'),

  -- Flight 3001: DFW → ORD
  (3001, 1, '06:30:00', '09:45:00', 'DFW', 'ORD'),

  -- Flight 4001: SFO → JFK
  (4001, 1, '13:00:00', '21:30:00', 'SFO', 'JFK'),

  -- Flight 5001: ORD → SEA
  (5001, 1, '11:00:00', '13:30:00', 'ORD', 'SEA');
  
-- FARES
INSERT IGNORE INTO Fare (Number, Code, Amount, Restrictions) VALUES
  (1001, 'Y', 350.00, NULL),
  (1001, 'B', 250.00, '14-day advance'),
  (1002, 'Y', 180.00, NULL),
  (1003, 'Y', 120.00, NULL),
  (2001, 'Y', 280.00, NULL),
  (3001, 'Y', 220.00, NULL),
  (4001, 'Y', 420.00, NULL),
  (5001, 'Y', 310.00, NULL);

-- 7. LEG INSTANCES  (actual scheduled flights on specific dates)
INSERT IGNORE INTO Leg_Instance
  (Number, Leg_no, Instance_Date, No_of_avail_seats, Airplane_id) VALUES

  -- Flight 1001 (DFW→SFO) on three dates
  (1001, 1, '2025-10-01', 148, 'N101AA'),
  (1001, 1, '2025-10-02', 140, 'N101AA'),
  (1001, 1, '2025-10-03', 135, 'N202AA'),

  -- Flight 1002 (DFW→LAX) — connection leg 1
  (1002, 1, '2025-10-01', 175, 'N303UA'),
  (1002, 1, '2025-10-02', 170, 'N303UA'),

  -- Flight 1003 (LAX→SFO) — connection leg 2
  (1003, 1, '2025-10-01', 178, 'N505SW'),
  (1003, 1, '2025-10-02', 172, 'N505SW'),

  -- Flight 2001 (DFW→ATL)
  (2001, 1, '2025-10-01', 145, 'N404DL'),
  (2001, 1, '2025-10-02', 130, 'N404DL'),

  -- Flight 3001 (DFW→ORD)
  (3001, 1, '2025-10-01', 172, 'N505SW'),

  -- Flight 4001 (SFO→JFK)
  (4001, 1, '2025-10-01', 290, 'N202AA'),

  -- Flight 5001 (ORD→SEA)
  (5001, 1, '2025-10-01', 168, 'N606UA');
  
-- CUSTOMERS
INSERT IGNORE INTO Customer (Customer_ID, Customer_name, Cphone) VALUES
  (1, 'Alice Johnson',  '555-0101'),
  (2, 'Bob Smith',      '555-0102'),
  (3, 'Carol White',    '555-0103'),
  (4, 'David Brown',    '555-0104'),
  (5, 'Eve Martinez',   '555-0105');
  
-- RESERVATIONS
INSERT IGNORE INTO Reservation (Reservation_ID, Customer_ID) VALUES
  (101, 1),   -- Alice: DFW→SFO direct
  (102, 1),   -- Alice: second leg (same trip, booked separately or connection)
  (103, 2),   -- Bob:   DFW→ATL
  (104, 3),   -- Carol: DFW→SFO via LAX (connection)
  (105, 3),   -- Carol: LAX→SFO leg
  (106, 4),   -- David: DFW→ORD
  (107, 5);   -- Eve:   SFO→JFK
  
-- RESERVATION LEGS  (ties a reservation to a specific seat)
INSERT IGNORE INTO Reservation_Leg
  (Reservation_ID, Instance_Date, Number, Leg_no, Seat_no) VALUES
  -- Alice on flight 1001 leg 1 on 2025-10-01, seat 14A
  (101, '2025-10-01', 1001, 1, '14A'),

  -- Alice on flight 4001 (SFO→JFK) on 2025-10-01, seat 22B  (return trip demo)
  (102, '2025-10-01', 4001, 1, '22B'),

  -- Bob on flight 2001 (DFW→ATL) on 2025-10-01, seat 8C
  (103, '2025-10-01', 2001, 1, '8C'),

  -- Carol: DFW→LAX leg (flight 1002) on 2025-10-01, seat 5F
  (104, '2025-10-01', 1002, 1, '5F'),

  -- Carol: LAX→SFO leg (flight 1003) on 2025-10-01, seat 5F
  (105, '2025-10-01', 1003, 1, '5F'),

  -- David on flight 3001 (DFW→ORD) on 2025-10-01, seat 19D
  (106, '2025-10-01', 3001, 1, '19D'),

  -- Eve on flight 4001 (SFO→JFK) on 2025-10-01, seat 11A
  (107, '2025-10-01', 4001, 1, '11A');


-- DONE — quick sanity checks
SELECT 'Airports'     AS entity, COUNT(*) AS rows FROM Airport
UNION ALL
SELECT 'Flights',       COUNT(*) FROM Flight
UNION ALL
SELECT 'Flight Legs',   COUNT(*) FROM Flight_Leg
UNION ALL
SELECT 'Leg Instances', COUNT(*) FROM Leg_Instance
UNION ALL
SELECT 'Customers',     COUNT(*) FROM Customer
UNION ALL
SELECT 'Reservations',  COUNT(*) FROM Reservation
UNION ALL
SELECT 'Res. Legs',     COUNT(*) FROM Reservation_Leg;
