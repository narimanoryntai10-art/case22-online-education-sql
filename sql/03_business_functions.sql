-- ============================================================================
-- CASE 22: ONLINE EDUCATION PLATFORM (Онлайн білім беру платформасы)
-- File: sql/03_business_functions.sql
-- Purpose: Transactional SQL workflows for all 5 required business functions
-- Dialect: SQLite 3.x compatible
-- ============================================================================

PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

-- ----------------------------------------------------------------------------
-- 1-Бизнес функция: Курс дайындау (Create Course, Modules & Promo Discount)
-- ----------------------------------------------------------------------------
INSERT INTO courses (
    course_id, category_id, instructor_id, title, slug,
    description, level, language, price, is_published
) VALUES (
    9, 1, 2, 'DevOps және Docker Негіздері', 'devops-docker-basics',
    'Контейнеризация, Docker Compose және CI/CD негіздері',
    'intermediate', 'kk', 50000.00, 1
);

INSERT INTO course_modules (module_id, course_id, title, module_order) VALUES
(17, 9, '1-модуль: Docker архитектурасы және образдар', 1),
(18, 9, '2-модуль: Docker Compose және деплой', 2);

INSERT INTO course_discounts (
    discount_id, course_id, promo_code, discount_percent, valid_from, valid_to, is_active
) VALUES (
    5, 9, 'DOCKER15', 15.00, '2026-01-01 00:00:00', '2026-12-31 23:59:59', 1
);

-- ----------------------------------------------------------------------------
-- 2-Бизнес функция: Видеосабақтар қосу (Add Video Lessons to Modules)
-- ----------------------------------------------------------------------------
INSERT INTO lessons (
    lesson_id, module_id, title, lesson_type, video_url, duration_minutes, lesson_order, is_preview
) VALUES
(33, 17, 'Контейнерлер мен виртуалды машиналар айырмашылығы', 'video', 'https://cdn.edtech.kz/v/c9_l1.mp4', 22, 1, 1),
(34, 17, 'Dockerfile жазу және образ жинау',                   'video', 'https://cdn.edtech.kz/v/c9_l2.mp4', 28, 2, 0),
(35, 18, 'Docker Compose арқылы көпконтейнерлі қосымша',     'video', 'https://cdn.edtech.kz/v/c9_l3.mp4', 34, 1, 0);

-- ----------------------------------------------------------------------------
-- 5-Бизнес функция: Төлем қабылдау (Accept Payment with Discount & Auto-Enroll)
-- Студент #3 (Санжар Нұрпейісов) курс #9-ға DOCKER15 промокодымен төлем жасайды
-- ----------------------------------------------------------------------------
INSERT INTO payments (
    student_id, course_id, discount_id,
    original_amount, discount_amount, final_amount,
    payment_method, payment_status, paid_at
)
SELECT
    3 AS student_id,
    c.course_id,
    d.discount_id,
    c.price AS original_amount,
    ROUND(c.price * (COALESCE(d.discount_percent, 0) / 100.0), 2) AS discount_amount,
    ROUND(c.price - (c.price * (COALESCE(d.discount_percent, 0) / 100.0)), 2) AS final_amount,
    'kaspi' AS payment_method,
    'paid' AS payment_status,
    CURRENT_TIMESTAMP
FROM courses c
LEFT JOIN course_discounts d
    ON d.course_id = c.course_id
   AND d.promo_code = 'DOCKER15'
   AND d.is_active = 1
   AND CURRENT_TIMESTAMP BETWEEN d.valid_from AND d.valid_to
WHERE c.course_id = 9;

INSERT INTO enrollments (enrollment_id, student_id, course_id, status)
VALUES (25, 3, 9, 'in_progress');

-- Студент барлық 3 видеосабақты көріп аяқтайды
INSERT INTO lesson_progress (enrollment_id, lesson_id, is_completed, watched_seconds, completed_at) VALUES
(25, 33, 1, 1320, CURRENT_TIMESTAMP),
(25, 34, 1, 1680, CURRENT_TIMESTAMP),
(25, 35, 1, 2040, CURRENT_TIMESTAMP);

-- ----------------------------------------------------------------------------
-- 3-Бизнес функция: Тест тапсырмаларын бағалау (Evaluate Quiz Attempt)
-- ----------------------------------------------------------------------------
INSERT INTO quizzes (quiz_id, course_id, module_id, title, passing_score, max_attempts, time_limit_minutes)
VALUES (9, 9, 18, 'Docker Қорытынды тесті', 70.00, 3, 25);

