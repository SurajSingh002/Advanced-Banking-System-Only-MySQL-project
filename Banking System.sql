CREATE DATABASE banking_system;
USE banking_system;

CREATE TABLE customers (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE accounts (
    account_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_id INT,
    balance DECIMAL(12,2) CHECK (balance >= 0),
    account_type ENUM('SAVINGS','CURRENT'),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (customer_id)
    REFERENCES customers(customer_id)
);

CREATE TABLE transactions (
    txn_id INT PRIMARY KEY AUTO_INCREMENT,
    account_id INT,
    txn_type ENUM('DEPOSIT','WITHDRAW','TRANSFER'),
    amount DECIMAL(12,2),
    txn_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (account_id)
    REFERENCES accounts(account_id)
);

DELIMITER //

CREATE PROCEDURE deposit_money(
    IN acc_id INT,
    IN amt DECIMAL(12,2)
)
BEGIN
    START TRANSACTION;

    UPDATE accounts
    SET balance = balance + amt
    WHERE account_id = acc_id;

    INSERT INTO transactions(account_id, txn_type, amount)
    VALUES (acc_id, 'DEPOSIT', amt);

    COMMIT;
END //

DELIMITER ;

DELIMITER //

CREATE PROCEDURE withdraw_money(
    IN acc_id INT,
    IN amt DECIMAL(12,2)
)
BEGIN
    DECLARE curr_balance DECIMAL(12,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
    END;

    START TRANSACTION;

    SELECT balance INTO curr_balance
    FROM accounts
    WHERE account_id = acc_id
    FOR UPDATE;

    IF amt > curr_balance THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Insufficient Balance';
    END IF;

    UPDATE accounts
    SET balance = balance - amt
    WHERE account_id = acc_id;

    INSERT INTO transactions(account_id, txn_type, amount)
    VALUES (acc_id, 'WITHDRAW', amt);

    COMMIT;
END //

DELIMITER ;

DELIMITER //

CREATE PROCEDURE transfer_money(
    IN from_acc INT,
    IN to_acc INT,
    IN amt DECIMAL(12,2)
)
BEGIN
    DECLARE from_balance DECIMAL(12,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
    END;

    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    START TRANSACTION;

    SELECT balance INTO from_balance
    FROM accounts
    WHERE account_id = from_acc
    FOR UPDATE;

    IF amt > from_balance THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Not enough balance';
    END IF;

    UPDATE accounts
    SET balance = balance - amt
    WHERE account_id = from_acc;

    UPDATE accounts
    SET balance = balance + amt
    WHERE account_id = to_acc;

    INSERT INTO transactions(account_id, txn_type, amount)
    VALUES (from_acc, 'TRANSFER', amt);

    COMMIT;
END //

DELIMITER ;

CREATE VIEW customer_balance_view AS
SELECT 
    c.name,
    a.account_id,
    a.balance
FROM customers c
JOIN accounts a
ON c.customer_id = a.customer_id;

CREATE INDEX idx_account_id
ON accounts(account_id);

INSERT INTO customers (name, email) VALUES
('Suraj Singh','suraj@gmail.com'),
('Rahul Kumar','rahul@gmail.com'),
('Amit Sharma','amit@gmail.com'),
('Priya Verma','priya@gmail.com'),
('Neha Gupta','neha@gmail.com'),
('Rohit Yadav','rohit@gmail.com'),
('Anjali Mehta','anjali@gmail.com'),
('Vikas Singh','vikas@gmail.com'),
('Pooja Patel','pooja@gmail.com'),
('Arjun Malhotra','arjun@gmail.com');

INSERT INTO accounts (customer_id, balance, account_type) VALUES
(1,15000.00,'SAVINGS'),
(2,12000.00,'CURRENT'),
(3,18000.00,'SAVINGS'),
(4,9000.00,'SAVINGS'),
(5,20000.00,'CURRENT'),
(6,11000.00,'SAVINGS'),
(7,25000.00,'CURRENT'),
(8,8000.00,'SAVINGS'),
(9,17000.00,'CURRENT'),
(10,14000.00,'SAVINGS');

CALL deposit_money(1,2000.00);
CALL withdraw_money(2,1000.00);
CALL transfer_money(3,4,3000.00);

SELECT * FROM customers;
SELECT * FROM accounts;
SELECT * FROM transactions;
SELECT * FROM customer_balance_view;