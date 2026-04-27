-- Update RLS policies to support team-based access control
-- Managers can only see/manage their team members
-- Admins can see/manage everyone

-- Drop existing policies that need team filtering
DROP POLICY IF EXISTS "Managers can view leaves of their team" ON leaves;
DROP POLICY IF EXISTS "Managers can approve/reject leaves" ON leaves;
DROP POLICY IF EXISTS "Managers can view all petty cash requests" ON petty_cash;
DROP POLICY IF EXISTS "Managers can approve/reject petty cash" ON petty_cash;
DROP POLICY IF EXISTS "Managers can view all travel requests" ON travel_requests;
DROP POLICY IF EXISTS "Managers can approve/reject travel requests" ON travel_requests;
DROP POLICY IF EXISTS "Managers can view all consumable requests" ON consumable_requests;
DROP POLICY IF EXISTS "Managers can approve/reject consumable requests" ON consumable_requests;

-- Recreate leave policies with team filtering
CREATE POLICY "Managers can view leaves of their team"
    ON leaves FOR SELECT
    USING (
        public.user_role() = 'admin' OR
        (public.user_role() = 'manager' AND 
         EXISTS (
             SELECT 1 FROM employees
             WHERE id = leaves.user_id 
             AND manager_id = auth.uid()
         ))
    );

CREATE POLICY "Managers can approve/reject leaves of their team"
    ON leaves FOR UPDATE
    USING (
        public.user_role() = 'admin' OR
        (public.user_role() = 'manager' AND 
         EXISTS (
             SELECT 1 FROM employees
             WHERE id = leaves.user_id 
             AND manager_id = auth.uid()
         ))
    );

-- Petty Cash policies with team filtering
CREATE POLICY "Managers can view petty cash requests of their team"
    ON petty_cash FOR SELECT
    USING (
        public.user_role() = 'admin' OR
        (public.user_role() = 'manager' AND 
         EXISTS (
             SELECT 1 FROM employees
             WHERE id = petty_cash.user_id 
             AND manager_id = auth.uid()
         ))
    );

CREATE POLICY "Managers can approve/reject petty cash of their team"
    ON petty_cash FOR UPDATE
    USING (
        public.user_role() = 'admin' OR
        (public.user_role() = 'manager' AND 
         EXISTS (
             SELECT 1 FROM employees
             WHERE id = petty_cash.user_id 
             AND manager_id = auth.uid()
         ))
    );

-- Travel Request policies with team filtering
CREATE POLICY "Managers can view travel requests of their team"
    ON travel_requests FOR SELECT
    USING (
        public.user_role() = 'admin' OR
        (public.user_role() = 'manager' AND 
         EXISTS (
             SELECT 1 FROM employees
             WHERE id = travel_requests.user_id 
             AND manager_id = auth.uid()
         ))
    );

CREATE POLICY "Managers can approve/reject travel requests of their team"
    ON travel_requests FOR UPDATE
    USING (
        public.user_role() = 'admin' OR
        (public.user_role() = 'manager' AND 
         EXISTS (
             SELECT 1 FROM employees
             WHERE id = travel_requests.user_id 
             AND manager_id = auth.uid()
         ))
    );

-- Consumable Request policies with team filtering
CREATE POLICY "Managers can view consumable requests of their team"
    ON consumable_requests FOR SELECT
    USING (
        public.user_role() = 'admin' OR
        (public.user_role() = 'manager' AND 
         EXISTS (
             SELECT 1 FROM employees
             WHERE id = consumable_requests.user_id 
             AND manager_id = auth.uid()
         ))
    );

CREATE POLICY "Managers can approve/reject consumable requests of their team"
    ON consumable_requests FOR UPDATE
    USING (
        public.user_role() = 'admin' OR
        (public.user_role() = 'manager' AND 
         EXISTS (
             SELECT 1 FROM employees
             WHERE id = consumable_requests.user_id 
             AND manager_id = auth.uid()
         ))
    );

-- Add policy for managers to view their team members
CREATE POLICY "Managers can view their team members"
    ON employees FOR SELECT
    USING (
        auth.uid() = id OR
        public.user_role() = 'admin' OR
        (public.user_role() = 'manager' AND manager_id = auth.uid())
    );

-- Add policy for admins to assign employees to managers
CREATE POLICY "Admins can update employee manager assignments"
    ON employees FOR UPDATE
    USING (public.user_role() = 'admin')
    WITH CHECK (public.user_role() = 'admin');
