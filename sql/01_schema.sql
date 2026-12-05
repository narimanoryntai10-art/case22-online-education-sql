-- ============================================================================
-- CASE 22: ONLINE EDUCATION PLATFORM (Онлайн білім беру платформасы)
-- File: sql/01_schema.sql
-- Purpose: 15 mandatory tables, constraints, indexes, and analytical views
-- Dialect: SQLite 3.x / ANSI SQL compatible
-- ============================================================================

PRAGMA foreign_keys = ON;

DROP VIEW IF EXISTS vw_top_instructors;
DROP VIEW IF EXISTS vw_quiz_score_summary;
DROP VIEW IF EXISTS vw_course_completion_rate;

DROP TABLE IF EXISTS reviews;
DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS certificates;
DROP TABLE IF EXISTS quiz_attempts;
DROP TABLE IF EXISTS quiz_questions;
DROP TABLE IF EXISTS quizzes;
DROP TABLE IF EXISTS lesson_progress;
DROP TABLE IF EXISTS enrollments;
DROP TABLE IF EXISTS course_discounts;
DROP TABLE IF EXISTS lessons;
DROP TABLE IF EXISTS course_modules;
DROP TABLE IF EXISTS courses;
DROP TABLE IF EXISTS course_categories;
DROP TABLE IF EXISTS instructors;
DROP TABLE IF EXISTS students;

-- 1. Студенттер (Students)
CREATE TABLE students (
    student_id    INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name     VARCHAR(120) NOT NULL,
    email         VARCHAR(150) NOT NULL UNIQUE,
    phone         VARCHAR(30),
    city          VARCHAR(80),
    registered_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    is_active     INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1))
);

