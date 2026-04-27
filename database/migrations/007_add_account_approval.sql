-- Add account approval workflow
-- Employees must be approved by managers before they can use the system

-- Add account_status column to employees table
ALTER TABLE employees 
ADD COLUMN IF NOT EXISTS account_status TEXT DEFAULT 'pending_approval' 
CHECK (account_status IN ('pending_approval', 'active', 'rejected', 'suspended'));

-- Create index for status queries
CREATE INDEX IF NOT EXISTS idx_employees_account_status ON employees(account_status);

-- Update existing employees to active status (if any)
UPDATE employees SET account_status = 'active' WHERE account_status IS NULL;

-- Note: Manager account should be created manually in Supabase Auth dashboard
-- Then run this SQL to create the employee record:
-- 
-- INSERT INTO employees (
--     id,
--     email,
--     full_name,
--     role,
--     account_status,
--     created_at,
--     updated_at
-- )
-- SELECT 
--     u.id,
--     u.email,
--     'Tanay Vedantha',
--     'manager',
--     'active',
--     NOW(),
--     NOW()
-- FROM auth.users u
-- WHERE u.email = 'tanay.vedantha@gmail.com'
-- ON CONFLICT (id) DO UPDATE SET
--     role = 'manager',
--     account_status = 'active';

-- Add comment for documentation
COMMENT ON COLUMN employees.account_status IS 'Account status: pending_approval (waiting for manager approval), active (approved and can use system), rejected (rejected by manager), suspended (temporarily disabled)';
