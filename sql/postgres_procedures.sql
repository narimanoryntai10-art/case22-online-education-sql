-- ============================================================================
-- CASE 22: ONLINE EDUCATION PLATFORM (Онлайн білім беру платформасы)
-- File: sql/postgres_procedures.sql
-- Purpose: PostgreSQL PL/pgSQL Stored Procedures/Functions for all 5 business functions
-- Note: Reference implementation for PostgreSQL 14+ environments
-- ============================================================================

-- 1. Курс дайындау (Create Course)
CREATE OR REPLACE FUNCTION fn_create_course(
    p_category_id   INTEGER,
    p_instructor_id INTEGER,
    p_title         VARCHAR,
    p_slug          VARCHAR,
    p_description   TEXT,
    p_level         VARCHAR,
    p_price         NUMERIC(10,2)
) RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_course_id INTEGER;
BEGIN
    INSERT INTO courses (
        category_id, instructor_id, title, slug, description, level, price, is_published
    ) VALUES (
        p_category_id, p_instructor_id, p_title, p_slug, p_description, p_level, p_price, 1
    )
    RETURNING course_id INTO v_course_id;

    RETURN v_course_id;
END;
$$;

-- 2. Видеосабақтар қосу (Add Video Lesson)
CREATE OR REPLACE FUNCTION fn_add_video_lesson(
    p_module_id        INTEGER,
    p_title            VARCHAR,
    p_video_url        VARCHAR,
    p_duration_minutes INTEGER,
    p_lesson_order     INTEGER,
    p_is_preview       INTEGER DEFAULT 0
) RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_lesson_id INTEGER;
BEGIN
    INSERT INTO lessons (
        module_id, title, lesson_type, video_url, duration_minutes, lesson_order, is_preview
    ) VALUES (
        p_module_id, p_title, 'video', p_video_url, p_duration_minutes, p_lesson_order, p_is_preview
    )
    RETURNING lesson_id INTO v_lesson_id;

    RETURN v_lesson_id;
END;
$$;

-- 3. Тест тапсырмаларын бағалау (Evaluate Quiz Attempt)
CREATE OR REPLACE FUNCTION fn_submit_quiz_attempt(
    p_quiz_id       INTEGER,
    p_student_id    INTEGER,
    p_earned_points INTEGER
) RETURNS TABLE(attempt_id INTEGER, score_percent NUMERIC(5,2), passed INTEGER)
LANGUAGE plpgsql
AS $$
DECLARE
    v_total_points   INTEGER;
    v_passing_score  NUMERIC(5,2);
    v_attempt_number INTEGER;
    v_score_pct      NUMERIC(5,2);
    v_passed         INTEGER;
    v_attempt_id     INTEGER;
BEGIN
    SELECT COALESCE(SUM(points), 0) INTO v_total_points
    FROM quiz_questions WHERE quiz_id = p_quiz_id;

    IF v_total_points <= 0 THEN
        RAISE EXCEPTION 'Quiz % has no questions', p_quiz_id;
    END IF;

    SELECT q.passing_score INTO v_passing_score
    FROM quizzes q WHERE q.quiz_id = p_quiz_id;

    SELECT COALESCE(MAX(qa.attempt_number), 0) + 1 INTO v_attempt_number
    FROM quiz_attempts qa
    WHERE qa.quiz_id = p_quiz_id AND qa.student_id = p_student_id;

    v_score_pct := ROUND((100.0 * p_earned_points) / v_total_points, 2);
    v_passed := CASE WHEN v_score_pct >= v_passing_score THEN 1 ELSE 0 END;

    INSERT INTO quiz_attempts (
        quiz_id, student_id, attempt_number, earned_points, total_points, score_percent, passed
    ) VALUES (
        p_quiz_id, p_student_id, v_attempt_number, p_earned_points, v_total_points, v_score_pct, v_passed
    )
    RETURNING quiz_attempts.attempt_id INTO v_attempt_id;

    RETURN QUERY SELECT v_attempt_id, v_score_pct, v_passed;
END;
$$;

