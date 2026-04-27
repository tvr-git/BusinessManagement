# Database Setup Guide

This guide will help you set up the Supabase database for HRFlow Mobile.

## Prerequisites

- A Supabase account (sign up at https://supabase.com)
- A new Supabase project created

## Setup Steps

### 1. Create Supabase Project

1. Go to https://supabase.com and sign in
2. Click "New Project"
3. Fill in project details:
   - Name: HRFlow Mobile
   - Database Password: (choose a strong password)
   - Region: (select closest to your users)
4. Wait for the project to be created

### 2. Run Database Migrations

1. Go to your Supabase project dashboard
2. Navigate to SQL Editor
3. Run the migrations in order:

#### Step 1: Initial Schema
   - Open `001_initial_schema.sql`
   - Copy and paste the entire content into the SQL Editor
   - Click "Run" to execute

#### Step 2: RLS Policies
   - Open `002_rls_policies.sql`
   - Copy and paste the entire content into the SQL Editor
   - Click "Run" to execute

#### Step 3: Fix Employees INSERT Policy (if needed)
   - If you get RLS errors when creating users, run `003_fix_employees_insert_policy.sql`
   - Or manually add the INSERT policy from that file

### 3. Configure Authentication

1. Go to Authentication > Settings
2. Enable Email authentication
3. Configure email templates if needed
4. Set up email redirect URLs for your app

### 4. Get API Credentials

1. Go to Project Settings > API
2. Copy the following:
   - Project URL
   - Anon/Public Key
3. Update `lib/config/supabase_config.dart` with these values:
   ```dart
   static const String url = 'YOUR_PROJECT_URL';
   static const String anonKey = 'YOUR_ANON_KEY';
   ```

### 5. Set Up Storage (Optional)

For profile photos and document uploads:

1. Go to Storage
2. Create buckets:
   - `profile-photos` (public)
   - `documents` (private)
3. Set up storage policies if needed

### 6. Test the Setup

1. Create a test user through Authentication
2. Verify the employee record is created automatically
3. Test RLS policies by trying to access data

## Database Schema Overview

### Core Tables

- **employees**: User profiles and employee information
- **leave_balances**: Leave balance tracking per employee
- **leaves**: Leave requests and approvals
- **tasks**: Task assignments and tracking

### Communication Tables

- **messages**: Internal messaging between employees
- **announcements**: Company-wide announcements

### HR Modules Tables

- **petty_cash**: Petty cash requests
- **travel_requests**: Travel request management
- **assets**: Asset tracking and assignment
- **training_records**: Training and certification records
- **consumable_requests**: Consumable item requests

## Row Level Security (RLS)

All tables have RLS enabled with role-based access:

- **Employees**: Can view/update their own profile
- **Managers**: Can view team data and approve requests
- **Admins**: Full access to all data

## Troubleshooting

### Common Issues

1. **RLS blocking queries**: Ensure you're authenticated and policies are correctly set
2. **Foreign key errors**: Make sure employees table is created first
3. **UUID errors**: Ensure UUID extension is enabled

### Verification Queries

```sql
-- Check if tables exist
SELECT table_name FROM information_schema.tables 
WHERE table_schema = 'public';

-- Check RLS status
SELECT tablename, rowsecurity FROM pg_tables 
WHERE schemaname = 'public';

-- Check policies
SELECT * FROM pg_policies WHERE schemaname = 'public';
```

## Next Steps

1. Set up real-time subscriptions for notifications
2. Configure email templates for leave approvals
3. Set up backup and monitoring
4. Configure API rate limiting
