USE Projects;
-- Step 1: Preview the raw dataset to understand its structure
SELECT TOP 100 *
FROM messy_IMDB_dataset

-- Step 2: Check for completely empty columns (Unnamed_8)
SELECT COUNT(column9) as Non_null_count
FROM messy_IMDB_dataset;

ALTER TABLE messy_IMDB_dataset
DROP COLUMN column9;

-- Step 3: Fix the corrupted column names using aliases in the SELECT statement
SELECT
    IMBD_title_ID AS IMDB_Title_ID,
    Original_titl    AS Title,
    Release_year     AS ReleaseYear,
    Genr             AS Genre,
    Duration         AS DurationMinutes,
    Country          AS Country,
    Content_Rating   AS ContentRating,
    Director         AS Director,
    Income           AS Income
FROM dbo.messy_IMDB_dataset;

-- Permanently change column name
EXEC sp_rename 'dbo.messy_IMDB_dataset.IMBD_title_ID', 'IMDB_Title_ID', 'COLUMN';
EXEC sp_rename 'dbo.messy_IMDB_dataset.Original_titl',  'Title',         'COLUMN';
EXEC sp_rename 'dbo.messy_IMDB_dataset.Release_year',   'ReleaseYear',   'COLUMN';
EXEC sp_rename 'dbo.messy_IMDB_dataset.Genr',           'Genre',         'COLUMN';
EXEC sp_rename 'dbo.messy_IMDB_dataset.Duration',       'DurationMinutes','COLUMN';
EXEC sp_rename 'dbo.messy_IMDB_dataset.Content_Rating', 'ContentRating', 'COLUMN';
-- The following keep the same name but shown for completeness
EXEC sp_rename 'dbo.messy_IMDB_dataset.Country',        'Country',       'COLUMN';
EXEC sp_rename 'dbo.messy_IMDB_dataset.Director',       'Director',      'COLUMN';
EXEC sp_rename 'dbo.messy_IMDB_dataset.Income',         'Income',        'COLUMN';

-- Step 4: Replace the garbled title text ("La vita B9 bella" → "La vita è bella")
-- Created by GitHub Copilot in SSMS - review carefully before executing
SELECT Title
FROM messy_IMDB_dataset
WHERE Title LIKE '%La vita B9 bella%';

UPDATE dbo.messy_IMDB_dataset
SET Title = REPLACE(Title, 'La vita B9 bella', 'La vita è bella')
WHERE Title LIKE '%La vita B9 bella%';

-- Step 5: Extract the 4-digit year from the messy Release Year column using REGEXP

-- Convert '22-Feb-04' → '02/22/2004' before extraction
UPDATE messy_IMDB_dataset
SET ReleaseYear = REPLACE(ReleaseYear, '22-Feb-04', '02/22/2004')
WHERE ReleaseYear LIKE '%Feb-04';

-- Convert '21-11-46' → '11/21/1946' before extraction
UPDATE messy_IMDB_dataset
SET ReleaseYear = REPLACE(ReleaseYear, '21-11-46', '11/21/1946')
WHERE ReleaseYear LIKE '%21-11-46%';

-- Preview: Show before/after extraction
SELECT 
    ReleaseYear AS Original_Year,
    REGEXP_SUBSTR(ReleaseYear, '\d{4}') AS Extracted_Year
FROM dbo.messy_IMDB_dataset
WHERE ReleaseYear IS NOT NULL

-- Update: Replace ReleaseYear with cleaned 4-digit year
UPDATE dbo.messy_IMDB_dataset
SET ReleaseYear = REGEXP_SUBSTR(ReleaseYear, '\d{4}')
WHERE ReleaseYear IS NOT NULL
  AND REGEXP_SUBSTR(ReleaseYear, '\d{4}') IS NOT NULL;

-- Step 6: Remove known string placeholders in Duration ("Nan", "Inf", "Not Applicable", "-") and set to NULL

-- First let's view the unique values in Duration renamed as 'DurationMinutes' column
SELECT DISTINCT DurationMinutes
FROM messy_IMDB_dataset;

-- Now let's remove known string placeholders in DurationMinutes and set to NULL

-- Preview: Show rows with known placeholders
SELECT DurationMinutes
FROM dbo.messy_IMDB_dataset
WHERE UPPER(LTRIM(RTRIM(DurationMinutes))) IN ('Nan', 'Inf', 'Not Applicable', '-')
   OR DurationMinutes IS NULL
   OR LTRIM(RTRIM(DurationMinutes)) = '';

-- Update: Replace placeholders with NULL
UPDATE dbo.messy_IMDB_dataset
SET DurationMinutes = NULL
WHERE UPPER(LTRIM(RTRIM(DurationMinutes))) IN ('NAN', 'INF', 'NOT APPLICABLE', '-')
   OR DurationMinutes IS NULL
   OR LTRIM(RTRIM(DurationMinutes)) = '';

-- Step 7: Strip stray letters from DurationMinutes values like "178c" using REGEXP_REPLACE

