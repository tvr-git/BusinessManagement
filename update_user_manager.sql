-- Update existing user to assign them to a manager
-- Replace 'user_email@example.com' with the actual user email

UPDATE employees
SET 
    manager_id = '123456',
    updated_at = NOW()
WHERE email = 'user_email@example.com';  -- Replace with actual email

-- Or update by user ID if you have it:
-- UPDATE employees
-- SET 
--     manager_id = '123456',
--     updated_at = NOW()
-- WHERE id = 'user-uuid-here';

-- Verify the update
SELECT id, email, full_name, role, manager_id, account_status 
FROM employees 
WHERE manager_id = '123456';
