-- ============================================================================
-- CASE 22: ONLINE EDUCATION PLATFORM (Онлайн білім беру платформасы)
-- File: sql/04_analytical_reports.sql
-- Purpose: 3 Mandatory Analytical Reports + 3 Bonus Reports
-- ============================================================================

-- [REPORT: 1A. Курсты толық аяқтау пайызы (Course Completion Rate)]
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
    COUNT(CASE WHEN ep.status = 'completed' THEN 1 END) AS completed_count,
    COUNT(CASE WHEN ep.status = 'in_progress' THEN 1 END) AS in_progress_count,
    COUNT(CASE WHEN ep.status = 'dropped' THEN 1 END) AS dropped_count,
    ROUND(
        100.0 * COUNT(CASE WHEN ep.status = 'completed' THEN 1 END)
        / NULLIF(COUNT(ep.enrollment_id), 0),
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
GROUP BY c.course_id, c.title, i.full_name
ORDER BY completion_rate_pct DESC, total_enrollments DESC;

-- [REPORT: 1B. Платформа бойынша жалпы аяқтау статистикасы (Overall Completion Rate)]
SELECT
    COUNT(*) AS total_enrollments,
    COUNT(CASE WHEN status = 'completed' THEN 1 END) AS completed_enrollments,
    COUNT(CASE WHEN status = 'in_progress' THEN 1 END) AS in_progress_enrollments,
    COUNT(CASE WHEN status = 'dropped' THEN 1 END) AS dropped_enrollments,
    ROUND(
        100.0 * COUNT(CASE WHEN status = 'completed' THEN 1 END) / NULLIF(COUNT(*), 0),
        2
    ) AS overall_completion_rate_pct
FROM enrollments;

-- [REPORT: 2A. Орташа тест балы және өту пайызы (Average Quiz Score by Course)]
SELECT
    q.quiz_id,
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
GROUP BY q.quiz_id, c.title, q.title, q.passing_score
ORDER BY avg_score_pct DESC;

-- [REPORT: 2B. Студенттердің орташа тест үлгерімі (Student Quiz Performance)]
SELECT
    s.student_id,
    s.full_name AS student_name,
    s.city,
    COUNT(qa.attempt_id) AS attempts_count,
    COUNT(CASE WHEN qa.passed = 1 THEN 1 END) AS passed_attempts,
    ROUND(AVG(qa.score_percent), 2) AS avg_score_pct,
    ROUND(MAX(qa.score_percent), 2) AS best_score_pct
FROM students s
JOIN quiz_attempts qa ON qa.student_id = s.student_id
GROUP BY s.student_id, s.full_name, s.city
ORDER BY avg_score_pct DESC, passed_attempts DESC;

-- [REPORT: 3. Ең табысты автор-оқытушылар (Top-Earning Instructors)]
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
),
platform_total AS (
    SELECT COALESCE(SUM(final_amount), 0) AS total_net_revenue
    FROM payments
    WHERE payment_status = 'paid'
)
SELECT
    DENSE_RANK() OVER (ORDER BY COALESCE(s.net_revenue, 0) DESC) AS rank_pos,
    i.full_name AS instructor_name,
    i.specialization,
    ic.total_courses,
    ic.total_enrollments,
    s.paid_orders,
    ROUND(s.gross_revenue, 2) AS gross_revenue_kzt,
    ROUND(s.total_discounts, 2) AS discounts_kzt,
    ROUND(s.net_revenue, 2) AS net_revenue_kzt,
    ROUND(100.0 * s.net_revenue / NULLIF(pt.total_net_revenue, 0), 2) AS platform_share_pct,
    i.revenue_share_pct AS author_pct,
    ROUND(s.net_revenue * (i.revenue_share_pct / 100.0), 2) AS instructor_payout_kzt,
    ROUND(s.net_revenue * ((100.0 - i.revenue_share_pct) / 100.0), 2) AS platform_fee_kzt,
    COALESCE(ir.avg_rating, 0) AS avg_rating
FROM instructors i
CROSS JOIN platform_total pt
LEFT JOIN instructor_sales s ON s.instructor_id = i.instructor_id
LEFT JOIN instructor_ratings ir ON ir.instructor_id = i.instructor_id
LEFT JOIN instructor_courses ic ON ic.instructor_id = i.instructor_id
ORDER BY net_revenue_kzt DESC, instructor_name ASC;