INSERT INTO quiz_questions (
    question_id, quiz_id, question_text, option_a, option_b, option_c, option_d, correct_option, points
) VALUES
(25, 9, 'Образ жинауға арналған команда?', 'docker run', 'docker build', 'docker ps', 'docker stop', 'B', 50),
(26, 9, 'Көп сервисті сипаттайтын файл?',  'package.json', 'docker-compose.yml', 'Makefile', 'env.txt', 'B', 50);

-- Студент жауаптарын quiz_questions дұрыс жауаптарымен салыстырып автоматты бағалау
WITH student_answers(question_id, chosen_option) AS (
    VALUES (25, 'B'), (26, 'B')
),
graded AS (
    SELECT
        q.quiz_id,
        q.passing_score,
        SUM(CASE WHEN sa.chosen_option = qq.correct_option THEN qq.points ELSE 0 END) AS earned_points,
        SUM(qq.points) AS total_points
    FROM quizzes q
    JOIN quiz_questions qq ON qq.quiz_id = q.quiz_id
    JOIN student_answers sa ON sa.question_id = qq.question_id
    WHERE q.quiz_id = 9
    GROUP BY q.quiz_id, q.passing_score
)
INSERT INTO quiz_attempts (
    quiz_id, student_id, attempt_number, earned_points, total_points, score_percent, passed, submitted_at
)
SELECT
    g.quiz_id,
    3 AS student_id,
    1 AS attempt_number,
    g.earned_points,
    g.total_points,
    ROUND(100.0 * g.earned_points / g.total_points, 2) AS score_percent,
    CASE WHEN (100.0 * g.earned_points / g.total_points) >= g.passing_score THEN 1 ELSE 0 END AS passed,
    CURRENT_TIMESTAMP
FROM graded g;

-- ----------------------------------------------------------------------------
-- 4-Бизнес функция: Сертификат генерациялау (Generate Certificate on Completion)
-- Шарт: барлық сабақ аяқталған ЖӘНЕ қорытынды тесттен өткен (passed = 1)
-- ----------------------------------------------------------------------------
UPDATE enrollments
SET status = 'completed',
    completed_at = CURRENT_TIMESTAMP
WHERE enrollment_id = 25
  AND (
      SELECT COUNT(*) FROM lessons l
      JOIN course_modules cm ON cm.module_id = l.module_id
      WHERE cm.course_id = enrollments.course_id
  ) = (
      SELECT COUNT(*) FROM lesson_progress lp
      WHERE lp.enrollment_id = enrollments.enrollment_id
        AND lp.is_completed = 1
  )
  AND EXISTS (
      SELECT 1
      FROM quiz_attempts qa
      JOIN quizzes q ON q.quiz_id = qa.quiz_id
      WHERE q.course_id = enrollments.course_id
        AND qa.student_id = enrollments.student_id
        AND qa.passed = 1
  );

INSERT INTO certificates (enrollment_id, certificate_code, final_score, issued_at, verification_url)
SELECT
    e.enrollment_id,
    'CERT-2026-0025' AS certificate_code,
    MAX(qa.score_percent) AS final_score,
    CURRENT_TIMESTAMP,
    'https://edtech.kz/verify/CERT-2026-0025'
FROM enrollments e
JOIN quizzes q ON q.course_id = e.course_id
JOIN quiz_attempts qa ON qa.quiz_id = q.quiz_id AND qa.student_id = e.student_id
WHERE e.enrollment_id = 25
  AND e.status = 'completed'
  AND qa.passed = 1
GROUP BY e.enrollment_id;

COMMIT;

-- Тексеру сұранысы (Verification Summary)
SELECT
    c.course_id,
    c.title AS course_title,
    COUNT(DISTINCT l.lesson_id) AS lessons_added,
    p.final_amount AS paid_amount_kzt,
    qa.score_percent AS quiz_score_pct,
    e.status AS enrollment_status,
    cert.certificate_code
FROM courses c
JOIN course_modules cm ON cm.course_id = c.course_id
JOIN lessons l ON l.module_id = cm.module_id
JOIN enrollments e ON e.course_id = c.course_id AND e.enrollment_id = 25
JOIN payments p ON p.course_id = c.course_id AND p.student_id = e.student_id AND p.payment_status = 'paid'
JOIN quizzes q ON q.course_id = c.course_id
JOIN quiz_attempts qa ON qa.quiz_id = q.quiz_id AND qa.student_id = e.student_id
JOIN certificates cert ON cert.enrollment_id = e.enrollment_id
WHERE c.course_id = 9
GROUP BY c.course_id, c.title, p.final_amount, qa.score_percent, e.status, cert.certificate_code;