-- 4. Сертификат генерациялау (Generate Certificate)
CREATE OR REPLACE FUNCTION fn_issue_certificate(
    p_enrollment_id INTEGER
) RETURNS VARCHAR
LANGUAGE plpgsql
AS $$
DECLARE
    v_student_id      INTEGER;
    v_course_id       INTEGER;
    v_total_lessons   INTEGER;
    v_done_lessons    INTEGER;
    v_best_score      NUMERIC(5,2);
    v_cert_code       VARCHAR(50);
BEGIN
    SELECT student_id, course_id INTO v_student_id, v_course_id
    FROM enrollments WHERE enrollment_id = p_enrollment_id;

    SELECT COUNT(*) INTO v_total_lessons
    FROM lessons l
    JOIN course_modules cm ON cm.module_id = l.module_id
    WHERE cm.course_id = v_course_id;

    SELECT COUNT(*) INTO v_done_lessons
    FROM lesson_progress
    WHERE enrollment_id = p_enrollment_id AND is_completed = 1;

    IF v_done_lessons < v_total_lessons THEN
        RAISE EXCEPTION 'Course lessons are not fully completed (% / %)', v_done_lessons, v_total_lessons;
    END IF;

    SELECT MAX(qa.score_percent) INTO v_best_score
    FROM quiz_attempts qa
    JOIN quizzes q ON q.quiz_id = qa.quiz_id
    WHERE q.course_id = v_course_id
      AND qa.student_id = v_student_id
      AND qa.passed = 1;

    IF v_best_score IS NULL THEN
        RAISE EXCEPTION 'Student % has not passed the course quiz', v_student_id;
    END IF;

    UPDATE enrollments
    SET status = 'completed', completed_at = CURRENT_TIMESTAMP
    WHERE enrollment_id = p_enrollment_id;

    v_cert_code := 'CERT-2026-' || LPAD(p_enrollment_id::TEXT, 4, '0');

    INSERT INTO certificates (enrollment_id, certificate_code, final_score, verification_url)
    VALUES (p_enrollment_id, v_cert_code, v_best_score, 'https://edtech.kz/verify/' || v_cert_code)
    ON CONFLICT (enrollment_id) DO NOTHING;

    RETURN v_cert_code;
END;
$$;

-- 5. Төлем қабылдау (Accept Payment & Enroll Student)
CREATE OR REPLACE PROCEDURE sp_process_payment_and_enroll(
    p_student_id     INTEGER,
    p_course_id      INTEGER,
    p_payment_method VARCHAR,
    p_promo_code     VARCHAR DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_price        NUMERIC(10,2);
    v_discount_id  INTEGER := NULL;
    v_discount_pct NUMERIC(5,2) := 0;
    v_discount_amt NUMERIC(10,2) := 0;
    v_final_amt    NUMERIC(10,2);
BEGIN
    SELECT price INTO v_price FROM courses WHERE course_id = p_course_id;

    IF p_promo_code IS NOT NULL THEN
        SELECT discount_id, discount_percent
        INTO v_discount_id, v_discount_pct
        FROM course_discounts
        WHERE course_id = p_course_id
          AND promo_code = p_promo_code
          AND is_active = 1
          AND CURRENT_TIMESTAMP BETWEEN valid_from AND valid_to
        LIMIT 1;
    END IF;

    v_discount_amt := ROUND(v_price * (COALESCE(v_discount_pct, 0) / 100.0), 2);
    v_final_amt := ROUND(v_price - v_discount_amt, 2);

    INSERT INTO payments (
        student_id, course_id, discount_id,
        original_amount, discount_amount, final_amount,
        payment_method, payment_status
    ) VALUES (
        p_student_id, p_course_id, v_discount_id,
        v_price, v_discount_amt, v_final_amt,
        p_payment_method, 'paid'
    );

    INSERT INTO enrollments (student_id, course_id, status)
    VALUES (p_student_id, p_course_id, 'in_progress')
    ON CONFLICT (student_id, course_id) DO NOTHING;
END;
$$;
