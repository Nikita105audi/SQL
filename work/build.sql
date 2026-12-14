-- ОП.08 · Проект «Библиотека» · SQLite
-- Пересоздаёт базу с нуля; безопасно запускать повторно.
-- Запуск: sqlite3 library.db < build.sql
PRAGMA foreign_keys = ON;

DROP VIEW IF EXISTS v_reader_form;
DROP VIEW IF EXISTS v_catalog_menu;
DROP TABLE IF EXISTS loans;
DROP TABLE IF EXISTS copies;
DROP TABLE IF EXISTS books;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS readers;

CREATE TABLE readers (
    reader_id      INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name      TEXT NOT NULL CHECK (length(trim(full_name)) >= 3),
    phone          TEXT UNIQUE,
    email          TEXT UNIQUE,
    registered_on  TEXT NOT NULL DEFAULT (date('now')),
    is_active      INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1))
);

CREATE TABLE categories (
    category_id INTEGER PRIMARY KEY AUTOINCREMENT,
    category_name TEXT NOT NULL UNIQUE CHECK (length(trim(category_name)) > 0)
);

CREATE TABLE books (
    book_id        INTEGER PRIMARY KEY AUTOINCREMENT,
    title          TEXT NOT NULL CHECK (length(trim(title)) > 0),
    author         TEXT NOT NULL CHECK (length(trim(author)) > 0),
    category_id    INTEGER NOT NULL,
    isbn           TEXT UNIQUE,
    published_year INTEGER CHECK (published_year BETWEEN 1450 AND 2026),
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE copies (
    copy_id        INTEGER PRIMARY KEY AUTOINCREMENT,
    book_id        INTEGER NOT NULL,
    inventory_code TEXT NOT NULL UNIQUE,
    shelf_code     TEXT NOT NULL,
    status         TEXT NOT NULL DEFAULT 'AVAILABLE'
                   CHECK (status IN ('AVAILABLE', 'ON_LOAN', 'REPAIR')),
    FOREIGN KEY (book_id) REFERENCES books(book_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE loans (
    loan_id    INTEGER PRIMARY KEY AUTOINCREMENT,
    reader_id  INTEGER NOT NULL,
    copy_id    INTEGER NOT NULL,
    loan_date  TEXT NOT NULL DEFAULT (date('now')),
    due_date   TEXT NOT NULL,
    return_date TEXT,
    CHECK (date(due_date) >= date(loan_date)),
    CHECK (return_date IS NULL OR date(return_date) >= date(loan_date)),
    FOREIGN KEY (reader_id) REFERENCES readers(reader_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (copy_id) REFERENCES copies(copy_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- Один физический экземпляр не может иметь больше одной незакрытой выдачи.
CREATE UNIQUE INDEX ux_loans_one_open_per_copy
    ON loans(copy_id) WHERE return_date IS NULL;

-- Индекс для частого поиска истории выдач читателя по дате.
CREATE INDEX idx_loans_reader_date ON loans(reader_id, loan_date DESC);
CREATE INDEX idx_copies_book_status ON copies(book_id, status);

INSERT INTO categories(category_id, category_name) VALUES
 (1, 'Роман'), (2, 'Научная литература'), (3, 'История'), (4, 'Детская литература');

INSERT INTO readers(reader_id, full_name, phone, email, registered_on, is_active) VALUES
 (1, 'Анна Смирнова', '+358401112233', 'anna@example.fi', '2025-09-01', 1),
 (2, 'Михаил Иванов', '+358402223344', 'mihail@example.fi', '2025-10-12', 1),
 (3, 'Елена Кузнецова', NULL, 'elena@example.fi', '2026-01-15', 1),
 (4, 'Олег Петров', '+358403334455', NULL, '2026-02-02', 1),
 (5, 'Мария Соколова', '+358404445566', 'maria@example.fi', '2026-03-20', 1),
 (6, 'Денис Волков', '+358405556677', 'denis@example.fi', '2026-05-03', 0);

INSERT INTO books(book_id, title, author, category_id, isbn, published_year) VALUES
 (1, 'Мастер и Маргарита', 'Михаил Булгаков', 1, '978-5-17-123456-7', 1967),
 (2, 'Преступление и наказание', 'Фёдор Достоевский', 1, '978-5-17-123457-4', 1866),
 (3, 'Краткая история времени', 'Стивен Хокинг', 2, '978-5-17-123458-1', 1988),
 (4, 'Sapiens. Краткая история человечества', 'Юваль Ной Харари', 3, '978-5-17-123459-8', 2011),
 (5, 'Приключения Тома Сойера', 'Марк Твен', 4, '978-5-17-123460-4', 1876),
 (6, '1984', 'Джордж Оруэлл', 1, '978-5-17-123461-1', 1949),
 (7, 'Космос', 'Карл Саган', 2, '978-5-17-123462-8', 1980),
 (8, 'Маленький принц', 'Антуан де Сент-Экзюпери', 4, '978-5-17-123463-5', 1943);

INSERT INTO copies(copy_id, book_id, inventory_code, shelf_code, status) VALUES
 (1, 1, 'INV-0001', 'A-01', 'ON_LOAN'),
 (2, 1, 'INV-0002', 'A-01', 'AVAILABLE'),
 (3, 2, 'INV-0003', 'A-02', 'ON_LOAN'),
 (4, 3, 'INV-0004', 'B-01', 'AVAILABLE'),
 (5, 4, 'INV-0005', 'C-01', 'ON_LOAN'),
 (6, 5, 'INV-0006', 'D-01', 'AVAILABLE'),
 (7, 6, 'INV-0007', 'A-03', 'ON_LOAN'),
 (8, 7, 'INV-0008', 'B-02', 'AVAILABLE'),
 (9, 8, 'INV-0009', 'D-02', 'ON_LOAN'),
 (10, 2, 'INV-0010', 'A-02', 'AVAILABLE'),
 (11, 3, 'INV-0011', 'B-01', 'REPAIR'),
 (12, 5, 'INV-0012', 'D-01', 'AVAILABLE');

INSERT INTO loans(loan_id, reader_id, copy_id, loan_date, due_date, return_date) VALUES
 (1, 1, 1, '2026-11-25', '2026-12-09', NULL),
 (2, 2, 3, '2026-11-28', '2026-12-12', NULL),
 (3, 1, 5, '2026-11-30', '2026-12-14', NULL),
 (4, 3, 7, '2026-12-01', '2026-12-15', NULL),
 (5, 4, 9, '2026-12-02', '2026-12-16', NULL),
 (6, 1, 6, '2026-10-01', '2026-10-15', '2026-10-12'),
 (7, 2, 2, '2026-09-10', '2026-09-24', '2026-09-20'),
 (8, 1, 8, '2026-08-01', '2026-08-15', '2026-08-12'),
 (9, 5, 10, '2026-11-01', '2026-11-15', '2026-11-14'),
 (10, 2, 4, '2026-10-10', '2026-10-24', '2026-10-22');

-- Вид-меню: каталог и количество доступных экземпляров.
CREATE VIEW v_catalog_menu AS
SELECT b.book_id, b.title, b.author, c.category_name,
       COUNT(cp.copy_id) AS copies_total,
       SUM(CASE WHEN cp.status = 'AVAILABLE' THEN 1 ELSE 0 END) AS copies_available
FROM books AS b
JOIN categories AS c ON c.category_id = b.category_id
LEFT JOIN copies AS cp ON cp.book_id = b.book_id
GROUP BY b.book_id, b.title, b.author, c.category_name;

-- Вид-форма: сведения о выдачах для рабочего экрана; не включает телефон и email.
CREATE VIEW v_reader_form AS
SELECT l.loan_id, r.full_name AS reader_name, b.title, cp.inventory_code,
       l.loan_date, l.due_date, l.return_date
FROM loans AS l
JOIN readers AS r ON r.reader_id = l.reader_id
JOIN copies AS cp ON cp.copy_id = l.copy_id
JOIN books AS b ON b.book_id = cp.book_id;

-- Быстрые проверки после сборки.
SELECT 'readers' AS table_name, COUNT(*) AS row_count FROM readers
UNION ALL SELECT 'categories', COUNT(*) FROM categories
UNION ALL SELECT 'books', COUNT(*) FROM books
UNION ALL SELECT 'copies', COUNT(*) FROM copies
UNION ALL SELECT 'loans', COUNT(*) FROM loans;
