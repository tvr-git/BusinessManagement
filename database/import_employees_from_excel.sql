-- Generated from: /Users/tanay/Downloads/Employee Data.xlsx
-- Rules applied:
-- 1) Skip rows where official email is invalid/NA.
-- 2) Map company:
--    - YOURS -> YOURS
--    - LUXO VILLA / AMOREMOIRA -> KRIYA VENTURES
-- 3) Upsert into employees only when auth.users account exists for that email.

BEGIN;

WITH excel_rows AS (
  SELECT * FROM (
    VALUES
      (
        'Yallappa Naganur', '2024-09-02'::date, 'yallappa@babette.in',
        'ynaganur@gmail.com', 'CEO', 'Accounting', '691884162948',
        '1986-06-08'::date, 'AFIPN0479D', 'YOURS', 'Professional Contract'
      ),
      (
        'Saleem', '2022-02-09'::date, 'saleem@yours.house',
        'saleemmugral@gmail.com', 'MD', 'Oprtaion', '492542599317',
        NULL::date, 'ACUPN4199C', 'YOURS', 'Employee'
      ),
      (
        'Jeenal Shah', '2022-06-22'::date, 'jeenal@yours.house',
        'jeenu0106@gmail.com', 'CEO', 'Marketing', '877802626303',
        '1983-06-01'::date, 'AQOPS4141C', 'YOURS', 'Employee'
      ),
      (
        'Felix Prabhu D', '2026-02-05'::date, 'felix@yours.house',
        'felix2345@gmail.com', 'CEO', 'Concierge', '869162239012',
        '1978-11-01'::date, 'AALPF1579L', 'YOURS', 'Employee'
      ),
      (
        'Deepti Rao', '2022-07-11'::date, 'deepti@yours.house',
        'deeptirao1506@gmail.com', 'CEO', 'Concierge', '689029227264',
        '1983-06-16'::date, 'AHWPR7481B', 'YOURS', 'Employee'
      )
  ) AS t(
    full_name, joining_date, official_email, personal_email, reporting_manager,
    department, aadhar_number, date_of_birth, pan_number, organisation, association_type
  )
),
normalized AS (
  SELECT
    trim(full_name) AS full_name,
    joining_date,
    lower(trim(official_email)) AS official_email,
    NULLIF(lower(trim(personal_email)), 'na') AS personal_email,
    NULLIF(trim(reporting_manager), '') AS reporting_manager,
    NULLIF(trim(department), '') AS department,
    NULLIF(trim(aadhar_number), '') AS aadhar_number,
    date_of_birth,
    NULLIF(trim(pan_number), '') AS pan_number,
    CASE
      WHEN upper(trim(organisation)) IN ('LUXO VILLA', 'AMOREMOIRA') THEN 'KRIYA VENTURES'
      ELSE upper(trim(organisation))
    END AS company,
    NULLIF(trim(association_type), '') AS association_type
  FROM excel_rows
),
joined AS (
  SELECT n.*, u.id AS auth_user_id
  FROM normalized n
  JOIN auth.users u
    ON lower(u.email) = n.official_email
)
INSERT INTO employees (
  id,
  email,
  full_name,
  department,
  company,
  joining_date,
  personal_email,
  reporting_manager,
  aadhar_number,
  date_of_birth,
  pan_number,
  association_type,
  updated_at
)
SELECT
  auth_user_id,
  official_email,
  full_name,
  department,
  company,
  joining_date,
  personal_email,
  reporting_manager,
  aadhar_number,
  date_of_birth,
  pan_number,
  association_type,
  NOW()
FROM joined
ON CONFLICT (id) DO UPDATE
SET
  email = EXCLUDED.email,
  full_name = EXCLUDED.full_name,
  department = EXCLUDED.department,
  company = EXCLUDED.company,
  joining_date = EXCLUDED.joining_date,
  personal_email = EXCLUDED.personal_email,
  reporting_manager = EXCLUDED.reporting_manager,
  aadhar_number = EXCLUDED.aadhar_number,
  date_of_birth = EXCLUDED.date_of_birth,
  pan_number = EXCLUDED.pan_number,
  association_type = EXCLUDED.association_type,
  updated_at = NOW();

COMMIT;

-- Optional check for rows skipped because auth user doesn't exist yet:
-- WITH emails(official_email) AS (
--   VALUES
--   ('yallappa@babette.in'),
--   ('saleem@yours.house'),
--   ('jeenal@yours.house'),
--   ('felix@yours.house'),
--   ('deepti@yours.house')
-- )
-- SELECT e.official_email
-- FROM emails e
-- LEFT JOIN auth.users u ON lower(u.email) = lower(e.official_email)
-- WHERE u.id IS NULL;
