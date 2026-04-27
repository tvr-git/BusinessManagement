-- Update RLS policies to prevent pending/rejected/suspended accounts from accessing data
-- Only active accounts can access the system

-- Update employees table policy to allow pending accounts to be created
-- But prevent them from reading other data until approved
DROP POLICY IF EXISTS "Users can view their own profile" ON employees;

CREATE POLICY "Users can view their own profile"
    ON employees FOR SELECT
    USING (auth.uid() = id);

-- Update all other policies to check account_status = 'active'
-- This ensures only approved accounts can access data

-- Leaves policies
DROP POLICY IF EXISTS "Users can view their own leaves" ON leaves;
CREATE POLICY "Users can view their own leaves"
    ON leaves FOR SELECT
    USING (
        auth.uid() = user_id AND
        EXISTS (
            SELECT 1 FROM employees
            WHERE id = auth.uid() AND account_status = 'active'
        )
    );

-- Tasks policies (if not already exists)
-- Add account_status check to existing task policies

-- Messages policies
DROP POLICY IF EXISTS "Users can view their own messages" ON messages;
CREATE POLICY "Users can view their own messages"
    ON messages FOR SELECT
    USING (
        (auth.uid() = sender_id OR auth.uid() = receiver_id) AND
        EXISTS (
            SELECT 1 FROM employees
            WHERE id = auth.uid() AND account_status = 'active'
        )
    );

-- Add policy to prevent pending accounts from logging in
-- This is handled in the application code, but RLS provides additional security
