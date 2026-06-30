# IMDB Dataset Cleaning — T-SQL

This document describes the data cleaning process applied to `messy_IMDB_dataset` using T-SQL (Microsoft SQL Server). The raw dataset contained 100 movie records with multiple data quality issues, which were resolved through a 16-step process detailed below. This mirrors an equivalent cleaning workflow previously completed in Python, for learning and comparison purposes.

## Source Files

| File | Description |
|---|---|
| `messy_IMDB_dataset.csv` | Original raw dataset |
| `IMDB_dataset.sql` | T-SQL script containing all cleaning steps |
| `Cleaned_IMDB_Dataset.csv` | Final cleaned dataset exported after running the script |

## Issues Identified & Resolved

### Step 1–2: Initial Inspection & Empty Column Removal
The raw dataset was previewed with `SELECT TOP 100 *`. A `COUNT(column9)` check confirmed `column9` ("Unnamed_8" in the source CSV) contained zero non-null values across all rows. The column was dropped with `ALTER TABLE ... DROP COLUMN`.

### Step 3: Column Renaming
Several column headers were corrupted (e.g. `IMBD_title_ID`, `Original_titl`, `Genr`) due to encoding issues and typos in the source file. Columns were renamed using `sp_rename` for a permanent fix:

| Original | Renamed To |
|---|---|
| `IMBD_title_ID` | `IMDB_Title_ID` |
| `Original_titl` | `Title` |
| `Release_year` | `ReleaseYear` |
| `Genr` | `Genre` |
| `Duration` | `DurationMinutes` |
| `Content_Rating` | `ContentRating` |

### Step 4: Corrupted Title Text
One title contained a garbled character: `"La vita B9 bella"`. This was corrected to `"La vita è bella"` using `REPLACE`.

### Step 5: Release Year Standardization
The `ReleaseYear` column mixed multiple date formats. Two specific known formats (`'22-Feb-04'` and `'21-11-46'`) were manually mapped to standard date strings before extraction. The 4-digit year was then isolated from all remaining values using `REGEXP_SUBSTR(ReleaseYear, '\d{4}')`, and the column was overwritten with the cleaned year only.

### Step 6: Duration Placeholder Removal
String placeholders representing missing or invalid durations (`'Nan'`, `'Inf'`, `'Not Applicable'`, `'-'`, empty strings) were identified and converted to `NULL`.

### Step 7: Duration Non-Numeric Character Stripping
Values containing stray characters (e.g. `"178c"`) were cleaned using `REGEXP_REPLACE(DurationMinutes, '[^0-9]', '')` to retain only numeric digits.

### Step 8: Duration Type Conversion
`DurationMinutes` was cast from text to `INT` using `TRY_CAST`, followed by an `ALTER TABLE ... ALTER COLUMN` to permanently change the column's data type.

### Step 9: Country Name Standardization
Inconsistent country naming was corrected using a `CASE WHEN` expression:

| Inconsistent Value | Standardized To |
|---|---|
| `US`, `US.` | `USA` |
| `New Zesland`, `New Zeland` | `New Zealand` |
| `Italy1` | `Italy` |

### Step 10: Content Rating Missing Values
Rows with `'#N/A'` in `ContentRating` were updated to read `'Unknown'`.

### Step 11–13: Income Cleaning
The `Income` column required three sequential cleaning passes:
1. Removed `$` signs and surrounding whitespace
2. Removed comma thousand-separators
3. Corrected a character corruption where the letters `o`/`O` had replaced the digit `0`

### Step 14: Income Type Conversion
`Income` was cast from text to `DECIMAL(15, 2)` using `TRY_CAST`, then the column type was permanently altered via `ALTER TABLE ... ALTER COLUMN`.

### Step 15: Null Verification
A `UNION ALL` query was run across all columns to calculate null counts and null percentages, confirming `DurationMinutes` was the only column with remaining nulls (5 rows) after cleaning — all legitimately missing values rather than placeholder text.

### Step 16: Final Spot Check
The top 20 rows were previewed in `IMDB_Title_ID` order to visually confirm the cleaning was applied correctly across all columns.

## Final Schema

| Column | Type | Notes |
|---|---|---|
| `IMDB_Title_ID` | NVARCHAR | Unique identifier, unchanged |
| `Title` | NVARCHAR | Garbled character corrected |
| `ReleaseYear` | INT (stored as text post-extraction) | 4-digit year only |
| `Genre` | NVARCHAR | Unchanged |
| `DurationMinutes` | INT | Placeholders removed, stray characters stripped |
| `Country` | NVARCHAR | Standardized naming |
| `ContentRating` | NVARCHAR | Nulls filled with "Unknown" |
| `Director` | NVARCHAR | Unchanged |
| `Income` | DECIMAL(15,2) | Currency formatting removed, OCR-style corruption fixed |

## Notes

- All cleaning was performed directly on `dbo.messy_IMDB_dataset` via in-place `UPDATE` and `ALTER` statements rather than creating a separate clean table — the dataset was cleaned column-by-column, validating each transformation with a `SELECT` preview before applying the corresponding `UPDATE`.
- `TRY_CAST` was used throughout instead of `CAST` to avoid query failures on any values that might not convert cleanly, surfacing them as `NULL` instead.
- This T-SQL workflow was completed alongside an equivalent Python/Pandas cleaning process on the same raw dataset, for direct comparison of approaches between the two tools.
