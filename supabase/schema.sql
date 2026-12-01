-- Library Pulse | PostgreSQL schema for Supabase
-- Run this entire file in Supabase Dashboard -> SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  role text not null default 'admin' check (role in ('admin','librarian','student')),
  created_at timestamptz not null default now()
);

create table if not exists public.authors (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  created_at timestamptz not null default now()
);
create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  description text,
  created_at timestamptz not null default now()
);
create table if not exists public.books (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  isbn text unique,
  author_id uuid references public.authors(id) on delete set null,
  category_id uuid references public.categories(id) on delete set null,
  total_copies integer not null default 1 check (total_copies >= 0),
  available_copies integer not null default 1 check (available_copies >= 0),
  shelf_location text,
  published_year integer check (published_year between 1000 and 2100),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint valid_copy_count check (available_copies <= total_copies)
);
create table if not exists public.students (
  id uuid primary key default gen_random_uuid(),
  full_name text not null,
  roll_number text not null unique,
  email text unique,
  department text not null default 'CSE',
  year integer not null default 1 check (year between 1 and 4),
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);
create table if not exists public.book_issues (
  id uuid primary key default gen_random_uuid(),
  book_id uuid not null references public.books(id) on delete restrict,
  student_id uuid not null references public.students(id) on delete restrict,
  issue_date date not null default current_date,
  due_date date not null,
  return_date date,
  status text not null default 'issued' check (status in ('issued','returned')),
  fine_amount numeric(10,2) not null default 0 check (fine_amount >= 0),
  created_at timestamptz not null default now(),
  constraint due_after_issue check (due_date >= issue_date),
  constraint return_after_issue check (return_date is null or return_date >= issue_date)
);
create table if not exists public.reservations (
  id uuid primary key default gen_random_uuid(),
  book_id uuid not null references public.books(id) on delete cascade,
  student_id uuid not null references public.students(id) on delete cascade,
  reserved_at timestamptz not null default now(),
  expires_at timestamptz,
  status text not null default 'active' check (status in ('active','fulfilled','cancelled','expired'))
);
create table if not exists public.fines (
  id uuid primary key default gen_random_uuid(),
  issue_id uuid not null unique references public.book_issues(id) on delete cascade,
  amount numeric(10,2) not null check (amount >= 0),
  paid_amount numeric(10,2) not null default 0 check (paid_amount >= 0),
  status text not null default 'unpaid' check (status in ('unpaid','partial','paid')),
  created_at timestamptz not null default now(),
  constraint paid_not_over_amount check (paid_amount <= amount)
);
create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  fine_id uuid not null references public.fines(id) on delete restrict,
  amount numeric(10,2) not null check (amount > 0),
  payment_method text not null default 'cash',
  reference_note text,
  paid_at timestamptz not null default now()
);

create index if not exists idx_books_title on public.books using gin (to_tsvector('english', title));
create index if not exists idx_books_category on public.books(category_id);
create index if not exists idx_issues_student on public.book_issues(student_id);
create index if not exists idx_issues_book on public.book_issues(book_id);
create index if not exists idx_issues_due_date on public.book_issues(due_date) where return_date is null;
create index if not exists idx_reservations_active on public.reservations(book_id, reserved_at) where status = 'active';

create or replace function public.set_updated_at()
returns trigger language plpgsql as $$ begin new.updated_at = now(); return new; end; $$;
drop trigger if exists books_updated_at on public.books;
create trigger books_updated_at before update on public.books for each row execute function public.set_updated_at();

-- Atomic issue operation: locks the book row so two requests cannot issue the last copy.
create or replace function public.issue_book(p_book_id uuid, p_student_id uuid, p_due_date date)
returns uuid language plpgsql security definer set search_path = public as $$
declare v_available integer; v_issue_id uuid;
begin
  if auth.uid() is null then raise exception 'Please sign in before issuing a book'; end if;
  if p_due_date < current_date then raise exception 'Due date cannot be in the past'; end if;
  perform 1 from public.students where id = p_student_id and is_active = true;
  if not found then raise exception 'Student not found or inactive'; end if;
  select available_copies into v_available from public.books where id = p_book_id for update;
  if not found then raise exception 'Book not found'; end if;
  if v_available < 1 then raise exception 'No available copies for this book'; end if;
  if exists (select 1 from public.book_issues where book_id=p_book_id and student_id=p_student_id and return_date is null) then
    raise exception 'This student already has this book issued';
  end if;
  update public.books set available_copies = available_copies - 1 where id = p_book_id;
  insert into public.book_issues(book_id, student_id, due_date) values (p_book_id,p_student_id,p_due_date) returning id into v_issue_id;
  return v_issue_id;
