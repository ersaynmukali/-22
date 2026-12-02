-- =========================================================
-- 03_aggregation.sql: Агрегатные функции, GROUP BY и HAVING
-- =========================================================

-- 1. Общие агрегаты по оплатам (COUNT, SUM, AVG, MIN, MAX)
SELECT
    COUNT(*) AS total_paid_payments,     -- Сколько всего успешных оплат прошло
    SUM(amount) AS total_revenue,        -- Общая сумма выручки по всем успешным оплатам
    ROUND(AVG(amount), 2) AS avg_payment,-- Средний платёж, округлённый до 2 знаков после запятой
    MIN(amount) AS min_payment,        -- Минимальная сумма успешного платежа
    MAX(amount) AS max_payment         -- Максимальная сумма успешного платежа
FROM payments                          -- Берём данные из таблицы платежей
WHERE payment_status = 'Paid';         -- Считаем только оплаченные транзакции (без возвратов и ожидающих)

-- 2. GROUP BY по статусу записей на курсы
SELECT
    status,                              -- Статус записи на курс (Active, Completed, Dropped, Paused)
    COUNT(*) AS enrollments_count,       -- Количество записей студентов в этом статусе
    ROUND(AVG(progress_pct), 2) AS avg_progress -- Средний прогресс прохождения курса для статуса
FROM enrollments                       -- Таблица записей студентов на курсы
GROUP BY status                        -- Группируем строки по статусу записи
ORDER BY enrollments_count DESC;       -- Сначала показываем статусы, в которых больше всего записей

-- 3. GROUP BY по способам оплаты с суммой и средним чеком
SELECT
    payment_method,                      -- Способ оплаты (Kaspi, Card, BankTransfer, PayPal и т.д.)
    COUNT(*) AS tx_count,                -- Количество успешных операций по этому способу
    SUM(amount) AS revenue,              -- Суммарная выручка по способу оплаты
    ROUND(AVG(amount), 2) AS avg_amount  -- Средний чек по способу оплаты (округление до сотых)
FROM payments                          -- Таблица платежей
WHERE payment_status = 'Paid'          -- Учитываем только оплаченные платежи
GROUP BY payment_method                -- Группируем по способу оплаты
ORDER BY revenue DESC;                 -- Сортируем от самого прибыльного способа оплаты к меньшему

-- 4. WHERE + HAVING: категории курсов с 2 и более опубликованными курсами и средней ценой больше 25000
SELECT
    category_id,                         -- ID категории курса
    COUNT(*) AS published_courses,       -- Количество опубликованных курсов в категории
    ROUND(AVG(price), 2) AS avg_price    -- Средняя цена опубликованных курсов в категории
FROM courses                           -- Таблица курсов
WHERE status = 'Published'             -- Сначала отбираем только опубликованные курсы (до группировки)
GROUP BY category_id                   -- Группируем по категории
HAVING COUNT(*) >= 2                   -- Оставляем категории минимум с 2 курсами
   AND AVG(price) > 25000              -- И со средней ценой строго больше 25000
ORDER BY avg_price DESC;               -- Сортируем по убыванию средней цены

-- 5. WHERE + HAVING: студенты с 3 и более записями на курсы и средним прогрессом не ниже 45%
SELECT
    student_id,                          -- ID студента
    COUNT(*) AS courses_count,           -- Сколько курсов числится у студента (без брошенных)
    ROUND(AVG(progress_pct), 2) AS avg_progress -- Средний процент прогресса по его курсам
FROM enrollments                       -- Таблица записей на курсы
WHERE status <> 'Dropped'              -- Исключаем записи со статусом Dropped (отчислен/бросил)
GROUP BY student_id                    -- Группируем по каждому студенту
HAVING COUNT(*) >= 3                   -- Берём только тех, у кого от 3 записей
   AND AVG(progress_pct) >= 45         -- И средний прогресс от 45% и выше
ORDER BY avg_progress DESC;            -- Сначала студенты с наибольшим средним прогрессом

-- 6. HAVING по тестам: квизы с 8 и более попытками и средним баллом не ниже 70
SELECT
    quiz_id,                             -- ID теста
    COUNT(*) AS attempts_count,          -- Общее число попыток сдачи этого теста
    ROUND(AVG(score_pct), 2) AS avg_score-- Средний балл за тест в процентах
FROM quiz_attempts                     -- Таблица попыток прохождения тестов
GROUP BY quiz_id                       -- Группируем по тесту
HAVING COUNT(*) >= 8                   -- Оставляем тесты, по которым набралось минимум 8 попыток
   AND AVG(score_pct) >= 70            -- И средний балл не ниже 70%
ORDER BY avg_score DESC;               -- Сначала тесты с самым высоким средним баллом
