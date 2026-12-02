USE CalgaryPermits;
GO
DECLARE @start DATE = '2015-01-01', @end DATE = '2030-12-31';
WITH d AS (
    SELECT @start AS dt
    UNION ALL
    SELECT DATEADD(DAY, 1, dt) FROM d WHERE dt < @end
)
INSERT dbo.DimDate ([Date], [Year], [Quarter], [MonthNum], [MonthName], [YearMonth], [DayOfYear])
SELECT dt, YEAR(dt), DATEPART(QUARTER, dt), MONTH(dt), DATENAME(MONTH, dt),
       FORMAT(dt, 'yyyy-MM'), DATEPART(DAYOFYEAR, dt)
FROM d
OPTION (MAXRECURSION 0);