end; $$;

-- Return operation: marks the loan returned, restores inventory and records the fine.
-- Fine policy: ₹5 per overdue calendar day; change v_fine_per_day to customise.
create or replace function public.return_book(p_issue_id uuid)
returns numeric language plpgsql security definer set search_path = public as $$
declare v_issue public.book_issues%rowtype; v_days integer; v_fine numeric(10,2); v_fine_per_day numeric(10,2) := 5;
begin
  if auth.uid() is null then raise exception 'Please sign in before returning a book'; end if;
  select * into v_issue from public.book_issues where id=p_issue_id for update;
  if not found then raise exception 'Issue record not found'; end if;
  if v_issue.return_date is not null then raise exception 'This book has already been returned'; end if;
  v_days := greatest(current_date - v_issue.due_date, 0);
  v_fine := v_days * v_fine_per_day;
  update public.book_issues set return_date=current_date, status='returned', fine_amount=v_fine where id=p_issue_id;
  update public.books set available_copies=least(total_copies, available_copies+1) where id=v_issue.book_id;
  if v_fine > 0 then
    insert into public.fines(issue_id, amount) values (p_issue_id,v_fine)
    on conflict (issue_id) do update set amount=excluded.amount;
  end if;
  return v_fine;
end; $$;

-- Fine payment is recorded as a separate transaction and updates paid balance.
create or replace function public.record_fine_payment(p_fine_id uuid, p_amount numeric, p_method text default 'cash', p_note text default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare v_fine public.fines%rowtype; v_payment_id uuid;
begin
  if auth.uid() is null then raise exception 'Please sign in before recording a payment'; end if;
  if p_amount <= 0 then raise exception 'Payment amount must be greater than zero'; end if;
  select * into v_fine from public.fines where id=p_fine_id for update;
  if not found then raise exception 'Fine not found'; end if;
  if v_fine.paid_amount + p_amount > v_fine.amount then raise exception 'Payment exceeds outstanding fine'; end if;
  insert into public.payments(fine_id,amount,payment_method,reference_note) values(p_fine_id,p_amount,p_method,p_note) returning id into v_payment_id;
  update public.fines set paid_amount=paid_amount+p_amount,
    status=case when paid_amount+p_amount >= amount then 'paid' else 'partial' end where id=p_fine_id;
  return v_payment_id;
end; $$;

-- Create a profile automatically when a user is created in Supabase Auth.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles(id, full_name) values(new.id, coalesce(new.raw_user_meta_data->>'full_name','')) on conflict (id) do nothing;
  return new;
end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

-- Enable RLS. The starter app is an authenticated librarian/admin workspace.
alter table public.profiles enable row level security;
alter table public.authors enable row level security;
alter table public.categories enable row level security;
alter table public.books enable row level security;
alter table public.students enable row level security;
alter table public.book_issues enable row level security;
alter table public.reservations enable row level security;
alter table public.fines enable row level security;
alter table public.payments enable row level security;

drop policy if exists "profile self read" on public.profiles;
create policy "profile self read" on public.profiles for select to authenticated using (id = auth.uid());
drop policy if exists "profile self update" on public.profiles;
create policy "profile self update" on public.profiles for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

do $$ declare t text; begin
  foreach t in array array['authors','categories','books','students','book_issues','reservations','fines','payments'] loop
    execute format('drop policy if exists "authenticated full access" on public.%I',t);
    execute format('create policy "authenticated full access" on public.%I for all to authenticated using (true) with check (true)',t);
  end loop;
end $$;

grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on public.authors, public.categories, public.books, public.students, public.book_issues, public.reservations, public.fines, public.payments to authenticated;
grant select, update on public.profiles to authenticated;
grant execute on function public.issue_book(uuid,uuid,date) to authenticated;
grant execute on function public.return_book(uuid) to authenticated;
grant execute on function public.record_fine_payment(uuid,numeric,text,text) to authenticated;
