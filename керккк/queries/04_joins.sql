-- =========================================================
-- 04_joins.sql: Соединение таблиц (INNER JOIN, LEFT JOIN, RIGHT JOIN, UNION)
-- =========================================================

-- 1. INNER JOIN (3 таблицы): курсы, имя преподавателя и категория
SELECT
    c.course_id,                         -- ID курса
    c.title AS course_title,             -- Название курса
    i.full_name AS instructor_name,      -- Имя преподавателя, который ведёт курс
    cc.category_name,                    -- Название категории курса
    c.price                              -- Цена курса
FROM courses c                           -- Основная таблица курсов (псевдоним c)
INNER JOIN instructors i
  ON i.instructor_id = c.instructor_id   -- Подтягиваем преподавателя по совпадению ID
INNER JOIN course_categories cc
  ON cc.category_id = c.category_id;   -- Подтягиваем категорию по совпадению ID

-- 2. INNER JOIN (4 таблицы): студенты, курсы, статусы и суммы оплат
SELECT
    s.full_name AS student_name,         -- Имя студента
    c.title AS course_title,             -- Название курса
    e.status AS enrollment_status,       -- Статус записи на курс (Active, Completed и т.д.)
    p.amount,                            -- Сумма платежа
    p.payment_status                     -- Статус платежа (Paid, Pending, Refunded и т.д.)
FROM enrollments e                       -- Таблица записей студентов на курсы
INNER JOIN students s
  ON s.student_id = e.student_id         -- Соединяем с таблицей студентов
INNER JOIN courses c
  ON c.course_id = e.course_id           -- Соединяем с таблицей курсов
INNER JOIN payments p
  ON p.enrollment_id = e.enrollment_id;  -- Соединяем с таблицей платежей по записи

-- 3. LEFT JOIN: все курсы и количество записей (включая курсы без записей)
SELECT
    c.course_id,                         -- ID курса
    c.title,                             -- Название курса
    COUNT(e.enrollment_id) AS enrollments_count -- Сколько студентов записалось (0, если записей нет)
FROM courses c                           -- Левая таблица — все курсы
LEFT JOIN enrollments e
  ON e.course_id = c.course_id           -- LEFT JOIN сохраняет все курсы, даже без совпадений в enrollments
GROUP BY c.course_id, c.title            -- Группируем по каждому курсу для подсчёта записей
ORDER BY enrollments_count DESC;         -- Сначала самые популярные курсы по числу записей

-- 4. LEFT JOIN: студенты и их выданные сертификаты (показать даже тех, у кого сертификата нет)
SELECT
    s.student_id,                        -- ID студента
    s.full_name,                         -- Имя студента
    cert.certificate_code,               -- Код сертификата (будет NULL, если сертификата нет)
    cert.issued_at                       -- Дата выдачи сертификата (будет NULL, если не выдан)
FROM students s                          -- Левая таблица — все студенты
LEFT JOIN enrollments e
  ON e.student_id = s.student_id         -- Подключаем записи студента на курсы (сохраняя всех студентов)
LEFT JOIN certificates cert
  ON cert.enrollment_id = e.enrollment_id -- Подключаем сертификат (сохраняя записи без сертификата)
ORDER BY s.student_id;                   -- Сортируем по ID студента

-- 5. RIGHT JOIN: все попытки тестов и названия курсов
SELECT
    qa.attempt_id,                       -- ID попытки прохождения теста
    qa.score_pct,                        -- Набранный балл в процентах
    qa.passed,                           -- Прошёл тест или нет (TRUE / FALSE)
    q.title AS quiz_title,               -- Название теста
    c.title AS course_title              -- Название курса, к которому относится тест
FROM courses c                           -- Левая таблица курсов
RIGHT JOIN quizzes q
  ON q.course_id = c.course_id           -- Правая таблица тестов
