USE CalgaryPermits;
GO
CREATE OR ALTER PROCEDURE dbo.usp_LoadPermitModel
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. Clean and type the staging data
    IF OBJECT_ID('tempdb..#src') IS NOT NULL DROP TABLE #src;

    WITH t AS (
        SELECT
            NULLIF(LTRIM(RTRIM(permitnum)), '') AS permitnum,
            NULLIF(LTRIM(RTRIM(statuscurrent)), '') AS status,
            NULLIF(LTRIM(RTRIM(applieddate)), '') AS applieddate,
            NULLIF(LTRIM(RTRIM(issueddate)), '') AS issueddate,
            NULLIF(LTRIM(RTRIM(completeddate)), '') AS completeddate,
            NULLIF(LTRIM(RTRIM(permittype)), '') AS permittype,
            NULLIF(LTRIM(RTRIM(permittypemapped)), '') AS permittypemapped,
            NULLIF(LTRIM(RTRIM(permitclass)), '') AS permitclass,
            NULLIF(LTRIM(RTRIM(permitclassgroup)), '') AS permitclassgroup,
            NULLIF(LTRIM(RTRIM(permitclassmapped)), '') AS permitclassmapped,
            NULLIF(LTRIM(RTRIM(workclass)), '') AS workclass,
            NULLIF(LTRIM(RTRIM(workclassgroup)), '') AS workclassgroup,
            NULLIF(LTRIM(RTRIM(workclassmapped)), '') AS workclassmapped,
            NULLIF(LTRIM(RTRIM(communitycode)), '') AS communitycode,
            NULLIF(LTRIM(RTRIM(communityname)), '') AS communityname,
            NULLIF(LTRIM(RTRIM(housingunits)), '') AS housingunits,
            NULLIF(LTRIM(RTRIM(estprojectcost)), '') AS estprojectcost,
            NULLIF(LTRIM(RTRIM(totalsqft)), '') AS totalsqft,
            NULLIF(LTRIM(RTRIM(latitude)), '') AS latitude,
            NULLIF(LTRIM(RTRIM(longitude)), '') AS longitude
        FROM stg.BuildingPermits
    ),
    c AS (
        SELECT
            permitnum AS PermitNum,
            ISNULL(status, 'Unknown') AS [Status],
            TRY_CONVERT(DATE, LEFT(applieddate, 10), 23) AS AppliedDate,
            TRY_CONVERT(DATE, LEFT(issueddate, 10), 23) AS IssuedDate,
            TRY_CONVERT(DATE, LEFT(completeddate, 10), 23) AS CompletedDate,
            ISNULL(permittype, 'Unknown') AS PermitType,
            ISNULL(permittypemapped, 'Unknown') AS PermitTypeMapped,
            ISNULL(permitclassgroup, 'Unknown') AS PermitClassGroup,
            ISNULL(permitclass, 'Unknown') AS PermitClass,
            ISNULL(permitclassmapped, 'Unknown') AS PermitClassMapped,
            ISNULL(workclass, 'Unknown') AS WorkClass,
            ISNULL(workclassgroup, 'Unknown') AS WorkClassGroup,
            ISNULL(workclassmapped, 'Unknown') AS WorkClassMapped,
            ISNULL(communitycode, 'Unknown') AS CommunityCode,
            CASE WHEN communityname = 'Undefined' THEN 'UNIVERSITY DISTRICT' ELSE ISNULL(communityname, 'Unknown') END AS CommunityName,
            TRY_CAST(TRY_CAST(housingunits AS FLOAT) AS INT) AS HousingUnits,
            TRY_CAST(TRY_CAST(estprojectcost AS FLOAT) AS DECIMAL(14,2)) AS EstProjectCost,
            TRY_CAST(TRY_CAST(totalsqft AS FLOAT) AS DECIMAL(12,2)) AS TotalSqFt,
            TRY_CAST(TRY_CAST(latitude AS FLOAT) AS DECIMAL(9,6)) AS Latitude,
            TRY_CAST(TRY_CAST(longitude AS FLOAT) AS DECIMAL(9,6)) AS Longitude,
            ROW_NUMBER() OVER (PARTITION BY permitnum ORDER BY (SELECT NULL)) AS rn
        FROM t
        WHERE permitnum IS NOT NULL
    )
    SELECT * INTO #src FROM c WHERE rn = 1;

    -- 2. Add any new dimension values
    INSERT dbo.DimStatus ([Status], StatusGroup)
    SELECT DISTINCT s.[Status],
        CASE
            WHEN s.[Status] = 'Completed' THEN 'Completed'
            WHEN s.[Status] IN ('Issued Permit','Final Phase','Work Restarted','Re-instated','Pre Backfill Phase','Pre Board Phase') THEN 'Active'
            WHEN s.[Status] IN ('Cancelled','Expired','Refused','File Closed','Suspended-Expired') THEN 'Closed'
            ELSE 'Pre-issuance / in review'
        END
    FROM #src s
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DimStatus d WHERE d.[Status] = s.[Status]);

    INSERT dbo.DimPermitType (PermitType, PermitTypeMapped)
    SELECT DISTINCT s.PermitType, s.PermitTypeMapped
    FROM #src s
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DimPermitType d
                      WHERE d.PermitType = s.PermitType AND d.PermitTypeMapped = s.PermitTypeMapped);

    INSERT dbo.DimUse (PermitClassGroup, PermitClass, PermitClassMapped, SectorGroup)
    SELECT DISTINCT s.PermitClassGroup, s.PermitClass, s.PermitClassMapped,
        CASE
            WHEN s.PermitClassGroup IN ('Single Family','Two Family','Townhouse','Apartment','Secondary Suites','Additional Dwelling') THEN 'Housing'
            WHEN s.PermitClassGroup IN ('Commercial','Industrial') THEN 'Commercial & Industrial'
            WHEN s.PermitClassGroup IN ('Institutional','Government') THEN 'Institutional & Government'
            WHEN s.PermitClassGroup IN ('Garage','Swimming Pool','Retaining Wall') THEN 'Accessories'
            ELSE 'Other'
        END
    FROM #src s
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DimUse d
                      WHERE d.PermitClassGroup = s.PermitClassGroup
                        AND d.PermitClass = s.PermitClass
                        AND d.PermitClassMapped = s.PermitClassMapped);

    INSERT dbo.DimWork (WorkClass, WorkClassGroup, WorkClassMapped)
    SELECT DISTINCT s.WorkClass, s.WorkClassGroup, s.WorkClassMapped
    FROM #src s
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DimWork d
                      WHERE d.WorkClass = s.WorkClass
                        AND d.WorkClassGroup = s.WorkClassGroup
                        AND d.WorkClassMapped = s.WorkClassMapped);

    INSERT dbo.DimCommunity (CommunityCode, CommunityName)
    SELECT DISTINCT s.CommunityCode, s.CommunityName
    FROM #src s
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DimCommunity d
                      WHERE d.CommunityCode = s.CommunityCode AND d.CommunityName = s.CommunityName);

    -- 3. Upsert the fact table
    MERGE dbo.FactPermit AS tgt
    USING (
        SELECT
            s.PermitNum, s.AppliedDate, s.IssuedDate, s.CompletedDate,
            st.StatusKey, pt.PermitTypeKey, u.UseKey, w.WorkKey, cm.CommunityKey,
            s.HousingUnits, s.EstProjectCost, s.TotalSqFt, s.Latitude, s.Longitude,
            CASE WHEN s.IssuedDate >= s.AppliedDate
                 THEN DATEDIFF(DAY, s.AppliedDate, s.IssuedDate) END AS DaysToIssue,
            CASE WHEN s.[Status] = 'Completed' AND s.CompletedDate >= s.IssuedDate
                 THEN DATEDIFF(DAY, s.IssuedDate, s.CompletedDate) END AS DaysToComplete,
            CASE WHEN s.IssuedDate IS NOT NULL THEN 1 ELSE 0 END AS IsIssued,
            CASE WHEN s.EstProjectCost < 100 THEN 1 ELSE 0 END AS IsCostSuspect,
            CASE WHEN s.PermitTypeMapped = 'Building' AND s.EstProjectCost >= 100 THEN 1 ELSE 0 END AS IsValueEligible
        FROM #src s
        JOIN dbo.DimStatus st ON st.[Status] = s.[Status]
        JOIN dbo.DimPermitType pt ON pt.PermitType = s.PermitType AND pt.PermitTypeMapped = s.PermitTypeMapped
        JOIN dbo.DimUse u ON u.PermitClassGroup = s.PermitClassGroup
                         AND u.PermitClass = s.PermitClass AND u.PermitClassMapped = s.PermitClassMapped
        JOIN dbo.DimWork w ON w.WorkClass = s.WorkClass
                          AND w.WorkClassGroup = s.WorkClassGroup AND w.WorkClassMapped = s.WorkClassMapped
        JOIN dbo.DimCommunity cm ON cm.CommunityCode = s.CommunityCode AND cm.CommunityName = s.CommunityName
    ) AS src
    ON tgt.PermitNum = src.PermitNum
    WHEN MATCHED THEN UPDATE SET
        AppliedDate = src.AppliedDate, IssuedDate = src.IssuedDate, CompletedDate = src.CompletedDate,
        StatusKey = src.StatusKey, PermitTypeKey = src.PermitTypeKey, UseKey = src.UseKey,
        WorkKey = src.WorkKey, CommunityKey = src.CommunityKey,
        HousingUnits = src.HousingUnits, EstProjectCost = src.EstProjectCost, TotalSqFt = src.TotalSqFt,
        Latitude = src.Latitude, Longitude = src.Longitude,
        DaysToIssue = src.DaysToIssue, DaysToComplete = src.DaysToComplete,
        IsIssued = src.IsIssued, IsCostSuspect = src.IsCostSuspect, IsValueEligible = src.IsValueEligible,
        LoadedAt = SYSUTCDATETIME()
    WHEN NOT MATCHED BY TARGET THEN INSERT
        (PermitNum, AppliedDate, IssuedDate, CompletedDate, StatusKey, PermitTypeKey, UseKey, WorkKey,
         CommunityKey, HousingUnits, EstProjectCost, TotalSqFt, Latitude, Longitude,
         DaysToIssue, DaysToComplete, IsIssued, IsCostSuspect, IsValueEligible)
    VALUES
        (src.PermitNum, src.AppliedDate, src.IssuedDate, src.CompletedDate, src.StatusKey, src.PermitTypeKey,
         src.UseKey, src.WorkKey, src.CommunityKey, src.HousingUnits, src.EstProjectCost, src.TotalSqFt,
         src.Latitude, src.Longitude, src.DaysToIssue, src.DaysToComplete,
         src.IsIssued, src.IsCostSuspect, src.IsValueEligible);

    SELECT (SELECT COUNT(*) FROM stg.BuildingPermits) AS StagingRows,
           (SELECT COUNT(*) FROM dbo.FactPermit) AS FactRows;
END;
GO