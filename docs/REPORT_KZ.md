# Отчет — CASE 22: ONLINE EDUCATION PLATFORM (Онлайн білім беру платформасы)

## 1. Жоба мақсаты мен сипаттамасы

**Тақырыбы:** CASE 22 — Online Education Platform (Онлайн білім беру)  
**Сипаттамасы:** EdTech онлайн курстар мен сертификация платформасы.  
**Авторы:** Орынтай Нариман Серікұлы  
**Репозиторий:** https://github.com/narimanoryntai10-art/case22-online-education-sql

Бұл жобаның мақсаты — онлайн білім беру платформасының толық реляциялық дерекқор сұлбасын жобалау, бизнес-логикасын SQL деңгейінде іске асыру, нақты деректермен толтыру және негізгі аналитикалық есептерді (Completion Rate, орташа тест балы, ең табысты автор-оқытушылар рейтингі) есептеу.

**Қолданылған технологиялар:**
- SQLite 3.45.1 (жергілікті іске қосу және автоматты тексеру үшін)
- PostgreSQL PL/pgSQL (`sql/postgres_procedures.sql` — сақталатын процедуралар мен функциялар үлгісі)
- Python 3 (`scripts/run_reports.py` — дерекқорды қайта жинау, бүтіндікті тексеру және есептерді генерациялау)
- VS Code (`SQLite Viewer`, `SQLTools`, `Markdown Mermaid`)

---

## 2. Дерекқор архитектурасы және ER-диаграмма

Жобада 15 міндетті кесте 3NF (үшінші қалыпты форма) талаптарына сай жобаланған, бастапқы кілттер (`PRIMARY KEY`), сыртқы кілттер (`FOREIGN KEY`), бірегейлік (`UNIQUE`) және мәндер шектеулері (`CHECK`) толық қойылған.

```mermaid
erDiagram
    STUDENTS ||--o{ ENROLLMENTS : "жазылады"
    STUDENTS ||--o{ QUIZ_ATTEMPTS : "тапсырады"
    STUDENTS ||--o{ PAYMENTS : "төлейді"
    STUDENTS ||--o{ REVIEWS : "қалдырады"

    INSTRUCTORS ||--o{ COURSES : "жүргізеді"
    COURSE_CATEGORIES ||--o{ COURSES : "топтастырады"

    COURSES ||--o{ COURSE_MODULES : "қамтиды"
    COURSES ||--o{ ENROLLMENTS : "қабылдайды"
    COURSES ||--o{ QUIZZES : "тексереді"
    COURSES ||--o{ PAYMENTS : "сатылады"
    COURSES ||--o{ REVIEWS : "бағаланады"
    COURSES ||--o{ COURSE_DISCOUNTS : "ұсынады"

    COURSE_MODULES ||--o{ LESSONS : "тұрады"
    COURSE_MODULES ||--o{ QUIZZES : "қорытындылайды"

    ENROLLMENTS ||--o{ LESSON_PROGRESS : "қадағалайды"
    LESSONS ||--o{ LESSON_PROGRESS : "өтіледі"
    ENROLLMENTS ||--o| CERTIFICATES : "иеленеді"

    QUIZZES ||--o{ QUIZ_QUESTIONS : "енгізеді"
    QUIZZES ||--o{ QUIZ_ATTEMPTS : "тіркейді"

    COURSE_DISCOUNTS ||--o{ PAYMENTS : "қолданылады"

    STUDENTS {
        int student_id PK
        varchar full_name
        varchar email UK
        varchar city
        int is_active
    }
    INSTRUCTORS {
        int instructor_id PK
        varchar full_name
        varchar email UK
        varchar specialization
        numeric revenue_share_pct
    }
    COURSE_CATEGORIES {
        int category_id PK
        varchar category_name UK
    }
    COURSES {
        int course_id PK
        int category_id FK
        int instructor_id FK
        varchar title
        varchar slug UK
        varchar level
        numeric price
    }
    COURSE_MODULES {
        int module_id PK
        int course_id FK
        varchar title
        int module_order
    }
    LESSONS {
        int lesson_id PK
        int module_id FK
        varchar title
        varchar lesson_type
        int duration_minutes
        int lesson_order
    }
    ENROLLMENTS {
        int enrollment_id PK
        int student_id FK
        int course_id FK
        varchar status
    }
    LESSON_PROGRESS {
        int progress_id PK
        int enrollment_id FK
        int lesson_id FK
        int is_completed
        int watched_seconds
    }
    QUIZZES {
        int quiz_id PK
        int course_id FK
        int module_id FK
        varchar title
        numeric passing_score
    }
    QUIZ_QUESTIONS {
        int question_id PK
        int quiz_id FK
        text question_text
        char correct_option
        int points
    }
    QUIZ_ATTEMPTS {
        int attempt_id PK
        int quiz_id FK
        int student_id FK
        int attempt_number
        numeric score_percent
        int passed
    }
    CERTIFICATES {
        int certificate_id PK
        int enrollment_id FK
        varchar certificate_code UK
        numeric final_score
    }
    PAYMENTS {
        int payment_id PK
        int student_id FK
        int course_id FK
        int discount_id FK
        numeric original_amount
        numeric discount_amount
        numeric final_amount
        varchar payment_status
    }
    REVIEWS {
        int review_id PK
        int student_id FK
        int course_id FK
        int rating
    }
    COURSE_DISCOUNTS {
        int discount_id PK
        int course_id FK
        varchar promo_code UK
        numeric discount_percent
        int is_active
    }
```

