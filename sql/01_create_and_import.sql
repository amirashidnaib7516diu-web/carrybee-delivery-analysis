-- CarryBee delivery analysis: create the database and import the four files
-- MySQL 8.0. The Excel files are used in CSV form for the import.
-- Start the client with:  mysql --local-infile=1 -u root -p
-- Change the four file paths below to the folder that holds the CSV files.

CREATE DATABASE IF NOT EXISTS carrybee CHARACTER SET utf8mb4;
USE carrybee;

DROP TABLE IF EXISTS order_logs;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS delivery_men;
DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
    id      INT PRIMARY KEY,
    name    VARCHAR(50)  NOT NULL,
    address VARCHAR(150) NOT NULL
);

CREATE TABLE delivery_men (
    id           INT PRIMARY KEY,
    name         VARCHAR(50) NOT NULL,
    working_area VARCHAR(50) NOT NULL,
    joining_date DATETIME    NOT NULL
);

CREATE TABLE orders (
    order_id            INT PRIMARY KEY,
    order_status        VARCHAR(20) NOT NULL,
    customer_id         INT         NOT NULL,
    delivery_man_id     INT         NOT NULL,
    pickup_city         VARCHAR(50) NOT NULL,
    delivery_city       VARCHAR(50) NOT NULL,
    order_pickup_date   DATETIME    NOT NULL,
    order_delivery_date DATETIME    NOT NULL,
    FOREIGN KEY (customer_id)     REFERENCES customers (id),
    FOREIGN KEY (delivery_man_id) REFERENCES delivery_men (id)
);

CREATE TABLE order_logs (
    id                INT PRIMARY KEY,
    order_id          INT          NOT NULL,
    current_status    VARCHAR(40)  NOT NULL,
    description       VARCHAR(255) NOT NULL,
    city              VARCHAR(50)  NOT NULL,
    log_creation_time DATETIME     NOT NULL,
    log_update_time   DATETIME     NOT NULL,
    FOREIGN KEY (order_id) REFERENCES orders (order_id)
);

LOAD DATA LOCAL INFILE 'C:/carrybee/customers.csv' INTO TABLE customers
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\r\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/carrybee/delivery_men.csv' INTO TABLE delivery_men
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\r\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/carrybee/orders.csv' INTO TABLE orders
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\r\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/carrybee/order_logs.csv' INTO TABLE order_logs
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\r\n' IGNORE 1 LINES;
