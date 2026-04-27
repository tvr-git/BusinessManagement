# HRFlow Mobile

A comprehensive employee management platform that transforms how organizations handle HR and operational workflows through a centralized mobile-first approach.

## Features

### Core Authentication & Security
- Email/password authentication with Supabase Auth
- Biometric authentication (Face ID/Touch ID)
- Session management and automatic employee record creation
- Form validation with inline error messages
- Remember me functionality

### Dashboard & Navigation
- Bottom tab navigation structure
- Statistics overview with real-time counters
- Quick action grid
- Recent activity feed
- Pull-to-refresh functionality

### Leave Management System
- Leave balance tracking with visual progress indicators
- Request forms with calendar integration
- Half-day toggle functionality
- Multi-level approval workflow tracking
- Request history with status badges

### Task Management
- Full CRUD operations
- Priority levels and status tracking
- Due dates and location fields
- Assignment and tracking

### Communication System
- Internal messaging
- Announcements
- Notification management

### Admin Panel
- Approval workflows for leave requests
- Petty cash and permission requests
- Rejection reasoning

### Additional HR Modules
- Petty Cash Register
- Travel Management
- Asset Portfolio
- Training & Development records
- Consumable Requests

## Setup

1. Install Flutter dependencies:
```bash
flutter pub get
```

2. Configure Supabase:
   - Create a `.env` file with your Supabase credentials
   - Update `lib/config/supabase_config.dart` with your project URL and anon key

3. Run the app:
```bash
flutter run
```

## Environment Variables

Create a `.env` file in the root directory:
```
SUPABASE_URL=your_supabase_url
SUPABASE_ANON_KEY=your_supabase_anon_key
```

## Database Setup

Run the SQL migrations in `database/migrations/` to set up your Supabase database with proper RLS policies.
