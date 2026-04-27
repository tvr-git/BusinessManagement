-- Add team hierarchy to employees table
-- This allows employees to belong to teams managed by managers
-- Admins manage managers, managers manage employees

-- Add manager_id column (nullable - admins don't have managers)
ALTER TABLE employees 
ADD COLUMN IF NOT EXISTS manager_id UUID REFERENCES employees(id) ON DELETE SET NULL;

-- Add team_name column (optional, for display purposes)
ALTER TABLE employees 
ADD COLUMN IF NOT EXISTS team_name TEXT;

-- Create index for performance on manager_id lookups
CREATE INDEX IF NOT EXISTS idx_employees_manager_id ON employees(manager_id);

-- Create index for role-based queries
CREATE INDEX IF NOT EXISTS idx_employees_role ON employees(role);

-- Add comment for documentation
COMMENT ON COLUMN employees.manager_id IS 'ID of the manager who manages this employee. NULL for admins and top-level managers.';
COMMENT ON COLUMN employees.team_name IS 'Name of the team/department this employee belongs to';
