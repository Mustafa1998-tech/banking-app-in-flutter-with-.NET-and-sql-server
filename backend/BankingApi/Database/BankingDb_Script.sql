-- Create the Banking database
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = 'BankingDB')
BEGIN
    CREATE DATABASE BankingDB;
    PRINT 'Database BankingDB created successfully.';
END
ELSE
BEGIN
    PRINT 'Database BankingDB already exists.';
END
GO

USE BankingDB;
GO

-- Create Users table
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Users')
BEGIN
    CREATE TABLE Users (
        UserId INT IDENTITY(1,1) PRIMARY KEY,
        Username NVARCHAR(50) NOT NULL UNIQUE,
        Email NVARCHAR(100) NOT NULL UNIQUE,
        PasswordHash NVARCHAR(255) NOT NULL,
        FirstName NVARCHAR(50) NOT NULL,
        LastName NVARCHAR(50) NOT NULL,
        PhoneNumber NVARCHAR(20),
        DateOfBirth DATE NOT NULL,
        Address NVARCHAR(255),
        City NVARCHAR(100),
        Country NVARCHAR(100),
        PostalCode NVARCHAR(20),
        IsActive BIT DEFAULT 1,
        LastLoginDate DATETIME,
        CreatedAt DATETIME DEFAULT GETDATE(),
        UpdatedAt DATETIME DEFAULT GETDATE()
    );
    PRINT 'Users table created successfully.';
END
ELSE
BEGIN
    PRINT 'Users table already exists.';
END
GO

-- Create Accounts table
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Accounts')
BEGIN
    CREATE TABLE Accounts (
        AccountId INT IDENTITY(1,1) PRIMARY KEY,
        UserId INT NOT NULL,
        AccountNumber NVARCHAR(20) NOT NULL UNIQUE,
        AccountType NVARCHAR(20) NOT NULL, -- Checking, Savings, Credit, etc.
        Balance DECIMAL(18, 2) NOT NULL DEFAULT 0.00,
        Currency NVARCHAR(3) DEFAULT 'USD',
        IsActive BIT DEFAULT 1,
        CreatedAt DATETIME DEFAULT GETDATE(),
        UpdatedAt DATETIME DEFAULT GETDATE(),
        FOREIGN KEY (UserId) REFERENCES Users(UserId)
    );
    PRINT 'Accounts table created successfully.';
END
ELSE
BEGIN
    PRINT 'Accounts table already exists.';
END
GO

-- Create Transactions table
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Transactions')
BEGIN
    CREATE TABLE Transactions (
        TransactionId INT IDENTITY(1,1) PRIMARY KEY,
        SourceAccountId INT,
        DestinationAccountId INT,
        Amount DECIMAL(18, 2) NOT NULL,
        TransactionType NVARCHAR(20) NOT NULL, -- Deposit, Withdrawal, Transfer, Bill Payment, etc.
        Description NVARCHAR(255),
        Status NVARCHAR(20) DEFAULT 'Completed', -- Pending, Completed, Failed
        TransactionDate DATETIME DEFAULT GETDATE(),
        ReferenceNumber NVARCHAR(50) UNIQUE,
        FOREIGN KEY (SourceAccountId) REFERENCES Accounts(AccountId),
        FOREIGN KEY (DestinationAccountId) REFERENCES Accounts(AccountId)
    );
    PRINT 'Transactions table created successfully.';
END
ELSE
BEGIN
    PRINT 'Transactions table already exists.';
END
GO

-- Create Beneficiaries table
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Beneficiaries')
BEGIN
    CREATE TABLE Beneficiaries (
        BeneficiaryId INT IDENTITY(1,1) PRIMARY KEY,
        UserId INT NOT NULL,
        AccountNumber NVARCHAR(20) NOT NULL,
        Nickname NVARCHAR(50) NOT NULL,
        BankName NVARCHAR(100),
        IsActive BIT DEFAULT 1,
        CreatedAt DATETIME DEFAULT GETDATE(),
        FOREIGN KEY (UserId) REFERENCES Users(UserId)
    );
    PRINT 'Beneficiaries table created successfully.';
END
ELSE
BEGIN
    PRINT 'Beneficiaries table already exists.';
END
GO

