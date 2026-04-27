# Fix for Infinite Recursion Error

## Problem
When creating leave requests or tasks, you get an "infinite recursion" error. This happens because RLS policies check the `employees` table, which itself has RLS enabled, causing a recursive loop.

## Solution
Run the migration `004_fix_rls_recursion.sql` which:
1. Creates a helper function `user_role()` that bypasses RLS to check user roles
2. Updates all policies that check admin/manager roles to use this function instead

## Steps to Fix

1. Go to your Supabase project dashboard
2. Navigate to **SQL Editor**
3. Copy and paste the entire content of `004_fix_rls_recursion.sql`
4. Click **Run**

This will:
- Create the `user_role()` helper function
- Drop the problematic policies
- Recreate them using the helper function (no recursion)

## After Running the Fix

Try creating a leave request or task again - it should work without the recursion error!
