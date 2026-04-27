-- Enable Row Level Security
ALTER TABLE employees ENABLE ROW LEVEL SECURITY;
ALTER TABLE leave_balances ENABLE ROW LEVEL SECURITY;
ALTER TABLE leaves ENABLE ROW LEVEL SECURITY;
ALTER TABLE tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE announcements ENABLE ROW LEVEL SECURITY;
ALTER TABLE petty_cash ENABLE ROW LEVEL SECURITY;
ALTER TABLE travel_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE assets ENABLE ROW LEVEL SECURITY;
ALTER TABLE training_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE consumable_requests ENABLE ROW LEVEL SECURITY;

-- Employees RLS Policies
CREATE POLICY "Users can create their own employee record"
    ON employees FOR INSERT
    WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can view their own profile"
    ON employees FOR SELECT
    USING (auth.uid() = id);

CREATE POLICY "Users can update their own profile"
    ON employees FOR UPDATE
    USING (auth.uid() = id);

-- Note: This policy is updated in migration 004_fix_rls_recursion.sql
-- to use a helper function that prevents infinite recursion
CREATE POLICY "Admins can view all employees"
    ON employees FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM employees
            WHERE id = auth.uid() AND role IN ('admin', 'manager')
        )
    );

-- Leave Balances RLS Policies
CREATE POLICY "Users can view their own leave balance"
    ON leave_balances FOR SELECT
    USING (auth.uid() = user_id);

CREATE POLICY "Admins can view all leave balances"
    ON leave_balances FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM employees
            WHERE id = auth.uid() AND role IN ('admin', 'manager')
        )
    );

-- Leaves RLS Policies
CREATE POLICY "Users can view their own leaves"
    ON leaves FOR SELECT
    USING (auth.uid() = user_id);

CREATE POLICY "Users can create their own leave requests"
    ON leaves FOR INSERT
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Managers can view leaves of their team"
    ON leaves FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM employees
            WHERE id = auth.uid() AND role IN ('admin', 'manager')
        )
    );

CREATE POLICY "Managers can approve/reject leaves"
    ON leaves FOR UPDATE
    USING (
        EXISTS (
            SELECT 1 FROM employees
            WHERE id = auth.uid() AND role IN ('admin', 'manager')
        )
    );

-- Tasks RLS Policies
CREATE POLICY "Users can view assigned tasks"
    ON tasks FOR SELECT
    USING (auth.uid() = assigned_to OR auth.uid() = assigned_by);

CREATE POLICY "Users can create tasks"
    ON tasks FOR INSERT
    WITH CHECK (auth.uid() = assigned_by);

CREATE POLICY "Users can update their assigned tasks"
    ON tasks FOR UPDATE
    USING (auth.uid() = assigned_to OR auth.uid() = assigned_by);

-- Messages RLS Policies
CREATE POLICY "Users can view their messages"
    ON messages FOR SELECT
    USING (auth.uid() = sender_id OR auth.uid() = receiver_id);

CREATE POLICY "Users can send messages"
    ON messages FOR INSERT
    WITH CHECK (auth.uid() = sender_id);

CREATE POLICY "Users can update their received messages"
    ON messages FOR UPDATE
    USING (auth.uid() = receiver_id);

-- Announcements RLS Policies
CREATE POLICY "Everyone can view announcements"
    ON announcements FOR SELECT
    USING (true);

CREATE POLICY "Admins can create announcements"
    ON announcements FOR INSERT
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM employees
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Petty Cash RLS Policies
CREATE POLICY "Users can view their own petty cash requests"
    ON petty_cash FOR SELECT
    USING (auth.uid() = user_id);

CREATE POLICY "Users can create petty cash requests"
    ON petty_cash FOR INSERT
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Managers can view all petty cash requests"
    ON petty_cash FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM employees
            WHERE id = auth.uid() AND role IN ('admin', 'manager')
        )
    );

CREATE POLICY "Managers can approve/reject petty cash"
    ON petty_cash FOR UPDATE
    USING (
        EXISTS (
            SELECT 1 FROM employees
            WHERE id = auth.uid() AND role IN ('admin', 'manager')
        )
    );

-- Travel Requests RLS Policies
CREATE POLICY "Users can view their own travel requests"
    ON travel_requests FOR SELECT
    USING (auth.uid() = user_id);

CREATE POLICY "Users can create travel requests"
    ON travel_requests FOR INSERT
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Managers can view all travel requests"
    ON travel_requests FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM employees
            WHERE id = auth.uid() AND role IN ('admin', 'manager')
        )
    );

CREATE POLICY "Managers can approve/reject travel requests"
    ON travel_requests FOR UPDATE
    USING (
        EXISTS (
            SELECT 1 FROM employees
            WHERE id = auth.uid() AND role IN ('admin', 'manager')
        )
    );

-- Assets RLS Policies
CREATE POLICY "Users can view assigned assets"
    ON assets FOR SELECT
    USING (auth.uid() = assigned_to OR assigned_to IS NULL);

CREATE POLICY "Admins can manage all assets"
    ON assets FOR ALL
    USING (
        EXISTS (
            SELECT 1 FROM employees
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Training Records RLS Policies
CREATE POLICY "Users can view their own training records"
    ON training_records FOR SELECT
    USING (auth.uid() = user_id);

CREATE POLICY "Users can create their own training records"
    ON training_records FOR INSERT
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Admins can view all training records"
    ON training_records FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM employees
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Consumable Requests RLS Policies
CREATE POLICY "Users can view their own consumable requests"
    ON consumable_requests FOR SELECT
    USING (auth.uid() = user_id);

CREATE POLICY "Users can create consumable requests"
    ON consumable_requests FOR INSERT
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Managers can view all consumable requests"
    ON consumable_requests FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM employees
            WHERE id = auth.uid() AND role IN ('admin', 'manager')
        )
    );

CREATE POLICY "Managers can approve/reject consumable requests"
    ON consumable_requests FOR UPDATE
    USING (
        EXISTS (
            SELECT 1 FROM employees
            WHERE id = auth.uid() AND role IN ('admin', 'manager')
        )
    );