-- [REPORT: 4. Санаттар бойынша табыс және студенттер (Revenue & Enrollments by Category)]
WITH category_courses AS (
    SELECT
        cat.category_id,
        cat.category_name,
        COUNT(c.course_id) AS courses_count
    FROM course_categories cat
    LEFT JOIN courses c ON c.category_id = cat.category_id
    GROUP BY cat.category_id, cat.category_name
),
category_enrollments AS (
    SELECT
        c.category_id,
        COUNT(e.enrollment_id) AS total_enrollments
    FROM courses c
    LEFT JOIN enrollments e ON e.course_id = c.course_id
    GROUP BY c.category_id
),
category_payments AS (
    SELECT
        c.category_id,
        COUNT(CASE WHEN p.payment_status = 'paid' THEN 1 END) AS paid_orders,
        ROUND(COALESCE(SUM(CASE WHEN p.payment_status = 'paid' THEN p.final_amount ELSE 0 END), 0), 2) AS net_revenue_kzt
    FROM courses c
    LEFT JOIN payments p ON p.course_id = c.course_id
    GROUP BY c.category_id
)
SELECT
    cc.category_name,
    cc.courses_count,
    COALESCE(ce.total_enrollments, 0) AS total_enrollments,
    COALESCE(cp.paid_orders, 0) AS paid_orders,
    COALESCE(cp.net_revenue_kzt, 0) AS net_revenue_kzt
FROM category_courses cc
LEFT JOIN category_enrollments ce ON ce.category_id = cc.category_id
LEFT JOIN category_payments cp ON cp.category_id = cc.category_id
ORDER BY net_revenue_kzt DESC;

-- [REPORT: 5. Жеңілдіктер мен промокодтар тиімділігі (Discount Effectiveness)]
SELECT
    cd.promo_code,
    c.title AS course_title,
    cd.discount_percent,
    CASE WHEN cd.is_active = 1 THEN 'Белсенді' ELSE 'Мерзімі өткен' END AS promo_status,
    COUNT(CASE WHEN p.payment_status = 'paid' THEN 1 END) AS paid_uses,
    COUNT(CASE WHEN p.payment_status = 'refunded' THEN 1 END) AS refunded_uses,
    ROUND(COALESCE(SUM(CASE WHEN p.payment_status = 'paid' THEN p.discount_amount ELSE 0 END), 0), 2) AS total_discount_given_kzt,
    ROUND(COALESCE(SUM(CASE WHEN p.payment_status = 'paid' THEN p.final_amount ELSE 0 END), 0), 2) AS net_revenue_generated_kzt
FROM course_discounts cd
JOIN courses c ON c.course_id = cd.course_id
LEFT JOIN payments p ON p.discount_id = cd.discount_id
GROUP BY cd.discount_id, cd.promo_code, c.title, cd.discount_percent, cd.is_active
ORDER BY net_revenue_generated_kzt DESC;

-- [REPORT: 6. Курстар рейтингі мен берілген сертификаттар (Course Ratings & Certificates)]
WITH course_enrollment_stats AS (
    SELECT
        e.course_id,
        COUNT(e.enrollment_id) AS enrollments_count,
        COUNT(cert.certificate_id) AS certificates_issued
    FROM enrollments e
    LEFT JOIN certificates cert ON cert.enrollment_id = e.enrollment_id
    GROUP BY e.course_id
),
course_review_stats AS (
    SELECT
        r.course_id,
        COUNT(r.review_id) AS reviews_count,
        ROUND(AVG(r.rating), 2) AS avg_rating
    FROM reviews r
    GROUP BY r.course_id
)
SELECT
    c.course_id,
    c.title AS course_title,
    COALESCE(ces.enrollments_count, 0) AS enrollments_count,
    COALESCE(ces.certificates_issued, 0) AS certificates_issued,
    COALESCE(crs.reviews_count, 0) AS reviews_count,
    COALESCE(crs.avg_rating, 0) AS avg_rating
FROM courses c
LEFT JOIN course_enrollment_stats ces ON ces.course_id = c.course_id
LEFT JOIN course_review_stats crs ON crs.course_id = c.course_id
ORDER BY avg_rating DESC, certificates_issued DESC;
