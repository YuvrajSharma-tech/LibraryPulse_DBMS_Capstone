-- Run this only if an authenticated Library Pulse user still gets
-- "permission denied for table books" after running schema.sql and signing in.
-- This grants table privileges to authenticated users; it does NOT disable RLS.
grant usage on schema public to authenticated;
grant select, insert, update, delete on
  public.authors,
  public.categories,
  public.books,
  public.students,
  public.book_issues,
  public.reservations,
  public.fines,
  public.payments
 to authenticated;
grant select, update on public.profiles to authenticated;

notify pgrst, 'reload schema';
