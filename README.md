# Library Pulse — Smart Library Management System

A React + Vite + Tailwind frontend backed by Supabase PostgreSQL. The project includes catalogue management, student records, book issue/return workflows, automated overdue fines, reporting, SQL schema, indexes, constraints, functions, triggers and Row Level Security policies.

## 1. Requirements
- Node.js 18.18+ (Node 20 LTS recommended)
- npm
- A Supabase project

## 2. Install and run
```bash
npm install
cp .env.example .env
npm run dev
```
Open the local URL printed by Vite (normally http://localhost:5173).

## 3. Connect Supabase
1. Create a project at https://supabase.com.
2. In Supabase, open **Project Settings → API**.
3. Copy the **Project URL** and **anon/public key** (not the service_role key).
4. Paste them into `.env`:
   ```env
   VITE_SUPABASE_URL=https://YOUR_PROJECT.supabase.co
   VITE_SUPABASE_ANON_KEY=YOUR_ANON_PUBLIC_KEY
   ```
5. Open **SQL Editor** in Supabase and run all of `supabase/schema.sql`.
6. Optional: run `supabase/seed.sql` to add sample books and students.
7. In **Authentication → Users**, create an admin user with email and password. Sign in from Library Pulse when prompted.
8. Stop and restart Vite after editing `.env` (`Ctrl+C`, then `npm run dev`).

## 4. Database design
- `profiles`: authenticated user profile and role.
- `authors`, `categories`: normalized lookup tables.
- `books`: book title, ISBN, category/author foreign keys and copy counts.
- `students`: unique roll number and student details.
- `book_issues`: issue date, due date, return date and calculated fine.
- `reservations`: student reservations for books.
- `fines`: fine balance and payment status.
- `payments`: individual fine payment transactions.

### Important relationships
- One author → many books.
- One category → many books.
- One student → many book issue records.
- One book → many issue records over time.
- One issue → zero/one fine record.
- One fine → many payment records.

## 5. Database logic
- Primary keys are UUIDs; foreign keys maintain referential integrity.
- Unique constraints protect ISBN, student roll number, author name and category name.
- Check constraints prevent negative copies, invalid academic years and overpayment.
- Indexes speed up title search, category filtering, issue history and overdue lookups.
- `issue_book()` locks the selected book row and decrements available copies in one transaction, preventing two users from issuing the last copy simultaneously.
- `return_book()` marks a loan returned, restores one available copy and calculates ₹5 per overdue day. Edit `v_fine_per_day` in the SQL function to change the rate.
- `record_fine_payment()` records payments and updates the fine balance safely.
- A trigger creates a profile when a Supabase Auth user is created; another updates `books.updated_at`.
- RLS is enabled on all application tables. The starter policy grants full application-table access to authenticated users; this is suitable for a classroom/admin demo, but production deployments should replace it with role-specific policies before inviting students.

## 6. App features
- Overview cards and category chart.
- Searchable book catalogue; add, edit and delete books.
- Student registration and searchable student list.
- Issue a book to a student with a due date.
- Return a book; database calculates late fine and updates inventory.
- Reports for active loans, overdue loans, returned books and fine totals.
- Supabase email/password sign-in.

## 7. Preview mode
If `.env` is not configured, the UI opens with clearly labelled sample preview data. Changes are not persisted in preview mode. Connect Supabase to enable real database actions.

## 8. Viva talking points
- **Why PostgreSQL?** It is relational, supports foreign keys, constraints, joins, transactions and SQL functions.
- **Why separate authors/categories?** To reduce repeated data and update anomalies (normalisation).
- **Why `book_issues`?** A student can borrow many books over time and each book can be issued repeatedly; this is a transaction/history table.
- **Why a function for issue/return?** Multiple related updates must succeed or fail together; the function runs them atomically on the database.
- **Why an index?** It speeds up common lookups, with some storage/write overhead.
- **What is RLS?** Row Level Security controls which records a signed-in database user can access.

## Notes
This is a starter academic project, not a production library deployment. Before production use, add role-specific authorisation, audit logging, backups, stronger student identity verification and a proper payment gateway if required.

## Sign-in and database access

The app now opens on a dedicated sign-in screen whenever Supabase is configured. Create an admin user in **Supabase → Authentication → Users**, then sign in with that email and password. The dashboard is not queried until a session exists, which avoids anonymous requests against tables protected for the `authenticated` role. Use the Logout icon in the sidebar profile area (or click the top-right avatar) to sign out.

Create a local `.env` file beside `package.json` using `.env.example` as a template. Do not commit `.env` or use a Supabase `service_role`/secret key in the browser. Use the project URL and publishable (or legacy anon) key.

If an authenticated user still sees `permission denied for table books`, run `supabase/fix_permissions.sql` in the Supabase SQL Editor. This restores table grants for the `authenticated` role without disabling Row Level Security. The policies in `schema.sql` must also exist.
