# Email Notification Setup Guide

## Overview

The app now includes email notifications for:
1. **Request Creation**: When an employee creates a leave/petty cash/travel request, an email is sent to their manager
2. **Request Decision**: When a manager approves/rejects a request, an email is sent to the employee

## Implementation

The email functionality is implemented in `lib/services/email_service.dart` and uses Supabase Edge Functions to send emails.

## Setup Options

### Option 1: Supabase Edge Function (Recommended)

1. **Create Edge Function**:
   - Go to Supabase Dashboard → Edge Functions
   - Create a new function called `send-email`
   - Use the template below

2. **Edge Function Code** (`supabase/functions/send-email/index.ts`):
```typescript
import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const RESEND_API_KEY = Deno.env.get('RESEND_API_KEY') || ''

serve(async (req) => {
  try {
    const { to, subject, html_body, type } = await req.json()

    // Option A: Use Resend (recommended)
    const resendResponse = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${RESEND_API_KEY}`,
      },
      body: JSON.stringify({
        from: 'HRFlow <noreply@yourdomain.com>',
        to: [to],
        subject: subject,
        html: html_body,
      }),
    })

    if (!resendResponse.ok) {
      throw new Error(`Resend API error: ${await resendResponse.text()}`)
    }

    return new Response(
      JSON.stringify({ success: true }),
      { headers: { 'Content-Type': 'application/json' } }
    )
  } catch (error) {
    return new Response(
      JSON.stringify({ error: error.message }),
      { 
        status: 500,
        headers: { 'Content-Type': 'application/json' } 
      }
    )
  }
})
```

3. **Set Environment Variables**:
   - Go to Supabase Dashboard → Edge Functions → Settings
   - Add `RESEND_API_KEY` (get from https://resend.com)

### Option 2: Use Supabase SMTP (If Configured)

If you have SMTP configured in Supabase, you can modify the Edge Function to use Supabase's email service instead.

### Option 3: Use Other Email Services

You can modify the Edge Function to use:
- **SendGrid**: https://sendgrid.com
- **Mailgun**: https://mailgun.com
- **AWS SES**: https://aws.amazon.com/ses/
- **Postmark**: https://postmarkapp.com

## Testing

1. **Test Request Creation Email**:
   - Create a leave/petty cash/travel request as an employee
   - Check manager's email inbox

2. **Test Approval Email**:
   - Approve a request as manager
   - Check employee's email inbox

3. **Test Rejection Email**:
   - Reject a request as manager (with reason)
   - Check employee's email inbox

## Email Templates

The email templates are HTML-based and include:
- Request details (amount, dates, purpose, etc.)
- Employee/Manager information
- Decision status (approved/rejected)
- Rejection reason (if applicable)

## Troubleshooting

**Emails not sending:**
1. Check Edge Function logs in Supabase Dashboard
2. Verify API keys are set correctly
3. Check email service account limits
4. Verify email addresses are valid

**Edge Function not found:**
- The app will log errors but continue working
- Set up the Edge Function as described above

**Email service errors:**
- Check the debug console for error messages
- Email failures won't break request creation/approval
- Errors are logged but don't throw exceptions

## Current Status

✅ Email service created (`lib/services/email_service.dart`)
✅ Integrated into leave request creation
✅ Integrated into petty cash request creation
✅ Integrated into travel request creation
✅ Integrated into leave approval/rejection
✅ Integrated into petty cash approval/rejection
✅ Integrated into travel approval/rejection

⚠️ **Next Step**: Set up the Supabase Edge Function `send-email` to enable actual email sending