---

## 3. 15 міндетті кестенің толық құрылымы

Толық DDL-сұлба [01_schema.sql](file:///home/kaguyatsuki/.gemini/antigravity/scratch/case22-online-education-sql/sql/01_schema.sql) файлында орналасқан.

| № | Кесте атауы | Мақсаты | Негізгі өрістер мен шектеулер | Жазба саны (Seed) |
| --- | --- | --- | --- | --- |
| 1 | `students` | Платформа студенттері | `student_id` (PK), `full_name`, `email` (UNIQUE), `city`, `is_active` IN (0,1) | 12 |
| 2 | `instructors` | Автор-оқытушылар | `instructor_id` (PK), `full_name`, `email` (UNIQUE), `specialization`, `revenue_share_pct` (0..100) | 5 |
| 3 | `course_categories` | Курс санаттары | `category_id` (PK), `category_name` (UNIQUE), `description` | 5 |
| 4 | `courses` | Онлайн курстар | `course_id` (PK), `category_id` (FK), `instructor_id` (FK), `slug` (UNIQUE), `level`, `price >= 0` | 8 |
| 5 | `course_modules` | Курс модульдері | `module_id` (PK), `course_id` (FK), `module_order > 0`, UNIQUE `(course_id, module_order)` | 16 |
| 6 | `lessons` | Видеосабақтар мен тапсырмалар | `lesson_id` (PK), `module_id` (FK), `lesson_type`, `video_url`, `duration_minutes > 0`, `lesson_order` | 32 |
| 7 | `enrollments` | Студенттің курсқа жазылуы | `enrollment_id` (PK), `student_id` (FK), `course_id` (FK), `status` (`in_progress`, `completed`, `dropped`) | 24 |
| 8 | `lesson_progress` | Сабақтарды өту прогресі | `progress_id` (PK), `enrollment_id` (FK), `lesson_id` (FK), `is_completed`, `watched_seconds` | 83 |
| 9 | `quizzes` | Қорытынды және модульдік тесттер | `quiz_id` (PK), `course_id` (FK), `module_id` (FK), `passing_score` (0..100), `max_attempts` | 8 |
| 10 | `quiz_questions` | Тест сұрақтары | `question_id` (PK), `quiz_id` (FK), `option_a..d`, `correct_option` IN ('A','B','C','D'), `points > 0` | 24 |
| 11 | `quiz_attempts` | Тест тапсыру әрекеттері | `attempt_id` (PK), `quiz_id` (FK), `student_id` (FK), `score_percent`, `passed` IN (0,1) | 22 |
| 12 | `certificates` | Берілген сертификаттар | `certificate_id` (PK), `enrollment_id` (FK, UNIQUE), `certificate_code` (UNIQUE), `final_score` | 13 |
| 13 | `payments` | Төлемдер тарихы | `payment_id` (PK), `student_id` (FK), `course_id` (FK), `discount_id` (FK), `CHECK (original_amount - discount_amount = final_amount)` | 25 |
| 14 | `reviews` | Студенттердің пікірлері | `review_id` (PK), `student_id` (FK), `course_id` (FK), `rating` (1..5), UNIQUE `(student_id, course_id)` | 16 |
| 15 | `course_discounts` | Жеңілдіктер мен промокодтар | `discount_id` (PK), `course_id` (FK), `promo_code` (UNIQUE), `discount_percent` (0..90), `valid_to >= valid_from` | 4 |

---

## 4. Бизнес функцияларды SQL арқылы жүзеге асыру

Барлық 5 міндетті бизнес функция [03_business_functions.sql](file:///home/kaguyatsuki/.gemini/antigravity/scratch/case22-online-education-sql/sql/03_business_functions.sql) (SQLite транзакциялық сценарийі) және [postgres_procedures.sql](file:///home/kaguyatsuki/.gemini/antigravity/scratch/case22-online-education-sql/sql/postgres_procedures.sql) (PostgreSQL PL/pgSQL функциялары мен процедуралары) файлдарында іске асырылды:

1. **Курс дайындау:** `courses`, `course_modules` және `course_discounts` кестелеріне жаңа курс, модульдер және промокод енгізу (`fn_create_course`).
2. **Видеосабақтар қосу:** Белгілі модульге реттік нөмірімен, видео сілтемесімен және ұзақтығымен сабақ қосу (`fn_add_video_lesson`).
3. **Тест тапсырмаларын бағалау:** Студент жауаптарын `quiz_questions` дұрыс жауаптарымен салыстырып, жиналған балды, пайызды (`score_percent`) және өту статусын (`passed`) автоматты түрде `quiz_attempts` кестесіне жазу (`fn_submit_quiz_attempt`).
4. **Сертификат генерациялау:** Барлық сабақтың аяқталғанын (`lesson_progress`) және тесттің сәтті тапсырылғанын (`passed = 1`) тексеріп, `enrollments.status = 'completed'` күйіне ауыстыру және `certificates` кестесіне бірегей кодпен сертификат беру (`fn_issue_certificate`).
5. **Төлем қабылдау:** Промокод белсенділігін `course_discounts` кестесінен тексеру, жеңілдікті есептеп `payments` кестесіне жазу және студентті автоматты түрде `enrollments` кестесіне тіркеу (`sp_process_payment_and_enroll`).

### Транзакциялық тексеру нәтижесі (`03_business_functions.sql`)

| course_id | course_title | lessons_added | paid_amount_kzt | quiz_score_pct | enrollment_status | certificate_code |
| --- | --- | --- | --- | --- | --- | --- |
| 9 | DevOps және Docker Негіздері | 3 | 42500 | 100 | completed | CERT-2026-0025 |

---

## 5. Аналитикалық есептер (SQL код және нақты нәтижелер)

Барлық аналитикалық сұраныстар [04_analytical_reports.sql](file:///home/kaguyatsuki/.gemini/antigravity/scratch/case22-online-education-sql/sql/04_analytical_reports.sql) файлында сақталған және `python3 scripts/run_reports.py` арқылы тексерілді.

### 5.1. Курсты толық аяқтау пайызы (Course Completion Rate)

```sql
WITH course_lesson_totals AS (
    SELECT cm.course_id, COUNT(l.lesson_id) AS total_lessons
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
    ROUND(100.0 * COUNT(CASE WHEN ep.status = 'completed' THEN 1 END) / NULLIF(COUNT(ep.enrollment_id), 0), 2) AS completion_rate_pct,
    ROUND(AVG(100.0 * ep.completed_lessons / NULLIF(clt.total_lessons, 0)), 2) AS avg_lesson_progress_pct
FROM courses c
JOIN instructors i ON i.instructor_id = c.instructor_id
LEFT JOIN course_lesson_totals clt ON clt.course_id = c.course_id
LEFT JOIN enrollment_progress ep ON ep.course_id = c.course_id
GROUP BY c.course_id, c.title, i.full_name
ORDER BY completion_rate_pct DESC, total_enrollments DESC;
```

**Нәтиже (Курстар бойынша):**

| course_id | course_title | instructor_name | total_enrollments | completed_count | in_progress_count | dropped_count | completion_rate_pct | avg_lesson_progress_pct |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 3 | Деректер Аналитикасы: Power BI және SQL | Нұрлан Серікұлы | 3 | 2 | 1 | 0 | 66.67 | 83.33 |
| 1 | SQL және Дерекқорларды Жобалау | Нұрлан Серікұлы | 5 | 3 | 1 | 1 | 60.0 | 75.0 |
| 2 | Python Backend: FastAPI және PostgreSQL | Айгерім Қасымова | 4 | 2 | 2 | 0 | 50.0 | 75.0 |
| 4 | Figma: UI/UX Дизайн Негіздері | Ержан Төлегенов | 4 | 2 | 1 | 1 | 50.0 | 68.75 |
| 5 | Алгоритмдер мен Деректер Құрылымы | Айгерім Қасымова | 2 | 1 | 1 | 0 | 50.0 | 87.5 |
| 6 | Веб-қосымшалар Қауіпсіздігі (OWASP) | Дәурен Мұхтаров | 2 | 1 | 1 | 0 | 50.0 | 75.0 |
| 7 | Таргет және Контент Маркетинг | Мадина Омарова | 2 | 1 | 1 | 0 | 50.0 | 62.5 |
| 8 | Дизайн-жүйелер және Прототиптеу | Ержан Төлегенов | 2 | 1 | 1 | 0 | 50.0 | 75.0 |

**Жалпы платформа көрсеткіші:**

| total_enrollments | completed_enrollments | in_progress_enrollments | dropped_enrollments | overall_completion_rate_pct |
| --- | --- | --- | --- | --- |
| 24 | 13 | 9 | 2 | 54.17 |

> **Қорытынды:** Платформа бойынша орташа аяқтау деңгейі — **54.17%** (24 жазылудың 13-і толық аяқталған). Ең жоғары көрсеткіш `Деректер Аналитикасы: Power BI және SQL` (66.67%) және `SQL және Дерекқорларды Жобалау` (60.0%) курстарында.

---

### 5.2. Орташа тест балы (Average Quiz Score)

```sql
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
    ROUND(100.0 * COUNT(CASE WHEN qa.passed = 1 THEN 1 END) / NULLIF(COUNT(qa.attempt_id), 0), 2) AS pass_rate_pct
FROM quizzes q
JOIN courses c ON c.course_id = q.course_id
LEFT JOIN quiz_attempts qa ON qa.quiz_id = q.quiz_id
GROUP BY q.quiz_id, c.title, q.title, q.passing_score
ORDER BY avg_score_pct DESC;
```

**Нәтиже (Курс тесттері бойынша):**

| quiz_id | course_title | quiz_title | passing_score | total_attempts | unique_students | avg_score_pct | min_score_pct | max_score_pct | pass_rate_pct |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 2 | Python Backend: FastAPI және PostgreSQL | FastAPI & PostgreSQL Қорытынды тесті | 70 | 3 | 3 | 84.0 | 72.0 | 92.0 | 100.0 |
| 4 | Figma: UI/UX Дизайн Негіздері | Figma UI/UX Қорытынды тесті | 70 | 3 | 3 | 81.67 | 68.0 | 91.0 | 66.67 |
| 8 | Дизайн-жүйелер және Прототиптеу | Дизайн-жүйелер Қорытынды тесті | 70 | 2 | 2 | 81.5 | 74.0 | 89.0 | 100.0 |
| 1 | SQL және Дерекқорларды Жобалау | SQL Қорытынды тесті | 70 | 5 | 4 | 79.0 | 60.0 | 95.0 | 60.0 |
| 6 | Веб-қосымшалар Қауіпсіздігі (OWASP) | OWASP Қауіпсіздік тесті | 75 | 2 | 2 | 78.0 | 60.0 | 96.0 | 50.0 |
| 3 | Деректер Аналитикасы: Power BI және SQL | BI және SQL Аналитика тесті | 70 | 3 | 3 | 76.33 | 55.0 | 94.0 | 66.67 |
| 5 | Алгоритмдер мен Деректер Құрылымы | Алгоритмдер Қорытынды тесті | 70 | 2 | 2 | 74.0 | 70.0 | 78.0 | 100.0 |
| 7 | Таргет және Контент Маркетинг | Таргет және Маркетинг тесті | 70 | 2 | 2 | 73.0 | 62.0 | 84.0 | 50.0 |

**Студенттер үлгерімі (үздік нәтижелер):**

| student_id | student_name | city | attempts_count | passed_attempts | avg_score_pct | best_score_pct |
| --- | --- | --- | --- | --- | --- | --- |
| 8 | Айдана Ержанова | Астана | 2 | 2 | 95.0 | 96.0 |
| 4 | Диана Тұрсынова | Қарағанды | 2 | 2 | 90.5 | 95.0 |
| 1 | Әлихан Бекмұратов | Алматы | 2 | 2 | 89.0 | 90.0 |
| 12 | Жансая Құрманғали | Семей | 2 | 2 | 83.5 | 89.0 |
| 6 | Мерей Жанболатова | Алматы | 2 | 2 | 81.0 | 92.0 |

> **Қорытынды:** Тесттер бойынша орташа балл **73.0% – 84.0%** аралығында. Ең жоғары орташа балл `FastAPI & PostgreSQL Қорытынды тесті` курсында (84.0%, өту пайызы 100%).

---

### 5.3. Ең табысты автор-оқытушылар (Top-Earning Instructors)

```sql
WITH instructor_sales AS (
    SELECT
        c.instructor_id,
        COUNT(p.payment_id) AS paid_orders,
        COALESCE(SUM(p.original_amount), 0) AS gross_revenue,
        COALESCE(SUM(p.discount_amount), 0) AS total_discounts,
        COALESCE(SUM(p.final_amount), 0) AS net_revenue
    FROM courses c
    LEFT JOIN payments p ON p.course_id = c.course_id AND p.payment_status = 'paid'
    GROUP BY c.instructor_id
),
instructor_ratings AS (
    SELECT c.instructor_id, COUNT(r.review_id) AS review_count, ROUND(AVG(r.rating), 2) AS avg_rating
    FROM courses c
    LEFT JOIN reviews r ON r.course_id = c.course_id
    GROUP BY c.instructor_id
),
instructor_courses AS (
    SELECT c.instructor_id, COUNT(DISTINCT c.course_id) AS total_courses, COUNT(DISTINCT e.enrollment_id) AS total_enrollments
    FROM courses c
    LEFT JOIN enrollments e ON e.course_id = c.course_id
    GROUP BY c.instructor_id
),
platform_total AS (
    SELECT COALESCE(SUM(final_amount), 0) AS total_net_revenue
    FROM payments WHERE payment_status = 'paid'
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
ORDER BY net_revenue_kzt DESC;
```

**Нәтиже:**

| rank_pos | instructor_name | specialization | total_courses | total_enrollments | paid_orders | gross_revenue_kzt | discounts_kzt | net_revenue_kzt | platform_share_pct | author_pct | instructor_payout_kzt | platform_fee_kzt | avg_rating |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Нұрлан Серікұлы | SQL және Data Engineering | 2 | 8 | 7 | 330000.0 | 18000.0 | 312000.0 | 30.94 | 75 | 234000.0 | 78000.0 | 4.8 |
| 2 | Айгерім Қасымова | Python және Backend әзірлеу | 2 | 6 | 6 | 310000.0 | 18000.0 | 292000.0 | 28.96 | 70 | 204400.0 | 87600.0 | 4.5 |
| 3 | Ержан Төлегенов | UI/UX және Product Design | 2 | 6 | 6 | 256000.0 | 8000.0 | 248000.0 | 24.6 | 75 | 186000.0 | 62000.0 | 4.4 |
| 4 | Дәурен Мұхтаров | Киберқауіпсіздік | 1 | 2 | 2 | 110000.0 | 13750.0 | 96250.0 | 9.55 | 65 | 62562.5 | 33687.5 | 5.0 |
| 5 | Мадина Омарова | Цифрлық маркетинг | 1 | 2 | 2 | 60000.0 | 0.0 | 60000.0 | 5.95 | 70 | 42000.0 | 18000.0 | 4.0 |

> **Қорытынды:** Платформаның жалпы таза табысы — **1 008 250 ₸** (`refunded` және `pending` төлемдер есепке алынбаған). Ең табысты автор-оқытушы — **Нұрлан Серікұлы** (312 000 ₸ таза табыс, нарық үлесі 30.94%, авторлық төлем 234 000 ₸, орташа рейтинг 4.8/5).

---

### 5.4. Қосымша аналитикалық есептер

#### Санаттар бойынша табыс және студенттер

| category_name | courses_count | total_enrollments | paid_orders | net_revenue_kzt |
| --- | --- | --- | --- | --- |
| Деректер талдауы және SQL | 2 | 8 | 7 | 312000.0 |
| Бағдарламалау | 2 | 6 | 6 | 292000.0 |
| UI/UX Дизайн | 2 | 6 | 6 | 248000.0 |
| Киберқауіпсіздік | 1 | 2 | 2 | 96250.0 |
| Цифрлық маркетинг | 1 | 2 | 2 | 60000.0 |

#### Жеңілдіктер мен промокодтар тиімділігі

| promo_code | course_title | discount_percent | promo_status | paid_uses | refunded_uses | total_discount_given_kzt | net_revenue_generated_kzt |
| --- | --- | --- | --- | --- | --- | --- | --- |
| PYFAST15 | Python Backend: FastAPI және PostgreSQL | 15 | Белсенді | 2 | 0 | 18000.0 | 102000.0 |
| SQL20 | SQL және Дерекқорларды Жобалау | 20 | Белсенді | 2 | 1 | 18000.0 | 72000.0 |
| DESIGN10 | Figma: UI/UX Дизайн Негіздері | 10 | Белсенді | 2 | 0 | 8000.0 | 72000.0 |
| CYBER25 | Веб-қосымшалар Қауіпсіздігі (OWASP) | 25 | Мерзімі өткен | 1 | 0 | 13750.0 | 41250.0 |

#### Курстар рейтингі мен берілген сертификаттар

| course_id | course_title | enrollments_count | certificates_issued | reviews_count | avg_rating |
| --- | --- | --- | --- | --- | --- |
| 3 | Деректер Аналитикасы: Power BI және SQL | 3 | 2 | 2 | 5.0 |
| 6 | Веб-қосымшалар Қауіпсіздігі (OWASP) | 2 | 1 | 1 | 5.0 |
| 8 | Дизайн-жүйелер және Прототиптеу | 2 | 1 | 2 | 5.0 |
| 1 | SQL және Дерекқорларды Жобалау | 5 | 3 | 3 | 4.67 |
| 2 | Python Backend: FastAPI және PostgreSQL | 4 | 2 | 3 | 4.67 |
| 4 | Figma: UI/UX Дизайн Негіздері | 4 | 2 | 3 | 4.0 |
| 5 | Алгоритмдер мен Деректер Құрылымы | 2 | 1 | 1 | 4.0 |
| 7 | Таргет және Контент Маркетинг | 2 | 1 | 1 | 4.0 |

---

## 6. Қорытынды

CASE 22 бойынша онлайн білім беру платформасының дерекқоры толық жобаланып, 15 міндетті кесте, 3 аналитикалық көрініс (`VIEW`), 5 бизнес функция және 6 аналитикалық есеп іске асырылды. Автоматты тексеру (`scripts/run_reports.py`) барысында:
- Барлық 15 кесте толықтырылғаны расталды;
- `PRAGMA foreign_key_check` 0 бұзушылық көрсетті;
- Сабақ прогресі мен төлем арифметикасы 100% сәйкестікте тексерілді;
- Барлық есептік кестелер [query_results.md](file:///home/kaguyatsuki/.gemini/antigravity/scratch/case22-online-education-sql/reports/query_results.md) файлына экспортталды.
