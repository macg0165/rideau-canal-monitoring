WITH AggregatedData AS (
    SELECT 
        CONCAT(location, '-', CAST(System.Timestamp() AS nvarchar(max))) AS id,
        location,
        System.Timestamp() as windowEnd,
        AVG(iceThickness) as avgIceThickness,
        MIN(iceThickness) as minIceThickness,
        MAX(iceThickness) as maxIceThickness,
        AVG(surfaceTemperature) as avgSurfaceTemperature,
        MIN(surfaceTemperature) as minSurfaceTemperature,
        MAX(surfaceTemperature) as maxSurfaceTemperature,
        MAX(snowAccumulation) as maxSnowAccumulation,
        AVG(externalTemperature) as avgExternalTemperature,
        COUNT(*) AS readingCount,
        CASE
            WHEN MIN(iceThickness) >= 30 AND MAX(surfaceTemperature) <= -2 THEN 'Safe'
            WHEN MIN(iceThickness) >= 25 AND MAX(surfaceTemperature) <= 0 THEN 'Caution'
            ELSE 'Unsafe'
        END AS safetyStatus
    FROM iothubinput TIMESTAMP BY Timestamp
    GROUP BY location, TumblingWindow(minute, 5)
)
SELECT * INTO bloboutput FROM AggregatedData;
SELECT * INTO cosmosoutput FROM AggregatedData;
