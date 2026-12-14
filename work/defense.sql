-- ОП.08 · «Библиотека» · демонстрация защиты данных в SQLite
-- Запуск в терминале: sqlite3 library.db < defense.sql
-- Или откройте файл в sqlite3 и выполняйте блоками, чтобы вслух показать результат.
.bail off
.headers on
.mode column
PRAGMA foreign_keys = ON;

-- 1) Реальные проверки ограничений. Снимите комментарий с ОДНОЙ команды,
-- выполните, покажите текст ошибки, затем восстановите исходную базу через build.sql.
-- В SQLite обычно будет сообщение вида:
--   NOT NULL constraint failed: ...
--   CHECK constraint failed: ...
--   UNIQUE constraint failed: ...
--   FOREIGN KEY constraint failed
-- INSERT INTO readers(full_name) VALUES (NULL);
-- INSERT INTO readers(full_name, phone) VALUES ('Тестовый читатель', '+358401112233');
-- INSERT INTO loans(reader_id, copy_id, loan_date, due_date) VALUES (999, 2, '2026-12-14', '2026-12-28');
-- INSERT INTO books(title, author, category_id, published_year) VALUES ('Будущая книга', 'Автор', 1, 2035);
-- DELETE FROM readers WHERE reader_id = 1;
-- Удаление читателя с историей/выдачей запрещено внешним ключом ON DELETE RESTRICT.

-- 2) Представления для приложения.
SELECT 'Меню каталога: ' AS demo;
SELECT title, author, category_name, copies_available FROM v_catalog_menu ORDER BY title;
SELECT 'Форма выдач без телефона/email: ' AS demo;
SELECT loan_id, reader_name, title, inventory_code, due_date FROM v_reader_form ORDER BY loan_id;
-- SQLite не имеет GRANT/ролей и не умеет запретить SELECT из конкретной таблицы,
-- если пользователь получил доступ к файлу БД. Безопасный вид здесь — проекция
-- для приложения, а не граница безопасности ОС/СУБД. Для настоящего сокрытия
-- таблиц используйте серверную СУБД с правами на представления.

-- 3) Ограниченный режим гостя: запускать отдельно, не из текущей записи.
-- Выйти из sqlite3, затем выполнить:
--   sqlite3 -readonly library.db
-- Гость сможет читать базу, а команда записи завершится ошибкой:
--   attempt to write a readonly database
-- В Python аналогично:
--   sqlite3.connect('file:library.db?mode=ro', uri=True)
-- Это защищает от записи, но не скрывает таблицы: SQLite не предоставляет роли.

-- 4) Транзакция с фиксацией (COMMIT).
-- Эта демонстрация использует экземпляр 12, свободный после build.sql.
BEGIN;
INSERT INTO loans(reader_id, copy_id, loan_date, due_date)
VALUES (5, 12, '2026-12-14', '2026-12-28');
UPDATE copies SET status = 'ON_LOAN' WHERE copy_id = 12;
COMMIT;
SELECT 'После COMMIT: выдача сохранена' AS result;
SELECT loan_id, reader_id, copy_id, loan_date, due_date
FROM loans WHERE copy_id = 12 AND return_date IS NULL;

-- 5) Транзакция с ошибкой и откатом (ROLLBACK).
-- Вторая вставка нарушает CHECK: срок возврата не может быть раньше выдачи.
-- sqlite3 покажет CHECK constraint failed, затем выполнит ROLLBACK.
BEGIN;
UPDATE copies SET status = 'ON_LOAN' WHERE copy_id = 6;
INSERT INTO loans(reader_id, copy_id, loan_date, due_date)
VALUES (2, 6, '2026-12-14', '2026-12-01');
ROLLBACK;
SELECT 'После ROLLBACK: экземпляр 6 доступен' AS result;
SELECT copy_id, status FROM copies WHERE copy_id = 6;
SELECT COUNT(*) AS open_loans_for_copy_6
FROM loans WHERE copy_id = 6 AND return_date IS NULL;

-- Перед повторным показом транзакции пересоберите базу: sqlite3 library.db < build.sql
