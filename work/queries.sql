-- ОП.08 · Проект «Библиотека» · 10 демонстрационных запросов
-- Запуск: sqlite3 library.db < queries.sql
.headers on
.mode column

-- 1. Вид-меню: каталог и доступные экземпляры.
SELECT title, author, category_name, copies_total, copies_available
FROM v_catalog_menu
ORDER BY title;

-- 2. Открытые выдачи: JOIN четырёх таблиц, включая читателя и экземпляр.
SELECT r.full_name, b.title, cp.inventory_code, l.loan_date, l.due_date
FROM loans AS l
JOIN readers AS r ON r.reader_id = l.reader_id
JOIN copies AS cp ON cp.copy_id = l.copy_id
JOIN books AS b ON b.book_id = cp.book_id
WHERE l.return_date IS NULL
ORDER BY l.due_date;

-- 3. Сколько книг разных категорий и сколько из них доступно.
SELECT c.category_name,
       COUNT(DISTINCT b.book_id) AS titles,
       SUM(CASE WHEN cp.status = 'AVAILABLE' THEN 1 ELSE 0 END) AS available_copies
FROM categories AS c
LEFT JOIN books AS b ON b.category_id = c.category_id
LEFT JOIN copies AS cp ON cp.book_id = b.book_id
GROUP BY c.category_id, c.category_name
ORDER BY c.category_id;

-- 4. Читатели с более чем двумя выдачами: агрегат фильтруется в HAVING.
SELECT r.full_name, COUNT(l.loan_id) AS loan_count
FROM readers AS r
JOIN loans AS l ON l.reader_id = r.reader_id
GROUP BY r.reader_id, r.full_name
HAVING COUNT(l.loan_id) > 2
ORDER BY loan_count DESC, r.full_name;

-- 5. Просроченные невозвращённые книги на дату защиты 14.12.2026.
SELECT r.full_name, b.title, l.due_date,
       CAST(julianday('2026-12-14') - julianday(l.due_date) AS INTEGER) AS days_overdue
FROM loans AS l
JOIN readers AS r ON r.reader_id = l.reader_id
JOIN copies AS cp ON cp.copy_id = l.copy_id
JOIN books AS b ON b.book_id = cp.book_id
WHERE l.return_date IS NULL AND date(l.due_date) < date('2026-12-14')
ORDER BY l.due_date;

-- 6. Читатели, у которых сейчас нет открытой выдачи (LEFT JOIN).
SELECT r.full_name
FROM readers AS r
LEFT JOIN loans AS l ON l.reader_id = r.reader_id AND l.return_date IS NULL
WHERE l.loan_id IS NULL
ORDER BY r.reader_id;

-- 7. Индексируемый запрос: план должен показать SEARCH loans USING INDEX idx_loans_reader_date.
EXPLAIN QUERY PLAN
SELECT loan_id, loan_date, due_date, return_date
FROM loans
WHERE reader_id = 1
ORDER BY loan_date DESC;

-- 8. Итоговые количества: открытые, возвращённые, всего.
SELECT COUNT(*) AS all_loans,
       SUM(CASE WHEN return_date IS NULL THEN 1 ELSE 0 END) AS open_loans,
       SUM(CASE WHEN return_date IS NOT NULL THEN 1 ELSE 0 END) AS returned_loans
FROM loans;

-- 9. NULL в данных: читатели, не указавшие телефон.
SELECT reader_id, full_name
FROM readers
WHERE phone IS NULL;

-- 10. Безопасная проекция для интерфейса выдач: контактные поля не включены.
SELECT loan_id, reader_name, title, inventory_code, due_date, return_date
FROM v_reader_form
ORDER BY loan_id;
