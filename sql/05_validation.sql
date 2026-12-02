USE CalgaryPermits;
GO
-- 1. Row counts (expect 238975 on all three)
SELECT (SELECT COUNT(*) FROM stg.BuildingPermits) AS StagingRows,
       (SELECT COUNT(DISTINCT permitnum) FROM stg.BuildingPermits) AS StagingDistinctPermits,
       (SELECT COUNT(*) FROM dbo.FactPermit) AS FactRows;

-- 2. Conversion failures: a value was present but didn't convert (expect all 0)
SELECT
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(applieddate)),'') IS NOT NULL AND TRY_CONVERT(DATE, LEFT(LTRIM(applieddate),10), 23) IS NULL THEN 1 ELSE 0 END) AS BadApplied,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(issueddate)),'') IS NOT NULL AND TRY_CONVERT(DATE, LEFT(LTRIM(issueddate),10), 23) IS NULL THEN 1 ELSE 0 END) AS BadIssued,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(completeddate)),'') IS NOT NULL AND TRY_CONVERT(DATE, LEFT(LTRIM(completeddate),10), 23) IS NULL THEN 1 ELSE 0 END) AS BadCompleted,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(estprojectcost)),'') IS NOT NULL AND TRY_CAST(estprojectcost AS FLOAT) IS NULL THEN 1 ELSE 0 END) AS BadCost
FROM stg.BuildingPermits;

-- 3. Total cost reconciles between staging and the model (the two should match)
SELECT
    (SELECT SUM(TRY_CAST(TRY_CAST(estprojectcost AS FLOAT) AS DECIMAL(14,2))) FROM stg.BuildingPermits) AS StagingTotalCost,
    (SELECT SUM(EstProjectCost) FROM dbo.FactPermit) AS FactTotalCost;

-- 4. Null counts (expect 24708 / 14307 / 19434)
SELECT SUM(CASE WHEN EstProjectCost IS NULL THEN 1 ELSE 0 END) AS NullCost,
       SUM(CASE WHEN IssuedDate IS NULL THEN 1 ELSE 0 END) AS NullIssued,
       SUM(CASE WHEN CompletedDate IS NULL THEN 1 ELSE 0 END) AS NullCompleted
FROM dbo.FactPermit;

-- 5. Date exceptions (expect 1 and 28), and bad day counts must not exist (expect 0)
SELECT SUM(CASE WHEN IssuedDate < AppliedDate THEN 1 ELSE 0 END) AS IssuedBeforeApplied,
       SUM(CASE WHEN CompletedDate < IssuedDate THEN 1 ELSE 0 END) AS CompletedBeforeIssued,
       SUM(CASE WHEN DaysToIssue < 0 OR DaysToComplete < 0 THEN 1 ELSE 0 END) AS NegativeDays
FROM dbo.FactPermit;

-- 6. Flags (expect 608 suspect-cost permits)
SELECT SUM(CAST(IsCostSuspect AS INT)) AS CostSuspect,
       SUM(CAST(IsValueEligible AS INT)) AS ValueEligible,
       SUM(CAST(IsIssued AS INT)) AS Issued
FROM dbo.FactPermit;

-- 7. Dimension sizes (expect 24 statuses and about 5 permit types)
SELECT 'DimStatus' AS Dim, COUNT(*) AS Rows FROM dbo.DimStatus
UNION ALL SELECT 'DimPermitType', COUNT(*) FROM dbo.DimPermitType
UNION ALL SELECT 'DimUse', COUNT(*) FROM dbo.DimUse
UNION ALL SELECT 'DimWork', COUNT(*) FROM dbo.DimWork
UNION ALL SELECT 'DimCommunity', COUNT(*) FROM dbo.DimCommunity;

-- 8. Status groups look right
SELECT StatusGroup, COUNT(*) AS Permits
FROM dbo.FactPermit f JOIN dbo.DimStatus s ON s.StatusKey = f.StatusKey
GROUP BY StatusGroup ORDER BY Permits DESC;