-- Create Cards table
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Cards')
BEGIN
    CREATE TABLE Cards (
        CardId INT IDENTITY(1,1) PRIMARY KEY,
        UserId INT NOT NULL,
        AccountId INT NOT NULL,
        CardNumber NVARCHAR(19) NOT NULL,
        CardHolderName NVARCHAR(100) NOT NULL,
        ExpiryDate DATE NOT NULL,
        CVV NVARCHAR(4) NOT NULL,
        CardType NVARCHAR(20) NOT NULL, -- Debit, Credit, etc.
        IsActive BIT DEFAULT 1,
        DailyLimit DECIMAL(18, 2) DEFAULT 5000.00,
        CreatedAt DATETIME DEFAULT GETDATE(),
        FOREIGN KEY (UserId) REFERENCES Users(UserId),
        FOREIGN KEY (AccountId) REFERENCES Accounts(AccountId)
    );
    PRINT 'Cards table created successfully.';
END
ELSE
BEGIN
    PRINT 'Cards table already exists.';
END
GO

-- Create AuditLogs table
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'AuditLogs')
BEGIN
    CREATE TABLE AuditLogs (
        LogId INT IDENTITY(1,1) PRIMARY KEY,
        UserId INT,
        Action NVARCHAR(50) NOT NULL,
        TableName NVARCHAR(50) NOT NULL,
        RecordId INT,
        OldValues NVARCHAR(MAX),
        NewValues NVARCHAR(MAX),
        IpAddress NVARCHAR(50),
        UserAgent NVARCHAR(255),
        CreatedAt DATETIME DEFAULT GETDATE(),
        FOREIGN KEY (UserId) REFERENCES Users(UserId)
    );
    PRINT 'AuditLogs table created successfully.';
END
ELSE
BEGIN
    PRINT 'AuditLogs table already exists.';
END
GO

-- Create indexes for better performance
IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_Users_Email')
BEGIN
    CREATE INDEX IX_Users_Email ON Users(Email);
    PRINT 'Index IX_Users_Email created successfully.';
END

IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_Transactions_AccountId')
BEGIN
    CREATE INDEX IX_Transactions_SourceAccountId ON Transactions(SourceAccountId);
    CREATE INDEX IX_Transactions_DestinationAccountId ON Transactions(DestinationAccountId);
    CREATE INDEX IX_Transactions_TransactionDate ON Transactions(TransactionDate);
    PRINT 'Transaction indexes created successfully.';
END
GO

-- Seed initial data
PRINT 'Seeding initial data...';

-- Insert sample users
IF NOT EXISTS (SELECT 1 FROM Users WHERE Username = 'admin')
BEGIN
    INSERT INTO Users (Username, Email, PasswordHash, FirstName, LastName, PhoneNumber, DateOfBirth, Address, City, Country, PostalCode, IsActive)
    VALUES 
    ('admin', 'admin@bankingapp.com', '$2a$11$8J1XJvX7X3X5X7X9XbXcXdXfXhXjXkXlXmXoXpXqXrXsXtXuXvXwXxXyXzX', 'Admin', 'User', '+1234567890', '1990-01-01', '123 Admin St', 'New York', 'USA', '10001', 1),
    ('john.doe', 'john.doe@example.com', '$2a$11$8J1XJvX7X3X5X7X9XbXcXdXfXhXjXkXlXmXoXpXqXrXsXtXuXvXwXxXyXzX', 'John', 'Doe', '+1987654321', '1985-05-15', '456 Main St', 'Los Angeles', 'USA', '90001', 1),
    ('jane.smith', 'jane.smith@example.com', '$2a$11$8J1XJvX7X3X5X7X9XbXcXdXfXhXjXkXlXmXoXpXqXrXsXtXuXvXwXxXyXzX', 'Jane', 'Smith', '+16505551234', '1988-08-20', '789 Oak Ave', 'Chicago', 'USA', '60601', 1);
    
    PRINT 'Sample users inserted successfully.';
END
ELSE
BEGIN
    PRINT 'Sample users already exist.';
END
GO