RIGHT JOIN quiz_attempts qa
  ON qa.quiz_id = q.quiz_id              -- RIGHT JOIN сохраняет все строки из правой таблицы (попытки тестов)
ORDER BY qa.attempt_id                   -- Сортируем по ID попытки
LIMIT 20;                                -- Выводим первые 20 строк

-- 6. FULL OUTER JOIN (через UNION для надёжности/наглядности): категории и курсы
SELECT
    cc.category_name,                    -- Название категории
    c.title AS course_title              -- Название курса
FROM course_categories cc                -- Первая ветка: все категории + подходящие курсы
LEFT JOIN courses c
  ON c.category_id = cc.category_id

UNION                                    -- Объединяем левое и правое соединение и убираем дубликаты

SELECT
    cc.category_name,                    -- Название категории
    c.title AS course_title              -- Название курса
FROM course_categories cc                -- Вторая ветка: все курсы + подходящие категории
RIGHT JOIN courses c
  ON c.category_id = cc.category_id;

-- 7. JOIN с отзывами и оценками: средний рейтинг по преподавателям
SELECT
    i.instructor_id,                     -- ID преподавателя
    i.full_name,                         -- Имя преподавателя
    ROUND(AVG(r.rating), 2) AS avg_review_rating, -- Средняя оценка по отзывам (до сотых)
    COUNT(r.review_id) AS reviews_count  -- Количество отзывов по курсам преподавателя
FROM instructors i                       -- Начинаем со всех преподавателей
LEFT JOIN courses c
  ON c.instructor_id = i.instructor_id   -- Курсы преподавателя
LEFT JOIN enrollments e
  ON e.course_id = c.course_id           -- Записи студентов на эти курсы
LEFT JOIN reviews r
  ON r.enrollment_id = e.enrollment_id   -- Отзывы студентов по записям
GROUP BY i.instructor_id, i.full_name    -- Группируем по преподавателю
ORDER BY avg_review_rating DESC NULLS LAST; -- Сначала лучшие оценки, пустые в конец

-- 8. JOIN по модулям и урокам: суммарная длительность уроков каждого курса
SELECT
    c.course_id,                         -- ID курса
    c.title,                             -- Название курса
    COALESCE(SUM(l.duration_minutes), 0) AS total_lesson_minutes -- Сумма минут уроков (0, если уроков нет)
FROM courses c                           -- Все курсы
LEFT JOIN course_modules cm
  ON cm.course_id = c.course_id          -- Модули курса
LEFT JOIN lessons l
  ON l.module_id = cm.module_id          -- Уроки внутри каждого модуля
GROUP BY c.course_id, c.title            -- Группируем по курсу
ORDER BY total_lesson_minutes DESC;      -- Сначала самые длинные курсы по минутам уроков

-- 9. UNION по 3 таблицам: объединяем списки участников платформы (студенты и преподаватели) с привязкой к курсам/обучению
SELECT
    s.student_id AS person_id,           -- ID студента (приводим к общему имени столбца person_id)
    s.full_name,                         -- Имя студента
    'Student' AS role_type,              -- Фиксированная метка роли: студент
    c.title AS course_title              -- Название курса, на который записан студент
FROM students s                          -- Таблица 1: студенты
JOIN enrollments e
  ON e.student_id = s.student_id         -- Таблица 2: записи на курсы
JOIN courses c
  ON c.course_id = e.course_id           -- Таблица 3: курсы

UNION                                    -- Объединяем два набора строк с одинаковой структурой столбцов

SELECT
    i.instructor_id AS person_id,        -- ID преподавателя (совместимый тип и то же имя столбца)
    i.full_name,                         -- Имя преподавателя
    'Instructor' AS role_type,           -- Фиксированная метка роли: преподаватель
    c.title AS course_title              -- Название курса, который ведёт преподаватель
FROM instructors i                       -- Таблица 1: преподаватели
JOIN courses c
  ON c.instructor_id = i.instructor_id; -- Таблица 2: курсы
