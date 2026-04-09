CREATE DATABASE Bankingsystem;
USE Bankingsystem;
CREATE TABLE Customer (
customer_id INT PRIMARY KEY AUTO_INCREMENT,
first_name VARCHAR(50) NOT NULL,
last_name VARCHAR(50) NOT NULL,
date_of_birth DATE NOT NULL,
email VARCHAR(100) UNIQUE NOT NULL,
phone VARCHAR(20) NOT NULL,
address TEXT,
registration_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE Account (
account_id INT PRIMARY KEY AUTO_INCREMENT,
customer_id INT NOT NULL,
account_type ENUM('Savings', 'Checking', 'Fixed Deposit') NOT NULL,
balance DECIMAL(15,2) DEFAULT 0.00 CHECK (balance >= 0),
currency CHAR(3) DEFAULT 'EUR',
opening_date DATE NOT NULL,
status ENUM('Active', 'Closed', 'Frozen') DEFAULT 'Active',
FOREIGN KEY (customer_id) REFERENCES Customer(customer_id) ON DELETE CASCADE
);
CREATE TABLE Transaction (
transaction_id INT PRIMARY KEY AUTO_INCREMENT,
account_id INT NOT NULL,
transaction_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
amount DECIMAL(15,2) NOT NULL CHECK (amount > 0),
transaction_type ENUM('Deposit', 'Withdrawal', 'Transfer') NOT NULL,
description TEXT,
reference_account INT NULL,
FOREIGN KEY (account_id) REFERENCES Account(account_id) ON DELETE CASCADE,
FOREIGN KEY (reference_account) REFERENCES Account(account_id) ON DELETE SET NULL
);
CREATE TABLE Loan (
loan_id INT PRIMARY KEY AUTO_INCREMENT,
customer_id INT NOT NULL,
loan_amount DECIMAL(15,2) NOT NULL CHECK (loan_amount > 0),
interest_rate DECIMAL(5,2) NOT NULL,
start_date DATE NOT NULL,
end_date DATE NOT NULL,
remaining_balance DECIMAL(15,2) NOT NULL,
status ENUM('Active', 'Paid', 'Defaulted') DEFAULT 'Active',
FOREIGN KEY (customer_id) REFERENCES Customer(customer_id) ON DELETE CASCADE,
CHECK (end_date > start_date)
);
CREATE TABLE Loan_Payment (
payment_id INT PRIMARY KEY AUTO_INCREMENT,
loan_id INT NOT NULL,
payment_date DATE NOT NULL,
amount_paid DECIMAL(15,2) NOT NULL CHECK (amount_paid > 0),
interest_paid DECIMAL(15,2) NOT NULL,
principal_paid DECIMAL(15,2) NOT NULL,
FOREIGN KEY (loan_id) REFERENCES Loan(loan_id) ON DELETE CASCADE
);
INSERT INTO Customer (first_name, last_name, date_of_birth, email, phone, address) VALUES
('John', 'Doe', '1985-04-12', 'john.doe@email.com', '1234567890', '123 Main St, Frankfurt'),
('Jane', 'Smith', '1990-07-22', 'jane.smith@email.com', '0987654321', '456 Oak Ave, Berlin'),
('Alice', 'Brown', '1975-11-03', 'alice.b@email.com', '1122334455', '789 Pine Rd, Hamburg');
INSERT INTO Account (customer_id, account_type, balance, currency, opening_date, status) VALUES
(1, 'Savings', 5000.00, 'EUR', '2023-01-10', 'Active'),
(1, 'Checking', 1200.00, 'EUR', '2023-01-10', 'Active'),
(2, 'Savings', 10000.00, 'EUR', '2023-02-15', 'Active'),
(3, 'Checking', 300.00, 'EUR', '2023-03-20', 'Active');
INSERT INTO Transaction (account_id, amount, transaction_type, description, reference_account) VALUES
(1, 500.00, 'Deposit', 'Salary deposit', NULL),
(1, 100.00, 'Withdrawal', 'ATM cash', NULL),
(2, 200.00, 'Transfer', 'To savings', 1),
(3, 1500.00, 'Deposit', 'Bonus', NULL),
(4, 50.00, 'Withdrawal', 'Coffee shop', NULL);
INSERT INTO Loan (customer_id, loan_amount, interest_rate, start_date, end_date, remaining_balance, status) VALUES
(1, 20000.00, 5.50, '2023-05-01', '2028-05-01', 18000.00, 'Active'),
(2, 50000.00, 4.20, '2023-06-15', '2033-06-15', 48000.00, 'Active');
INSERT INTO Loan_Payment (loan_id, payment_date, amount_paid, interest_paid, principal_paid) VALUES
(1, '2023-06-01', 500.00, 90.00, 410.00),
(1, '2023-07-01', 500.00, 88.00, 412.00),
(2, '2023-07-15', 800.00, 175.00, 625.00);

INSERT INTO Customer (first_name, last_name, date_of_birth, email, phone, address) VALUES 
('Robert', 'Lee', '1988-09-09', 'robert.lee@email.com', '5551234567', '789 New St, Berlin');

UPDATE Account SET balance = balance + 200 WHERE account_id = 4;

insert into Account (customer_id, account_type, balance, currency, opening_date, status) VALUES
(4, 'Savings', 55000.00, 'EUR', '2023-01-10', 'Active');

SELECT c.first_name, c.last_name, a.account_type, a.balance
FROM Customer c JOIN Account a ON c.customer_id = a.customer_id;

SELECT c.first_name, l.loan_amount, l.remaining_balance
FROM Customer c JOIN Loan l ON c.customer_id = l.customer_id
WHERE l.status = 'Active';

SELECT c.first_name, c.last_name, l.loan_amount, l.remaining_balance, l.status
FROM Customer c JOIN Loan l ON c.customer_id = l.customer_id WHERE l.status = 'Active';

SELECT a.account_id, 
       COUNT(t.transaction_id) AS transaction_count, 
       SUM(CASE WHEN t.transaction_type = 'Deposit' THEN t.amount ELSE 0 END) AS total_deposits,
       SUM(CASE WHEN t.transaction_type = 'Withdrawal' THEN t.amount ELSE 0 END) AS total_withdrawals
FROM Account a LEFT JOIN Transaction t ON a.account_id = t.account_id
WHERE MONTH(t.transaction_date) = MONTH(CURRENT_DATE) 
  AND YEAR(t.transaction_date) = YEAR(CURRENT_DATE)
GROUP BY a.account_id;

SELECT l.loan_id, 
       l.loan_amount, 
       COALESCE(SUM(lp.amount_paid), 0) AS total_paid,
       (l.loan_amount - COALESCE(SUM(lp.amount_paid), 0)) AS outstanding
FROM Loan l
LEFT JOIN Loan_Payment lp ON l.loan_id = lp.loan_id
GROUP BY l.loan_id;

SELECT c.customer_id, c.first_name, c.last_name, a.account_id, a.balance
FROM Customer c JOIN Account a ON c.customer_id = a.customer_id
WHERE a.balance < 500 AND a.status = 'Active';

DELIMITER $$
CREATE PROCEDURE TransferMoney(IN from_acc INT, IN to_acc INT, IN transfer_amount DECIMAL(15,2))
BEGIN
    DECLARE from_balance DECIMAL(15,2);
    START TRANSACTION;
    SELECT balance INTO from_balance FROM Account WHERE account_id = from_acc FOR UPDATE;
    IF from_balance >= transfer_amount THEN
        UPDATE Account SET balance = balance - transfer_amount WHERE account_id = from_acc;
        UPDATE Account SET balance = balance + transfer_amount WHERE account_id = to_acc;
        INSERT INTO Transaction (account_id, amount, transaction_type, description, reference_account)
        VALUES (from_acc, transfer_amount, 'Transfer', CONCAT('Transfer to ', to_acc), to_acc);
        INSERT INTO Transaction (account_id, amount, transaction_type, description, reference_account)
        VALUES (to_acc, transfer_amount, 'Deposit', CONCAT('Transfer from ', from_acc), from_acc);
        COMMIT;
    ELSE
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient balance';
    END IF;
END$$


SELECT c.customer_id, c.first_name, c.last_name, SUM(a.balance) AS total_balance FROM Customer c 
LEFT JOIN Account a ON c.customer_id = a.customer_id GROUP BY c.customer_id;

SELECT * FROM Account;


