-- Create function to send email notification to manager when new employee signs up
-- This function will be called via Supabase Edge Functions or triggers

-- Create a table to track pending approvals (optional, for better tracking)
CREATE TABLE IF NOT EXISTS pending_approvals (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    manager_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    requested_at TIMESTAMPTZ DEFAULT NOW(),
    approved_at TIMESTAMPTZ,
    rejected_at TIMESTAMPTZ,
    rejection_reason TEXT,
    status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected'))
);

CREATE INDEX IF NOT EXISTS idx_pending_approvals_employee_id ON pending_approvals(employee_id);
CREATE INDEX IF NOT EXISTS idx_pending_approvals_manager_id ON pending_approvals(manager_id);
CREATE INDEX IF NOT EXISTS idx_pending_approvals_status ON pending_approvals(status);

-- Function to get manager email for new employee
CREATE OR REPLACE FUNCTION get_manager_email_for_approval(employee_uuid UUID)
RETURNS TEXT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    manager_email TEXT;
    employee_manager_id UUID;
BEGIN
    -- Get the manager_id for the employee
    SELECT manager_id INTO employee_manager_id
    FROM employees
    WHERE id = employee_uuid;
    
    -- If employee has a manager, get their email
    IF employee_manager_id IS NOT NULL THEN
        SELECT email INTO manager_email
        FROM employees
        WHERE id = employee_manager_id;
    ELSE
        -- If no manager assigned, get the default manager (first manager/admin)
        SELECT email INTO manager_email
        FROM employees
        WHERE role IN ('manager', 'admin')
        ORDER BY created_at ASC
        LIMIT 1;
    END IF;
    
    RETURN manager_email;
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION get_manager_email_for_approval(UUID) TO authenticated;

-- RLS policies for pending_approvals table
ALTER TABLE pending_approvals ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Managers can view pending approvals for their team"
    ON pending_approvals FOR SELECT
    USING (
        public.user_role() = 'admin' OR
        (public.user_role() = 'manager' AND manager_id = auth.uid())
    );

CREATE POLICY "Managers can approve/reject employee accounts"
    ON pending_approvals FOR UPDATE
    USING (
        public.user_role() = 'admin' OR
        (public.user_role() = 'manager' AND manager_id = auth.uid())
    );
