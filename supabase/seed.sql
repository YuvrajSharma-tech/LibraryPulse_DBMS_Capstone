-- Optional sample catalogue data. Run after schema.sql.
insert into public.authors(name) values
('James Clear'),('Robert C. Martin'),('Paulo Coelho'),('Cal Newport')
on conflict (name) do nothing;
insert into public.categories(name) values
('Self Development'),('Technology'),('Fiction'),('Productivity')
on conflict (name) do nothing;
insert into public.books(title,isbn,author_id,category_id,total_copies,available_copies,shelf_location,published_year)
select v.title,v.isbn,a.id,c.id,v.total_copies,v.available_copies,v.shelf,v.year
from (values
 ('Atomic Habits','9780735211292','James Clear','Self Development',8,8,'A-02',2018),
 ('Clean Code','9780132350884','Robert C. Martin','Technology',5,5,'T-11',2008),
 ('The Alchemist','9780061122415','Paulo Coelho','Fiction',10,10,'F-04',1988),
 ('Deep Work','9781455586691','Cal Newport','Productivity',4,4,'A-06',2016)
) as v(title,isbn,author,category,total_copies,available_copies,shelf,year)
join public.authors a on a.name=v.author join public.categories c on c.name=v.category
on conflict (isbn) do nothing;
insert into public.students(full_name,roll_number,email,department,year) values
('Aarav Sharma','CS2025001','aarav@example.com','CSE',2),
('Ananya Verma','CS2025002','ananya@example.com','CSE',3),
('Rohan Singh','CS2025003','rohan@example.com','AI & ML',2)
on conflict (roll_number) do nothing;