-- Preview: Show before/after stripping stray letters
SELECT 
    DurationMinutes AS Original_Duration,
    REGEXP_REPLACE(DurationMinutes, '[^0-9]', '') AS Cleaned_Duration
FROM dbo.messy_IMDB_dataset
WHERE DurationMinutes IS NOT NULL
  AND REGEXP_LIKE(DurationMinutes, '[^0-9]');

-- Update: Remove non-numeric characters from DurationMinutes
UPDATE dbo.messy_IMDB_dataset
SET DurationMinutes = REGEXP_REPLACE(DurationMinutes, '[^0-9]', '')
WHERE DurationMinutes IS NOT NULL
  AND REGEXP_LIKE(DurationMinutes, '[^0-9]'); 

-- Step 8: Cast DurationMinutes to INTEGER after cleaning

-- Preview: Show before/after casting to INTEGER
SELECT 
    DurationMinutes AS Original_Duration,
    TRY_CAST(DurationMinutes AS INT) AS Casted_Duration
FROM dbo.messy_IMDB_dataset
WHERE DurationMinutes IS NOT NULL
  AND ISNUMERIC(DurationMinutes) = 1;

-- Update: Cast DurationMinutes values to INTEGER (store as numeric)
UPDATE dbo.messy_IMDB_dataset
SET DurationMinutes = TRY_CAST(TRY_CAST(DurationMinutes AS INT) AS NVARCHAR(MAX))
WHERE DurationMinutes IS NOT NULL
  AND ISNUMERIC(DurationMinutes) = 1;

-- Another method: Alter column type from NVARCHAR to INT (uncomment if needed)
ALTER TABLE dbo.messy_IMDB_dataset
ALTER COLUMN DurationMinutes INT NULL;

-- Step 9: Standardize inconsistent Country values using CASE WHEN ("US", "US.", "New Zesland", "Italy1")
-- Preview: Show before/after standardizing inconsistent 'Country' values
SELECT Country as Old_Country,
    CASE
        WHEN Country LIKE '%US%' THEN 'USA'
        WHEN Country LIKE '%US.%' THEN 'USA'
        WHEN Country LIKE '%New Zesland%' THEN 'New Zealand'
        WHEN Country LIKE '%New Zeland%' THEN 'New Zealand'
        WHEN Country LIKE '%Italy1' THEN 'Italy'
      ELSE Country
    END AS New_Country
FROM messy_IMDB_dataset
WHERE UPPER(LTRIM(RTRIM(Country))) IN ('US', 'US.', 'New Zesland', 'New Zeland', 'Italy1')

-- Update: Change 'Country' inconsistent values
UPDATE messy_IMDB_dataset
SET Country =
    CASE
        WHEN Country LIKE '%US%' THEN 'USA'
        WHEN Country LIKE '%US.%' THEN 'USA'
        WHEN Country LIKE '%New Zesland%' THEN 'New Zealand'
        WHEN Country LIKE '%New Zeland%' THEN 'New Zealand'
        WHEN Country LIKE '%Italy1' THEN 'Italy'
      ELSE Country
    END 
FROM messy_IMDB_dataset
WHERE UPPER(LTRIM(RTRIM(Country))) IN ('US', 'US.', 'New Zesland', 'New Zeland', 'Italy1')

-- Step 10: Fill #N/A values in Content Rating with "Unknown"
UPDATE messy_IMDB_dataset
SET ContentRating = 'Unknown'
FROM messy_IMDB_dataset
WHERE UPPER(LTRIM(RTRIM(ContentRating))) IN ('#N/A')

-- Step 11: Strip the "$" sign and whitespace from the Income column

-- Preview: Show before/after stripping "$" and whitespace
SELECT 
    Income AS Original_Income,
    LTRIM(RTRIM(REPLACE(Income, '$', ''))) AS Cleaned_Income
FROM dbo.messy_IMDB_dataset
WHERE Income IS NOT NULL
  AND (Income LIKE '%$%' OR Income LIKE '% %');

-- Update: Remove "$" sign and whitespace from Income
UPDATE dbo.messy_IMDB_dataset
SET Income = LTRIM(RTRIM(REPLACE(Income, '$', '')))
WHERE Income IS NOT NULL
  AND (Income LIKE '%$%' OR Income LIKE '% %');

-- Step 12: Remove comma thousand-separators from Income
--Preview: Show before/after removing thousand-separators from Income
SELECT Income AS Uncleaned_Income,
    RTRIM(LTRIM(REPLACE(Income, ',', ''))) AS Cleaned_Income
FROM messy_IMDB_dataset
WHERE Income LIKE '%,%' 

-- Update: Remove "," thousand-seperators from Income
UPDATE messy_IMDB_dataset
SET Income = RTRIM(LTRIM(REPLACE(Income, ',', ''))) 
WHERE Income LIKE '%,%'

-- Step 13: Fix the "o" → "0" character corruption in Income using REPLACE

-- Preview: Show before/after changing "o" → "0" character corruption
SELECT 
    Income AS Original_Income,
    REPLACE(REPLACE(Income, 'o', '0'), 'O', '0') AS Cleaned_Income
