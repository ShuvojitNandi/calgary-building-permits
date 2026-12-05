CREATE VIEW rpt.Permits AS
SELECT PermitKey, PermitNum, AppliedDate, IssuedDate, CompletedDate,
       StatusKey, PermitTypeKey, UseKey, WorkKey, CommunityKey,
       HousingUnits, EstProjectCost, TotalSqFt, Latitude, Longitude,
       DaysToIssue, DaysToComplete, IsIssued, IsCostSuspect, IsValueEligible
FROM dbo.FactPermit;
GO
CREATE VIEW rpt.Dates AS
SELECT [Date], [Year], [Quarter], [MonthNum], [MonthName], [YearMonth], [DayOfYear]
FROM dbo.DimDate;
GO
CREATE VIEW rpt.Statuses AS
SELECT StatusKey, [Status], StatusGroup FROM dbo.DimStatus;
GO
CREATE VIEW rpt.PermitTypes AS
SELECT PermitTypeKey, PermitType, PermitTypeMapped FROM dbo.DimPermitType;
GO
CREATE VIEW rpt.Uses AS
SELECT UseKey, PermitClassGroup, PermitClass, PermitClassMapped, SectorGroup FROM dbo.DimUse;
GO
CREATE VIEW rpt.Works AS
SELECT WorkKey, WorkClass, WorkClassGroup, WorkClassMapped FROM dbo.DimWork;
GO
CREATE VIEW rpt.Communities AS
SELECT CommunityKey, CommunityCode, CommunityName FROM dbo.DimCommunity;
GO