-- =========================================================
-- 06_business_analysis.sql: Бизнес-аналитика для Case 22 (Онлайн-школа)
-- =========================================================

-- 1. Completion Rate (процент полного прохождения) по каждому курсу
SELECT
    c.course_id,                         -- ID курса
    c.title,                             -- Название курса
    COUNT(e.enrollment_id) AS total_enrollments, -- Общее число записей студентов на этот курс
    COUNT(*) FILTER (WHERE e.status = 'Completed') AS completed_enrollments, -- Сколько записей дошли до статуса Completed
    ROUND(                               -- Округляем итоговый процент до 2 знаков после запятой
        100.0 * COUNT(*) FILTER (WHERE e.status = 'Completed') -- Доля завершённых в процентах
        / NULLIF(COUNT(e.enrollment_id), 0), -- NULLIF защищает от деления на ноль, если записей 0
        2
    ) AS completion_rate_pct             -- Итоговый процент полного прохождения курса
FROM courses c                           -- Берём все курсы
LEFT JOIN enrollments e
  ON e.course_id = c.course_id           -- Подключаем записи на курсы (сохраняем даже курсы без записей)
GROUP BY c.course_id, c.title            -- Группируем по каждому курсу
ORDER BY completion_rate_pct DESC NULLS LAST; -- Сначала курсы с самым высоким Completion Rate, пустые в конец

-- 2. Средний балл за тесты и процент успешных попыток по курсам
SELECT
    c.course_id,                         -- ID курса
    c.title,                             -- Название курса
    COUNT(qa.attempt_id) AS total_attempts, -- Сколько всего попыток сдачи тестов по курсу
    ROUND(AVG(qa.score_pct), 2) AS avg_score_pct, -- Средний балл за тесты в процентах
    ROUND(                               -- Считаем процент успешных попыток сдач
        100.0 * AVG(CASE WHEN qa.passed THEN 1 ELSE 0 END), -- Переводим TRUE в 1, FALSE в 0 и берём среднее в %
        2
    ) AS pass_rate_pct                   -- Доля успешных попыток в процентах
FROM courses c                           -- Таблица курсов
JOIN quizzes q
  ON q.course_id = c.course_id           -- Привязываем тесты к курсам
LEFT JOIN quiz_attempts qa
  ON qa.quiz_id = q.quiz_id              -- Подключаем попытки прохождения тестов (даже если попыток пока не было)
GROUP BY c.course_id, c.title            -- Группируем по курсу
ORDER BY avg_score_pct DESC NULLS LAST;  -- Сначала курсы с самым высоким средним баллом по тестам

-- 3. Самые прибыльные авторы-преподаватели (по оплаченным платежам и их доле)
SELECT
    i.instructor_id,                     -- ID преподавателя
    i.full_name,                         -- Имя преподавателя
    i.specialization,                    -- Специализация преподавателя
    COALESCE(SUM(p.amount) FILTER (WHERE p.payment_status = 'Paid'), 0) AS gross_revenue, -- Сумма только оплаченных заказов (0, если оплат нет)
    ROUND(                               -- Считаем выплату преподавателю с учётом его процента
        COALESCE(SUM(p.amount) FILTER (WHERE p.payment_status = 'Paid'), 0)
        * (i.revenue_share_pct / 100.0), -- Переводим процент доли (например, 50.00) в долю 0.50
        2
    ) AS instructor_earnings             -- Расчётный доход самого преподавателя
FROM instructors i                       -- Все преподаватели
LEFT JOIN courses c
  ON c.instructor_id = i.instructor_id   -- Курсы преподавателя
LEFT JOIN enrollments e
  ON e.course_id = c.course_id           -- Записи студентов на эти курсы
LEFT JOIN payments p
  ON p.enrollment_id = e.enrollment_id   -- Платежи по записям
GROUP BY i.instructor_id, i.full_name, i.specialization, i.revenue_share_pct -- Группируем по преподавателю и его ставке
ORDER BY gross_revenue DESC;             -- Сначала преподаватели с наибольшей оплаченной выручкой

-- 4. Динамика выручки и числа оплат по месяцам
SELECT
    DATE_TRUNC('month', paid_at)::date AS month_start, -- Обрезаем дату оплаты до начала месяца и приводим к типу DATE
    COUNT(*) AS paid_orders,             -- Количество оплаченных заказов за этот месяц
    SUM(amount) AS monthly_revenue       -- Общая сумма выручки за месяц
FROM payments                            -- Таблица платежей
WHERE payment_status = 'Paid'            -- Учитываем только успешно оплаченные платежи
GROUP BY DATE_TRUNC('month', paid_at)   -- Группируем по каждому календарному месяцу
ORDER BY month_start;                    -- Сортируем по хронологии от ранних месяцев к более поздним

-- 5. Эффективность промокодов / скидок
SELECT
    cd.promo_code,                       -- Код промокода
    cd.discount_pct,                     -- Процент скидки по промокоду
    COUNT(p.payment_id) AS payments_with_promo, -- Сколько раз этот промокод применили в платежах
    COALESCE(SUM(p.amount) FILTER (WHERE p.payment_status = 'Paid'), 0) AS discounted_revenue -- Выручка по оплаченным заказам с этим промокодом
FROM course_discounts cd                 -- Таблица промокодов и скидок
LEFT JOIN payments p
  ON p.discount_id = cd.discount_id      -- Подключаем платежи по ID скидки (сохраняем даже неиспользованные промокоды)
GROUP BY cd.discount_id, cd.promo_code, cd.discount_pct -- Группируем по каждому промокоду
ORDER BY payments_with_promo DESC;       -- Сначала самые используемые промокоды