FROM dbo.messy_IMDB_dataset
WHERE Income IS NOT NULL
  AND (Income LIKE '%o%' OR Income LIKE '%O%');

-- Update: Replace "o" and "O" with "0" in Income
UPDATE dbo.messy_IMDB_dataset
SET Income = REPLACE(REPLACE(Income, 'o', '0'), 'O', '0')
WHERE Income IS NOT NULL
  AND (Income LIKE '%o%' OR Income LIKE '%O%');

-- Step 14: Cast Income to DECIMAL or FLOAT after cleaning

-- Preview: Show before/after casting to DECIMAL
SELECT 
    Income AS Original_Income,
    TRY_CAST(Income AS DECIMAL(15, 2)) AS Casted_Income
FROM dbo.messy_IMDB_dataset
WHERE Income IS NOT NULL
  AND ISNUMERIC(Income) = 1;

-- Update: Cast Income values to DECIMAL (recommended for financial data)
UPDATE dbo.messy_IMDB_dataset
SET Income = TRY_CAST(TRY_CAST(Income AS DECIMAL(15, 2)) AS NVARCHAR(MAX))
WHERE Income IS NOT NULL
  AND ISNUMERIC(Income) = 1;

-- OR
ALTER TABLE dbo.messy_IMDB_dataset
ALTER COLUMN Income DECIMAL(15, 2) NULL;

-- Step 15: Verify null counts per column on the cleaned table

SELECT 
    'IMDB_Title_ID' AS Column_Name,
    SUM(CASE WHEN IMDB_Title_ID IS NULL THEN 1 ELSE 0 END) AS Null_Count,
    COUNT(*) AS Total_Rows,
    ROUND(100.0 * SUM(CASE WHEN IMDB_Title_ID IS NULL THEN 1 ELSE 0 END) / COUNT(*), 2) AS Null_Percentage
FROM dbo.messy_IMDB_dataset

UNION ALL

SELECT 'Title', SUM(CASE WHEN Title IS NULL THEN 1 ELSE 0 END), COUNT(*), 
    ROUND(100.0 * SUM(CASE WHEN Title IS NULL THEN 1 ELSE 0 END) / COUNT(*), 2)
FROM dbo.messy_IMDB_dataset

UNION ALL

SELECT 'ReleaseYear', SUM(CASE WHEN ReleaseYear IS NULL THEN 1 ELSE 0 END), COUNT(*), 
    ROUND(100.0 * SUM(CASE WHEN ReleaseYear IS NULL THEN 1 ELSE 0 END) / COUNT(*), 2)
FROM dbo.messy_IMDB_dataset

UNION ALL

SELECT 'Genre', SUM(CASE WHEN Genre IS NULL THEN 1 ELSE 0 END), COUNT(*), 
    ROUND(100.0 * SUM(CASE WHEN Genre IS NULL THEN 1 ELSE 0 END) / COUNT(*), 2)
FROM dbo.messy_IMDB_dataset

UNION ALL

SELECT 'DurationMinutes', SUM(CASE WHEN DurationMinutes IS NULL THEN 1 ELSE 0 END), COUNT(*), 
    ROUND(100.0 * SUM(CASE WHEN DurationMinutes IS NULL THEN 1 ELSE 0 END) / COUNT(*), 2)
FROM dbo.messy_IMDB_dataset

UNION ALL

SELECT 'Country', SUM(CASE WHEN Country IS NULL THEN 1 ELSE 0 END), COUNT(*), 
    ROUND(100.0 * SUM(CASE WHEN Country IS NULL THEN 1 ELSE 0 END) / COUNT(*), 2)
FROM dbo.messy_IMDB_dataset

UNION ALL

SELECT 'ContentRating', SUM(CASE WHEN ContentRating IS NULL THEN 1 ELSE 0 END), COUNT(*), 
    ROUND(100.0 * SUM(CASE WHEN ContentRating IS NULL THEN 1 ELSE 0 END) / COUNT(*), 2)
FROM dbo.messy_IMDB_dataset

UNION ALL

SELECT 'Director', SUM(CASE WHEN Director IS NULL THEN 1 ELSE 0 END), COUNT(*), 
    ROUND(100.0 * SUM(CASE WHEN Director IS NULL THEN 1 ELSE 0 END) / COUNT(*), 2)
FROM dbo.messy_IMDB_dataset

UNION ALL

SELECT 'Income', SUM(CASE WHEN Income IS NULL THEN 1 ELSE 0 END), COUNT(*), 
    ROUND(100.0 * SUM(CASE WHEN Income IS NULL THEN 1 ELSE 0 END) / COUNT(*), 2)
FROM dbo.messy_IMDB_dataset
ORDER BY Null_Percentage DESC;

-- Step 16: Spot-check the cleaned table by previewing sample rows
SELECT TOP 20
    IMDB_Title_ID,
    Title,
    ReleaseYear,
    Genre,
    DurationMinutes,
    Country,
    ContentRating,
    Director,
    Income
FROM dbo.messy_IMDB_dataset
ORDER BY IMDB_Title_ID;

