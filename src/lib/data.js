import { supabase, isSupabaseConfigured } from './supabase';
export { isSupabaseConfigured };

export const demoBooks = [
  { id: 'demo-1', title: 'Atomic Habits', author_name: 'James Clear', isbn: '9780735211292', category_name: 'Self Development', total_copies: 8, available_copies: 5, shelf_location: 'A-02', published_year: 2018 },
  { id: 'demo-2', title: 'Clean Code', author_name: 'Robert C. Martin', isbn: '9780132350884', category_name: 'Technology', total_copies: 5, available_copies: 2, shelf_location: 'T-11', published_year: 2008 },
  { id: 'demo-3', title: 'The Alchemist', author_name: 'Paulo Coelho', isbn: '9780061122415', category_name: 'Fiction', total_copies: 10, available_copies: 9, shelf_location: 'F-04', published_year: 1988 },
  { id: 'demo-4', title: 'Deep Work', author_name: 'Cal Newport', isbn: '9781455586691', category_name: 'Productivity', total_copies: 4, available_copies: 1, shelf_location: 'A-06', published_year: 2016 }
];
export const demoStudents = [
  { id: 'stu-1', full_name: 'Aarav Sharma', roll_number: 'CS2025001', email: 'aarav@example.com', department: 'CSE', year: 2 },
  { id: 'stu-2', full_name: 'Ananya Verma', roll_number: 'CS2025002', email: 'ananya@example.com', department: 'CSE', year: 3 },
  { id: 'stu-3', full_name: 'Rohan Singh', roll_number: 'CS2025003', email: 'rohan@example.com', department: 'AI & ML', year: 2 }
];
export const demoIssues = [
  { id: 'iss-1', book_id: 'demo-1', student_id: 'stu-1', issue_date: '2026-11-24', due_date: '2026-12-08', return_date: null, status: 'issued', fine_amount: 0, book_title: 'Atomic Habits', student_name: 'Aarav Sharma' },
  { id: 'iss-2', book_id: 'demo-2', student_id: 'stu-2', issue_date: '2026-11-12', due_date: '2026-11-26', return_date: null, status: 'overdue', fine_amount: 0, book_title: 'Clean Code', student_name: 'Ananya Verma' },
  { id: 'iss-3', book_id: 'demo-3', student_id: 'stu-3', issue_date: '2026-11-20', due_date: '2026-12-04', return_date: null, status: 'issued', fine_amount: 0, book_title: 'The Alchemist', student_name: 'Rohan Singh' }
];

export async function getDashboardData() {
  if (!isSupabaseConfigured) return { books: demoBooks, students: demoStudents, issues: demoIssues, live: false };
  const [books, students, issues] = await Promise.all([
    supabase.from('books').select('*, authors(name), categories(name)').order('created_at', { ascending: false }),
    supabase.from('students').select('*').order('created_at', { ascending: false }),
    supabase.from('book_issues').select('*, books(title), students(full_name)').order('created_at', { ascending: false })
  ]);
  for (const r of [books, students, issues]) if (r.error) throw r.error;
  return {
    books: (books.data || []).map(b => ({ ...b, author_name: b.authors?.name || 'Unknown', category_name: b.categories?.name || 'Uncategorised' })),
    students: students.data || [],
    issues: (issues.data || []).map(i => ({ ...i, book_title: i.books?.title || 'Deleted book', student_name: i.students?.full_name || 'Deleted student' })), live: true
  };
}
export async function saveBook(book) {
  const { author_name, category_name, authors, categories, created_at, updated_at, ...fields } = book;
  let authorId = null, categoryId = null;
  if (author_name?.trim()) {
    const { data, error } = await supabase.from('authors').upsert({ name: author_name.trim() }, { onConflict: 'name' }).select('id').single();
    if (error) throw error; authorId = data.id;
  }
  if (category_name?.trim()) {
    const { data, error } = await supabase.from('categories').upsert({ name: category_name.trim() }, { onConflict: 'name' }).select('id').single();
    if (error) throw error; categoryId = data.id;
  }
  const payload = { ...fields, author_id: authorId, category_id: categoryId };
  const result = fields.id ? await supabase.from('books').update(payload).eq('id', fields.id) : await supabase.from('books').insert(payload);
  if (result.error) throw result.error;
}
export async function deleteBook(id) { const { error } = await supabase.from('books').delete().eq('id', id); if (error) throw error; }
export async function saveStudent(student) { const { error } = await supabase.from('students').insert(student); if (error) throw error; }
export async function issueBook({ book_id, student_id, due_date }) { const { error } = await supabase.rpc('issue_book', { p_book_id: book_id, p_student_id: student_id, p_due_date: due_date }); if (error) throw error; }
export async function returnBook(issueId) { const { error } = await supabase.rpc('return_book', { p_issue_id: issueId }); if (error) throw error; }
export async function signIn(email, password) { return supabase.auth.signInWithPassword({ email, password }); }
export async function signOut() { return supabase.auth.signOut(); }