-- 2. Автор-оқытушылар (Instructors)
CREATE TABLE instructors (
    instructor_id     INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name         VARCHAR(120) NOT NULL,
    email             VARCHAR(150) NOT NULL UNIQUE,
    specialization    VARCHAR(120) NOT NULL,
    bio               TEXT,
    revenue_share_pct NUMERIC(5,2) NOT NULL DEFAULT 70.00 CHECK (revenue_share_pct > 0 AND revenue_share_pct <= 100),
    joined_at         TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 3. Курс санаттары (Course Categories)
CREATE TABLE course_categories (
    category_id   INTEGER PRIMARY KEY AUTOINCREMENT,
    category_name VARCHAR(100) NOT NULL UNIQUE,
    description   TEXT
);

-- 4. Курстар (Courses)
CREATE TABLE courses (
    course_id     INTEGER PRIMARY KEY AUTOINCREMENT,
    category_id   INTEGER NOT NULL,
    instructor_id INTEGER NOT NULL,
    title         VARCHAR(180) NOT NULL,
    slug          VARCHAR(180) NOT NULL UNIQUE,
    description   TEXT,
    level         VARCHAR(30) NOT NULL CHECK (level IN ('beginner', 'intermediate', 'advanced')),
    language      VARCHAR(20) NOT NULL DEFAULT 'kk',
    price         NUMERIC(10,2) NOT NULL CHECK (price >= 0),
    is_published  INTEGER NOT NULL DEFAULT 1 CHECK (is_published IN (0, 1)),
    created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (category_id) REFERENCES course_categories(category_id) ON DELETE RESTRICT,
    FOREIGN KEY (instructor_id) REFERENCES instructors(instructor_id) ON DELETE RESTRICT
);

-- 5. Курс модульдері (Course Modules)
CREATE TABLE course_modules (
    module_id    INTEGER PRIMARY KEY AUTOINCREMENT,
    course_id    INTEGER NOT NULL,
    title        VARCHAR(180) NOT NULL,
    module_order INTEGER NOT NULL CHECK (module_order > 0),
    UNIQUE (course_id, module_order),
    FOREIGN KEY (course_id) REFERENCES courses(course_id) ON DELETE CASCADE
);

-- 6. Сабақтар / Видеосабақтар (Lessons)
CREATE TABLE lessons (
    lesson_id        INTEGER PRIMARY KEY AUTOINCREMENT,
    module_id        INTEGER NOT NULL,
    title            VARCHAR(180) NOT NULL,
    lesson_type      VARCHAR(30) NOT NULL DEFAULT 'video' CHECK (lesson_type IN ('video', 'reading', 'practice')),
    video_url        VARCHAR(255),
    duration_minutes INTEGER NOT NULL CHECK (duration_minutes > 0),
    lesson_order     INTEGER NOT NULL CHECK (lesson_order > 0),
    is_preview       INTEGER NOT NULL DEFAULT 0 CHECK (is_preview IN (0, 1)),
    UNIQUE (module_id, lesson_order),
    FOREIGN KEY (module_id) REFERENCES course_modules(module_id) ON DELETE CASCADE
);

-- 7. Курс жеңілдіктері (Course Discounts)
CREATE TABLE course_discounts (
    discount_id      INTEGER PRIMARY KEY AUTOINCREMENT,
    course_id        INTEGER NOT NULL,
    promo_code       VARCHAR(40) NOT NULL UNIQUE,
    discount_percent NUMERIC(5,2) NOT NULL CHECK (discount_percent > 0 AND discount_percent <= 90),
    valid_from       TIMESTAMP NOT NULL,
    valid_to         TIMESTAMP NOT NULL,
    is_active        INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
    CHECK (valid_to >= valid_from),
    FOREIGN KEY (course_id) REFERENCES courses(course_id) ON DELETE CASCADE
);

-- 8. Курсқа жазылулар (Enrollments)
CREATE TABLE enrollments (
    enrollment_id INTEGER PRIMARY KEY AUTOINCREMENT,
    student_id    INTEGER NOT NULL,
    course_id     INTEGER NOT NULL,
    enrolled_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status        VARCHAR(20) NOT NULL DEFAULT 'in_progress' CHECK (status IN ('in_progress', 'completed', 'dropped')),
    completed_at  TIMESTAMP,
    UNIQUE (student_id, course_id),
    FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE,
    FOREIGN KEY (course_id) REFERENCES courses(course_id) ON DELETE CASCADE
);

-- 9. Сабақ прогресі (Lesson Progress)
CREATE TABLE lesson_progress (
    progress_id     INTEGER PRIMARY KEY AUTOINCREMENT,
    enrollment_id   INTEGER NOT NULL,
    lesson_id       INTEGER NOT NULL,
    is_completed    INTEGER NOT NULL DEFAULT 0 CHECK (is_completed IN (0, 1)),
    watched_seconds INTEGER NOT NULL DEFAULT 0 CHECK (watched_seconds >= 0),
    completed_at    TIMESTAMP,
    UNIQUE (enrollment_id, lesson_id),
    FOREIGN KEY (enrollment_id) REFERENCES enrollments(enrollment_id) ON DELETE CASCADE,
    FOREIGN KEY (lesson_id) REFERENCES lessons(lesson_id) ON DELETE CASCADE
);

-- 10. Тесттер (Quizzes)
CREATE TABLE quizzes (
    quiz_id            INTEGER PRIMARY KEY AUTOINCREMENT,
    course_id          INTEGER NOT NULL,
    module_id          INTEGER,
    title              VARCHAR(180) NOT NULL,
    passing_score      NUMERIC(5,2) NOT NULL DEFAULT 70.00 CHECK (passing_score > 0 AND passing_score <= 100),
    max_attempts       INTEGER NOT NULL DEFAULT 3 CHECK (max_attempts > 0),
    time_limit_minutes INTEGER NOT NULL DEFAULT 30 CHECK (time_limit_minutes > 0),
    FOREIGN KEY (course_id) REFERENCES courses(course_id) ON DELETE CASCADE,
    FOREIGN KEY (module_id) REFERENCES course_modules(module_id) ON DELETE SET NULL
);

-- 11. Тест сұрақтары (Quiz Questions)
CREATE TABLE quiz_questions (
    question_id    INTEGER PRIMARY KEY AUTOINCREMENT,
    quiz_id        INTEGER NOT NULL,
    question_text  TEXT NOT NULL,
    option_a       VARCHAR(255) NOT NULL,
    option_b       VARCHAR(255) NOT NULL,
    option_c       VARCHAR(255) NOT NULL,
    option_d       VARCHAR(255) NOT NULL,
    correct_option CHAR(1) NOT NULL CHECK (correct_option IN ('A', 'B', 'C', 'D')),
    points         INTEGER NOT NULL DEFAULT 10 CHECK (points > 0),
    FOREIGN KEY (quiz_id) REFERENCES quizzes(quiz_id) ON DELETE CASCADE
);

-- 12. Тест тапсыру әрекеттері (Quiz Attempts)
CREATE TABLE quiz_attempts (
    attempt_id     INTEGER PRIMARY KEY AUTOINCREMENT,
    quiz_id        INTEGER NOT NULL,
    student_id     INTEGER NOT NULL,
    attempt_number INTEGER NOT NULL CHECK (attempt_number > 0),
    earned_points  INTEGER NOT NULL DEFAULT 0 CHECK (earned_points >= 0),
    total_points   INTEGER NOT NULL CHECK (total_points > 0),
    score_percent  NUMERIC(5,2) NOT NULL CHECK (score_percent >= 0 AND score_percent <= 100),
    passed         INTEGER NOT NULL CHECK (passed IN (0, 1)),
    submitted_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (quiz_id, student_id, attempt_number),
    FOREIGN KEY (quiz_id) REFERENCES quizzes(quiz_id) ON DELETE CASCADE,
    FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE
);

-- 13. Сертификаттар (Certificates)
CREATE TABLE certificates (
    certificate_id   INTEGER PRIMARY KEY AUTOINCREMENT,
    enrollment_id    INTEGER NOT NULL UNIQUE,
    certificate_code VARCHAR(50) NOT NULL UNIQUE,
    final_score      NUMERIC(5,2) NOT NULL CHECK (final_score >= 0 AND final_score <= 100),
    issued_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    verification_url VARCHAR(255),
    FOREIGN KEY (enrollment_id) REFERENCES enrollments(enrollment_id) ON DELETE CASCADE
);

-- 14. Төлемдер (Payments)
CREATE TABLE payments (
    payment_id      INTEGER PRIMARY KEY AUTOINCREMENT,
    student_id      INTEGER NOT NULL,
    course_id       INTEGER NOT NULL,
    discount_id     INTEGER,
    original_amount NUMERIC(10,2) NOT NULL CHECK (original_amount >= 0),
    discount_amount NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (discount_amount >= 0),
    final_amount    NUMERIC(10,2) NOT NULL CHECK (final_amount >= 0),
    payment_method  VARCHAR(30) NOT NULL CHECK (payment_method IN ('kaspi', 'card', 'bank_transfer', 'apple_pay')),
    payment_status  VARCHAR(20) NOT NULL DEFAULT 'paid' CHECK (payment_status IN ('pending', 'paid', 'refunded', 'failed')),
    paid_at         TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK (ROUND(original_amount - discount_amount, 2) = ROUND(final_amount, 2)),
    FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE,
    FOREIGN KEY (course_id) REFERENCES courses(course_id) ON DELETE CASCADE,
    FOREIGN KEY (discount_id) REFERENCES course_discounts(discount_id) ON DELETE SET NULL
);

-- 15. Пікірлер мен бағалар (Reviews)
CREATE TABLE reviews (
    review_id  INTEGER PRIMARY KEY AUTOINCREMENT,
    student_id INTEGER NOT NULL,
    course_id  INTEGER NOT NULL,
    rating     INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment    TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (student_id, course_id),
    FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE,
    FOREIGN KEY (course_id) REFERENCES courses(course_id) ON DELETE CASCADE
);

-- Өнімділікті арттыру индекстері (Indexes)
CREATE INDEX idx_courses_category ON courses(category_id);
CREATE INDEX idx_courses_instructor ON courses(instructor_id);
CREATE INDEX idx_modules_course ON course_modules(course_id);
CREATE INDEX idx_lessons_module ON lessons(module_id);
CREATE INDEX idx_enrollments_student ON enrollments(student_id);
CREATE INDEX idx_enrollments_course ON enrollments(course_id);
CREATE INDEX idx_progress_enrollment ON lesson_progress(enrollment_id);
CREATE INDEX idx_quiz_attempts_student ON quiz_attempts(student_id);
CREATE INDEX idx_payments_course_status ON payments(course_id, payment_status);
CREATE INDEX idx_reviews_course ON reviews(course_id);

-- ============================================================================
-- Аналитикалық көріністер (Analytical Views)
-- ============================================================================

-- View 1: Курсты толық аяқтау пайызы (Course Completion Rate)
CREATE VIEW vw_course_completion_rate AS
WITH course_lesson_totals AS (
    SELECT
        cm.course_id,
        COUNT(l.lesson_id) AS total_lessons
    FROM course_modules cm
    JOIN lessons l ON l.module_id = cm.module_id
    GROUP BY cm.course_id
),
enrollment_progress AS (
    SELECT
        e.enrollment_id,
        e.course_id,
        e.status,
        COUNT(CASE WHEN lp.is_completed = 1 THEN 1 END) AS completed_lessons
    FROM enrollments e
    LEFT JOIN lesson_progress lp ON lp.enrollment_id = e.enrollment_id
    GROUP BY e.enrollment_id, e.course_id, e.status
)
SELECT
    c.course_id,
    c.title AS course_title,
    i.full_name AS instructor_name,
    COUNT(ep.enrollment_id) AS total_enrollments,
    COUNT(CASE WHEN ep.status = 'completed' THEN 1 END) AS completed_enrollments,
    COUNT(CASE WHEN ep.status = 'in_progress' THEN 1 END) AS in_progress_enrollments,
    COUNT(CASE WHEN ep.status = 'dropped' THEN 1 END) AS dropped_enrollments,
    ROUND(
        100.0 * COUNT(CASE WHEN ep.status = 'completed' THEN 1 END) / NULLIF(COUNT(ep.enrollment_id), 0),
        2
    ) AS completion_rate_pct,
    ROUND(
        AVG(100.0 * ep.completed_lessons / NULLIF(clt.total_lessons, 0)),
        2
    ) AS avg_lesson_progress_pct
FROM courses c
JOIN instructors i ON i.instructor_id = c.instructor_id
LEFT JOIN course_lesson_totals clt ON clt.course_id = c.course_id
LEFT JOIN enrollment_progress ep ON ep.course_id = c.course_id
GROUP BY c.course_id, c.title, i.full_name;

-- View 2: Орташа тест балы (Average Quiz Score)
CREATE VIEW vw_quiz_score_summary AS
SELECT
    q.quiz_id,
    c.course_id,
    c.title AS course_title,
    q.title AS quiz_title,
    q.passing_score,
    COUNT(qa.attempt_id) AS total_attempts,
    COUNT(DISTINCT qa.student_id) AS unique_students,
    ROUND(AVG(qa.score_percent), 2) AS avg_score_pct,
    ROUND(MIN(qa.score_percent), 2) AS min_score_pct,
    ROUND(MAX(qa.score_percent), 2) AS max_score_pct,
    ROUND(
        100.0 * COUNT(CASE WHEN qa.passed = 1 THEN 1 END) / NULLIF(COUNT(qa.attempt_id), 0),
        2
    ) AS pass_rate_pct
FROM quizzes q
JOIN courses c ON c.course_id = q.course_id
LEFT JOIN quiz_attempts qa ON qa.quiz_id = q.quiz_id
GROUP BY q.quiz_id, c.course_id, c.title, q.title, q.passing_score;

-- View 3: Ең табысты автор-оқытушылар (Top-Earning Instructors)
CREATE VIEW vw_top_instructors AS
WITH instructor_sales AS (
    SELECT
        c.instructor_id,
        COUNT(p.payment_id) AS paid_orders,
        COALESCE(SUM(p.original_amount), 0) AS gross_revenue,
        COALESCE(SUM(p.discount_amount), 0) AS total_discounts,
        COALESCE(SUM(p.final_amount), 0) AS net_revenue
    FROM courses c
    LEFT JOIN payments p
        ON p.course_id = c.course_id
        AND p.payment_status = 'paid'
    GROUP BY c.instructor_id
),
instructor_ratings AS (
    SELECT
        c.instructor_id,
        COUNT(r.review_id) AS review_count,
        ROUND(AVG(r.rating), 2) AS avg_rating
    FROM courses c
    LEFT JOIN reviews r ON r.course_id = c.course_id
    GROUP BY c.instructor_id
),
instructor_courses AS (
    SELECT
        c.instructor_id,
        COUNT(DISTINCT c.course_id) AS total_courses,
        COUNT(DISTINCT e.enrollment_id) AS total_enrollments
    FROM courses c
    LEFT JOIN enrollments e ON e.course_id = c.course_id
    GROUP BY c.instructor_id
)
SELECT
    DENSE_RANK() OVER (ORDER BY COALESCE(s.net_revenue, 0) DESC) AS revenue_rank,
    i.instructor_id,
    i.full_name AS instructor_name,
    i.specialization,
    ic.total_courses,
    ic.total_enrollments,
    s.paid_orders,
    ROUND(s.gross_revenue, 2) AS gross_revenue_kzt,
    ROUND(s.total_discounts, 2) AS total_discounts_kzt,
    ROUND(s.net_revenue, 2) AS net_revenue_kzt,
    i.revenue_share_pct,
    ROUND(s.net_revenue * (i.revenue_share_pct / 100.0), 2) AS instructor_payout_kzt,
    ROUND(s.net_revenue * ((100.0 - i.revenue_share_pct) / 100.0), 2) AS platform_fee_kzt,
    ir.review_count,
    COALESCE(ir.avg_rating, 0) AS avg_rating
FROM instructors i
LEFT JOIN instructor_sales s ON s.instructor_id = i.instructor_id
LEFT JOIN instructor_ratings ir ON ir.instructor_id = i.instructor_id
LEFT JOIN instructor_courses ic ON ic.instructor_id = i.instructor_id;
