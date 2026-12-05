CREATE OR ALTER VIEW rpt.PermitsFlat AS
SELECT f.PermitNum, f.AppliedDate, f.IssuedDate, f.CompletedDate,
       s.[Status], s.StatusGroup, pt.PermitType, pt.PermitTypeMapped,
       u.PermitClassGroup, u.SectorGroup, w.WorkClassMapped, c.CommunityName,
       f.HousingUnits, f.EstProjectCost, f.DaysToIssue, f.DaysToComplete,
       f.IsIssued, f.IsValueEligible
FROM dbo.FactPermit f
JOIN dbo.DimStatus s ON s.StatusKey = f.StatusKey
JOIN dbo.DimPermitType pt ON pt.PermitTypeKey = f.PermitTypeKey
JOIN dbo.DimUse u ON u.UseKey = f.UseKey
JOIN dbo.DimWork w ON w.WorkKey = f.WorkKey
JOIN dbo.DimCommunity c ON c.CommunityKey = f.CommunityKey;
GO
CREATE OR ALTER VIEW rpt.WeeklySummary AS
WITH dt AS (SELECT MAX(IssuedDate) AS DataThrough FROM dbo.FactPermit),
last7 AS (
    SELECT COUNT(*) AS Permits,
           SUM(CASE WHEN f.IsValueEligible = 1 THEN f.EstProjectCost END) AS PermitValue
    FROM dbo.FactPermit f CROSS JOIN dt
    WHERE f.IssuedDate > DATEADD(DAY, -7, dt.DataThrough) AND f.IssuedDate <= dt.DataThrough
),
prior8 AS (
    SELECT COUNT(*) / 8.0 AS AvgWeekly
    FROM dbo.FactPermit f CROSS JOIN dt
    WHERE f.IssuedDate > DATEADD(DAY, -63, dt.DataThrough) AND f.IssuedDate <= DATEADD(DAY, -7, dt.DataThrough)
)
SELECT dt.DataThrough,
       l.Permits AS PermitsLast7Days,
       l.PermitValue AS ValueLast7Days,
       CAST(p.AvgWeekly AS DECIMAL(10,1)) AS AvgWeeklyPermitsPrior8Weeks,
       CAST(l.Permits / NULLIF(p.AvgWeekly, 0) AS DECIMAL(10,2)) AS SpikeRatio,
       (SELECT MAX(LoggedAtUtc) FROM dbo.LoadLog WHERE Step = 'Model load') AS LastLoadUtc
FROM dt CROSS JOIN last7 l CROSS JOIN prior8 p;
GO
CREATE OR ALTER PROCEDURE rpt.usp_MonthlyPermitSummary @Year INT, @Month INT
AS
BEGIN
    SET NOCOUNT ON;
    WITH base AS (
        SELECT u.SectorGroup, YEAR(f.IssuedDate) AS Yr,
               COUNT(*) AS Permits,
               SUM(CASE WHEN f.IsValueEligible = 1 THEN f.EstProjectCost END) AS PermitValue,
               SUM(CASE WHEN pt.PermitTypeMapped = 'Building' THEN f.HousingUnits END) AS Homes
        FROM dbo.FactPermit f
        JOIN dbo.DimUse u ON u.UseKey = f.UseKey
        JOIN dbo.DimPermitType pt ON pt.PermitTypeKey = f.PermitTypeKey
        WHERE f.IsIssued = 1
          AND MONTH(f.IssuedDate) = @Month
          AND YEAR(f.IssuedDate) IN (@Year, @Year - 1)
        GROUP BY u.SectorGroup, YEAR(f.IssuedDate)
    ),
    agg AS (
        SELECT SectorGroup,
               SUM(CASE WHEN Yr = @Year THEN Permits ELSE 0 END) AS Permits,
               SUM(CASE WHEN Yr = @Year THEN PermitValue END) AS PermitValue,
               SUM(CASE WHEN Yr = @Year THEN Homes END) AS Homes,
               SUM(CASE WHEN Yr = @Year - 1 THEN Permits ELSE 0 END) AS PriorYearPermits,
               SUM(CASE WHEN Yr = @Year - 1 THEN PermitValue END) AS PriorYearValue
        FROM base GROUP BY SectorGroup
    )
    SELECT SectorGroup, Permits, PermitValue, Homes, PriorYearPermits, PriorYearValue
    FROM agg ORDER BY SectorGroup;
END;
GO