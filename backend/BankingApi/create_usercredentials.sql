-- Check if UserCredentials table exists and create it if not
IF NOT EXISTS (SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_NAME = 'UserCredentials')
BEGIN
    CREATE TABLE [UserCredentials] (
        [Id] INT NOT NULL IDENTITY,
        [UserId] INT NOT NULL,
        [PasswordHash] NVARCHAR(200) NOT NULL,
        [PasswordSalt] NVARCHAR(200) NOT NULL,
        [CreatedAt] DATETIME2 NOT NULL,
        [UpdatedAt] DATETIME2 NULL,
        CONSTRAINT [PK_UserCredentials] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_UserCredentials_Users_UserId] FOREIGN KEY ([UserId]) REFERENCES [Users] ([Id]) ON DELETE CASCADE
    );
    
    CREATE UNIQUE INDEX [IX_UserCredentials_UserId] ON [UserCredentials] ([UserId]);
    
    PRINT 'UserCredentials table created successfully';
END
ELSE
BEGIN
    PRINT 'UserCredentials table already exists';
END
