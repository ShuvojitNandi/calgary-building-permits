USE CalgaryPermits;
GO
CREATE TABLE dbo.DimDate (
    [Date] DATE NOT NULL PRIMARY KEY,
    [Year] INT NOT NULL, [Quarter] INT NOT NULL, [MonthNum] INT NOT NULL,
    [MonthName] NVARCHAR(20) NOT NULL, [YearMonth] CHAR(7) NOT NULL, [DayOfYear] INT NOT NULL
);
CREATE TABLE dbo.DimStatus (
    StatusKey INT IDENTITY(1,1) PRIMARY KEY,
    [Status] NVARCHAR(100) NOT NULL UNIQUE,
    StatusGroup NVARCHAR(50) NOT NULL
);
CREATE TABLE dbo.DimPermitType (
    PermitTypeKey INT IDENTITY(1,1) PRIMARY KEY,
    PermitType NVARCHAR(100) NOT NULL,
    PermitTypeMapped NVARCHAR(100) NOT NULL,
    CONSTRAINT UQ_DimPermitType UNIQUE (PermitType, PermitTypeMapped)
);
CREATE TABLE dbo.DimUse (
    UseKey INT IDENTITY(1,1) PRIMARY KEY,
    PermitClassGroup NVARCHAR(100) NOT NULL,
    PermitClass NVARCHAR(200) NOT NULL,
    PermitClassMapped NVARCHAR(100) NOT NULL,
    SectorGroup NVARCHAR(50) NOT NULL,
    CONSTRAINT UQ_DimUse UNIQUE (PermitClassGroup, PermitClass, PermitClassMapped)
);
CREATE TABLE dbo.DimWork (
    WorkKey INT IDENTITY(1,1) PRIMARY KEY,
    WorkClass NVARCHAR(100) NOT NULL,
    WorkClassGroup NVARCHAR(100) NOT NULL,
    WorkClassMapped NVARCHAR(100) NOT NULL,
    CONSTRAINT UQ_DimWork UNIQUE (WorkClass, WorkClassGroup, WorkClassMapped)
);
CREATE TABLE dbo.DimCommunity (
    CommunityKey INT IDENTITY(1,1) PRIMARY KEY,
    CommunityCode NVARCHAR(50) NOT NULL,
    CommunityName NVARCHAR(200) NOT NULL,
    CONSTRAINT UQ_DimCommunity UNIQUE (CommunityCode, CommunityName)
);
CREATE TABLE dbo.FactPermit (
    PermitKey INT IDENTITY(1,1) PRIMARY KEY,
    PermitNum NVARCHAR(50) NOT NULL UNIQUE,
    AppliedDate DATE NOT NULL,
    IssuedDate DATE NULL,
    CompletedDate DATE NULL,
    StatusKey INT NOT NULL REFERENCES dbo.DimStatus(StatusKey),
    PermitTypeKey INT NOT NULL REFERENCES dbo.DimPermitType(PermitTypeKey),
    UseKey INT NOT NULL REFERENCES dbo.DimUse(UseKey),
    WorkKey INT NOT NULL REFERENCES dbo.DimWork(WorkKey),
    CommunityKey INT NOT NULL REFERENCES dbo.DimCommunity(CommunityKey),
    HousingUnits INT NULL,
    EstProjectCost DECIMAL(14,2) NULL,
    TotalSqFt DECIMAL(12,2) NULL,
    Latitude DECIMAL(9,6) NULL,
    Longitude DECIMAL(9,6) NULL,
    DaysToIssue INT NULL,
    DaysToComplete INT NULL,
    IsIssued BIT NOT NULL,
    IsCostSuspect BIT NOT NULL,
    IsValueEligible BIT NOT NULL,
    LoadedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
);
GO