-- Insert sample accounts
IF NOT EXISTS (SELECT 1 FROM Accounts WHERE AccountNumber = '1000000001')
BEGIN
    DECLARE @adminId INT, @johnId INT, @janeId INT;
    
    SELECT @adminId = UserId FROM Users WHERE Username = 'admin';
    SELECT @johnId = UserId FROM Users WHERE Username = 'john.doe';
    SELECT @janeId = UserId FROM Users WHERE Username = 'jane.smith';
    
    -- Insert accounts
    INSERT INTO Accounts (UserId, AccountNumber, AccountType, Balance, Currency)
    VALUES 
    (@adminId, '1000000001', 'Savings', 10000.00, 'USD'),
    (@adminId, '1000000002', 'Checking', 5000.00, 'USD'),
    (@johnId, '1000000003', 'Checking', 7500.00, 'USD'),
    (@janeId, '1000000004', 'Savings', 12500.00, 'USD'),
    (@janeId, '1000000005', 'Checking', 3000.00, 'USD');
    
    PRINT 'Sample accounts inserted successfully.';
    
    -- Insert sample transactions
    DECLARE @adminAccount1 INT, @adminAccount2 INT, @johnAccount INT, @janeAccount1 INT, @janeAccount2 INT;
    
    SELECT @adminAccount1 = AccountId FROM Accounts WHERE AccountNumber = '1000000001';
    SELECT @adminAccount2 = AccountId FROM Accounts WHERE AccountNumber = '1000000002';
    SELECT @johnAccount = AccountId FROM Accounts WHERE AccountNumber = '1000000003';
    SELECT @janeAccount1 = AccountId FROM Accounts WHERE AccountNumber = '1000000004';
    SELECT @janeAccount2 = AccountId FROM Accounts WHERE AccountNumber = '1000000005';
    
    -- Generate sample transactions
    DECLARE @i INT = 1;
    DECLARE @date DATETIME = DATEADD(DAY, -30, GETDATE());
    
    WHILE @i <= 100
    BEGIN
        INSERT INTO Transactions (SourceAccountId, DestinationAccountId, Amount, TransactionType, Description, TransactionDate, ReferenceNumber)
        VALUES 
        (
            CASE WHEN @i % 3 = 0 THEN @adminAccount1 
                 WHEN @i % 3 = 1 THEN @johnAccount 
                 ELSE @janeAccount1 
            END,
            CASE WHEN @i % 2 = 0 THEN @janeAccount2 
                 ELSE @adminAccount2 
            END,
            ROUND(RAND() * 1000 + 10, 2),
            CASE WHEN @i % 5 = 0 THEN 'Deposit' 
                 WHEN @i % 5 = 1 THEN 'Withdrawal' 
                 ELSE 'Transfer' 
            END,
            'Transaction ' + CAST(@i AS NVARCHAR(10)),
            DATEADD(HOUR, @i, @date),
            'REF' + RIGHT('0000000000' + CAST(@i AS NVARCHAR(10)), 10)
        );
        
        SET @i = @i + 1;
    END;
    
    PRINT 'Sample transactions inserted successfully.';
    
    -- Insert sample cards
    INSERT INTO Cards (UserId, AccountId, CardNumber, CardHolderName, ExpiryDate, CVV, CardType, IsActive)
    VALUES 
    (@adminId, @adminAccount1, '4111111111111111', 'ADMIN USER', DATEADD(YEAR, 3, GETDATE()), '123', 'Debit', 1),
    (@johnId, @johnAccount, '5555555555554444', 'JOHN DOE', DATEADD(YEAR, 2, GETDATE()), '456', 'Credit', 1),
    (@janeId, @janeAccount1, '4012888888881881', 'JANE SMITH', DATEADD(YEAR, 4, GETDATE()), '789', 'Debit', 1);
    
    PRINT 'Sample cards inserted successfully.';
    
    -- Insert sample beneficiaries
    INSERT INTO Beneficiaries (UserId, AccountNumber, Nickname, BankName, IsActive)
    VALUES 
    (@adminId, '1000000003', 'John\'s Account', 'Banking App', 1),
    (@adminId, '1000000004', 'Jane\'s Savings', 'Banking App', 1),
    (@johnId, '1000000001', 'Admin Main', 'Banking App', 1),
    (@janeId, '1000000003', 'John\'s Checking', 'Banking App', 1);
    
    PRINT 'Sample beneficiaries inserted successfully.';
END
ELSE
BEGIN
    PRINT 'Sample data already exists.';
END
GO

PRINT 'Database setup completed successfully.';
