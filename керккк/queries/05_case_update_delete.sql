-- =========================================================
-- 05_case_update_delete.sql: CASE WHEN, UPDATE, DELETE, ALTER TABLE, DROP TABLE
-- =========================================================

-- 1. CASE: сегментация студентов по среднему прогрессу
SELECT
    e.student_id,                          -- ID студента
    s.full_name,                           -- Имя студента из таблицы students
    ROUND(AVG(e.progress_pct), 2) AS avg_progress, -- Средний прогресс студента по всем его курсам
    CASE                                   -- Начинаем условную ветку сегментации
        WHEN AVG(e.progress_pct) >= 80 THEN 'High Performer'       -- Высокий прогресс: 80% и выше
        WHEN AVG(e.progress_pct) >= 40 THEN 'Steady Learner'       -- Средний стабильный прогресс: от 40% до 79.99%
        ELSE 'At Risk / Needs Nudge'                               -- Низкий прогресс: ниже 40% (нужно напомнить/помочь)
    END AS learner_segment                 -- Имя результирующего столбца с сегментом
FROM enrollments e                         -- Таблица записей на курсы
JOIN students s
  ON s.student_id = e.student_id           -- Подтягиваем имя каждого студента
GROUP BY e.student_id, s.full_name;      -- Группируем по студенту, чтобы посчитать его средний прогресс

-- 2. CASE: категоризация курсов по цене
SELECT
    course_id,                             -- ID курса
    title,                                 -- Название курса
    price,                                 -- Текущая цена курса
    CASE                                   -- Делим курсы на ценовые сегменты
        WHEN price < 25000 THEN 'Budget'                           -- Бюджетный сегмент: цена ниже 25 000
        WHEN price <= 40000 THEN 'Standard'                        -- Стандартный сегмент: от 25 000 до 40 000 включительно
        ELSE 'Premium'                                             -- Премиум-сегмент: цена выше 40 000
    END AS price_tier                      -- Название категории цены
FROM courses;                              -- Таблица курсов

-- 3. CASE: статус сдачи теста в читаемом виде
SELECT
    attempt_id,                            -- ID попытки прохождения теста
    enrollment_id,                         -- ID записи студента на курс
    score_pct,                             -- Набранный балл в процентах
    CASE                                   -- Переводим технические поля passed и score_pct в понятный статус
        WHEN passed = TRUE AND score_pct >= 90 THEN 'Passed with Distinction' -- Сдал успешно и набрал от 90%
        WHEN passed = TRUE THEN 'Passed'                           -- Просто сдал тест (прошёл порог, но ниже 90%)
        ELSE 'Failed - Retry Allowed'                              -- Не сдал тест, доступна пересдача
    END AS result_label                    -- Итоговая метка результата
FROM quiz_attempts                         -- Таблица попыток тестов
LIMIT 20;                                  -- Ограничиваем вывод первыми 20 записями

-- 4. CASE: расчёт примерного бонуса преподавателю по рейтингу
SELECT
    instructor_id,                         -- ID преподавателя
    full_name,                             -- Имя преподавателя
    rating,                                -- Текущий рейтинг преподавателя
    CASE                                   -- Определяем надбавку по уровню рейтинга
        WHEN rating >= 4.7 THEN 'Bonus +10%'                       -- Топ-рейтинг: от 4.7 и выше
        WHEN rating >= 4.2 THEN 'Bonus +5%'                        -- Хороший рейтинг: от 4.2 до 4.69
        ELSE 'Standard Share'                                      -- Базовая доля без доп. бонуса
    END AS bonus_tier                      -- Категория бонуса
FROM instructors;                          -- Таблица преподавателей

-- DML: 2 UPDATE и 1 DELETE

-- Обновление 1: поднимаем цену на 5% для опубликованных курсов уровня Advanced
UPDATE courses                             -- Изменяем таблицу courses
SET price = ROUND((price * 1.05)::numeric, 2) -- Увеличиваем цену на 5% и округляем до 2 знаков после запятой
WHERE difficulty_level = 'Advanced'        -- Только продвинутый уровень сложности
  AND status = 'Published';                -- И только уже опубликованные курсы

-- Обновление 2: проставляем статус Completed и дату завершения тем, у кого прогресс 100%
UPDATE enrollments                         -- Изменяем таблицу записей на курсы
SET status = 'Completed',                  -- Меняем статус на завершённый
    completed_at = CURRENT_TIMESTAMP       -- Фиксируем текущую метку времени завершения
WHERE progress_pct = 100.00                -- Только для полностью пройденных курсов (100%)
  AND status <> 'Completed';               -- Не перезаписываем те, у которых статус Completed уже стоит

-- Удаление: убираем неопубликованные отзывы с оценкой 1
DELETE FROM reviews                        -- Удаляем строки из таблицы отзывов
WHERE rating = 1                           -- Оценка равна 1
  AND is_published = FALSE;                -- И отзыв не опубликован

-- DDL: 2 ALTER TABLE и 1 DROP TABLE (на отдельной тестовой таблице)

-- Изменение структуры 1: добавляем столбец языка курса с значением по умолчанию
ALTER TABLE courses                        -- Меняем структуру таблицы courses
    ADD COLUMN IF NOT EXISTS language VARCHAR(30) NOT NULL DEFAULT 'Russian/Kazakh'; -- Новый столбец language, если его ещё нет

-- Изменение структуры 2: увеличиваем максимальную длину промокода с 40 до 60 символов
ALTER TABLE course_discounts               -- Меняем структуру таблицы скидок
    ALTER COLUMN promo_code TYPE VARCHAR(60); -- Расширяем тип столбца promo_code

-- Создание и удаление тестовой таблицы: сначала создаём временную таблицу, затем удаляем её
CREATE TABLE IF NOT EXISTS temp_test_logs ( -- Создаём тестовую таблицу temp_test_logs, если она ещё не существует
    log_id SERIAL PRIMARY KEY,             -- Автоинкрементный первичный ключ
    note TEXT                              -- Текстовое поле для заметок
);
DROP TABLE IF EXISTS temp_test_logs;       -- Удаляем тестовую таблицу, чтобы не оставлять лишних объектов в базе

-- Примечание: в пояснениях выше пороговые значения написаны словами вместо символов сравнения.
