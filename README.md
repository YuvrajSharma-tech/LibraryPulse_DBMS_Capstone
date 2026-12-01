# Library Pulse – Library Management System

Library Pulse is a web-based Library Management System designed to simplify and organize the daily operations of a college library.

The project provides a centralized platform to manage books, authors, categories, students, book issues, returns and fines. It aims to reduce manual record-keeping and make library management more efficient.

## Features

- Dashboard: Overview of library activities and statistics.
- Book Management: Add, edit, delete and search for books.
- Author Management: Organize books by their authors.
- Category Management: Classify books into different categories.
- Student Management: Maintain student records.
- Book Issue & Return: Track borrowed books and their return dates.
- Fine Management: Calculate fines for overdue books.
- Reservations: Database support for book reservations.
- Reports: View library statistics and activity summaries.

## Technologies Used

| Technology | Purpose |
|---|---|
| React.js | Frontend development |
| Vite | Development and build tool |
| Tailwind CSS | UI styling |
| Supabase | Backend services |
| PostgreSQL | Relational database |
| SQL | Database queries and operations |
| Recharts | Charts and data visualization |

## Database Structure

The project uses PostgreSQL through Supabase.

The database contains nine main application tables:

1. profiles
2. authors
3. categories
4. books
5. students
6. book_issues
7. reservations
8. fines
9. payments

The database uses primary keys, foreign keys, constraints, indexes, functions and triggers to maintain data integrity and manage relationships between records.

## Getting Started

Follow these steps to run the project locally.

### 1. Clone the repository

git clone YOUR_REPOSITORY_URL
### 2. Open the project folder

cd library-pulse
### 3. Install dependencies

npm install
### 4. Configure environment variables

Create a .env file in the root directory of the project.

Add your Supabase credentials:

VITE_SUPABASE_URL=your_supabase_project_url
VITE_SUPABASE_ANON_KEY=your_supabase_publishable_key
Replace the placeholder values with your own Supabase project details.

### 5. Set up the database

- Open your Supabase project.
- Navigate to the SQL Editor.
- Execute the SQL commands from supabase/schema.sql.
- Execute supabase/seed.sql to insert sample data.

### 6. Start the development server

npm run dev
Open the local URL displayed in your terminal to access the application.

## Project Structure

library-pulse/
│
├── public/
├── src/
│   ├── components/
│   ├── lib/
│   ├── App.jsx
│   └── main.jsx
│
├── supabase/
│   ├── schema.sql
│   └── seed.sql
│
├── index.html
├── package.json
├── .env.example
└── README.md
## Database Operations

The database handles important library operations, including:

- Managing book and student records.
- Maintaining book issue and return history.
- Updating available book quantities.
- Calculating overdue fines.
- Recording fine payments.

Database functions and triggers help automate selected operations.

## Future Improvements

- A dedicated student portal.
- Improved role-based access control.
- Complete book reservation management.
- Online fine payment integration.
- Advanced search and reporting features.
- Enhanced authentication and security.

## Purpose

This project was developed as an academic DBMS project to demonstrate the practical implementation of relational database concepts, SQL operations, database relationships and a web-based application.

---

Library Pulse – Making Library Management Simpler.
