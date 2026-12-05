# Case 22 — SQL Есептер мен Тексеру Нәтижелері

Бұл файл `scripts/run_reports.py` арқылы SQLite дерекқорында нақты орындалған сұраныстардың нәтижелерін қамтиды.

## 1. 15 міндетті кестенің жазба саны және деректер бүтіндігі

- `PRAGMA foreign_key_check`: **0 қате**
- Курсаралық `lesson_progress` сәйкессіздігі: **0 қате**
- Төлем арифметикасы (`original_amount - discount_amount = final_amount`): **0 қате**

| Кесте атауы | Жазба саны |
| --- | --- |
| students | 12 |
| instructors | 5 |
| course_categories | 5 |
| courses | 8 |
| course_modules | 16 |
| lessons | 32 |
| enrollments | 24 |
| lesson_progress | 83 |
| quizzes | 8 |
| quiz_questions | 24 |
| quiz_attempts | 22 |
| certificates | 13 |
| payments | 25 |
| reviews | 16 |
| course_discounts | 4 |

## 2. Аналитикалық есептер нәтижелері

### 1A. Курсты толық аяқтау пайызы (Course Completion Rate)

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

### 1B. Платформа бойынша жалпы аяқтау статистикасы (Overall Completion Rate)

| total_enrollments | completed_enrollments | in_progress_enrollments | dropped_enrollments | overall_completion_rate_pct |
| --- | --- | --- | --- | --- |
| 24 | 13 | 9 | 2 | 54.17 |

### 2A. Орташа тест балы және өту пайызы (Average Quiz Score by Course)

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

### 2B. Студенттердің орташа тест үлгерімі (Student Quiz Performance)

| student_id | student_name | city | attempts_count | passed_attempts | avg_score_pct | best_score_pct |
| --- | --- | --- | --- | --- | --- | --- |
| 8 | Айдана Ержанова | Астана | 2 | 2 | 95.0 | 96.0 |
| 4 | Диана Тұрсынова | Қарағанды | 2 | 2 | 90.5 | 95.0 |
| 1 | Әлихан Бекмұратов | Алматы | 2 | 2 | 89.0 | 90.0 |
| 12 | Жансая Құрманғали | Семей | 2 | 2 | 83.5 | 89.0 |
| 6 | Мерей Жанболатова | Алматы | 2 | 2 | 81.0 | 92.0 |
| 10 | Камила Серікбаева | Павлодар | 2 | 1 | 76.5 | 91.0 |
| 11 | Олжас Дүйсенбаев | Өскемен | 1 | 1 | 74.0 | 74.0 |
| 3 | Санжар Нұрпейісов | Шымкент | 2 | 1 | 72.5 | 80.0 |
| 2 | Аружан Сейітова | Астана | 3 | 2 | 72.33 | 85.0 |
| 9 | Нұрсұлтан Болатов | Тараз | 2 | 1 | 69.5 | 84.0 |
| 5 | Бауыржан Қайратов | Ақтөбе | 1 | 0 | 68.0 | 68.0 |
| 7 | Темірлан Әбдірахман | Атырау | 1 | 0 | 60.0 | 60.0 |

### 3. Ең табысты автор-оқытушылар (Top-Earning Instructors)

| rank_pos | instructor_name | specialization | total_courses | total_enrollments | paid_orders | gross_revenue_kzt | discounts_kzt | net_revenue_kzt | platform_share_pct | author_pct | instructor_payout_kzt | platform_fee_kzt | avg_rating |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Нұрлан Серікұлы | SQL және Data Engineering | 2 | 8 | 7 | 330000.0 | 18000.0 | 312000.0 | 30.94 | 75 | 234000.0 | 78000.0 | 4.8 |
| 2 | Айгерім Қасымова | Python және Backend әзірлеу | 2 | 6 | 6 | 310000.0 | 18000.0 | 292000.0 | 28.96 | 70 | 204400.0 | 87600.0 | 4.5 |
| 3 | Ержан Төлегенов | UI/UX және Product Design | 2 | 6 | 6 | 256000.0 | 8000.0 | 248000.0 | 24.6 | 75 | 186000.0 | 62000.0 | 4.4 |
| 4 | Дәурен Мұхтаров | Киберқауіпсіздік | 1 | 2 | 2 | 110000.0 | 13750.0 | 96250.0 | 9.55 | 65 | 62562.5 | 33687.5 | 5.0 |
| 5 | Мадина Омарова | Цифрлық маркетинг | 1 | 2 | 2 | 60000.0 | 0.0 | 60000.0 | 5.95 | 70 | 42000.0 | 18000.0 | 4.0 |

### 4. Санаттар бойынша табыс және студенттер (Revenue & Enrollments by Category)

| category_name | courses_count | total_enrollments | paid_orders | net_revenue_kzt |
| --- | --- | --- | --- | --- |
| Деректер талдауы және SQL | 2 | 8 | 7 | 312000.0 |
| Бағдарламалау | 2 | 6 | 6 | 292000.0 |
| UI/UX Дизайн | 2 | 6 | 6 | 248000.0 |
| Киберқауіпсіздік | 1 | 2 | 2 | 96250.0 |
| Цифрлық маркетинг | 1 | 2 | 2 | 60000.0 |

### 5. Жеңілдіктер мен промокодтар тиімділігі (Discount Effectiveness)

| promo_code | course_title | discount_percent | promo_status | paid_uses | refunded_uses | total_discount_given_kzt | net_revenue_generated_kzt |
| --- | --- | --- | --- | --- | --- | --- | --- |
| PYFAST15 | Python Backend: FastAPI және PostgreSQL | 15 | Белсенді | 2 | 0 | 18000.0 | 102000.0 |
| SQL20 | SQL және Дерекқорларды Жобалау | 20 | Белсенді | 2 | 1 | 18000.0 | 72000.0 |
| DESIGN10 | Figma: UI/UX Дизайн Негіздері | 10 | Белсенді | 2 | 0 | 8000.0 | 72000.0 |
| CYBER25 | Веб-қосымшалар Қауіпсіздігі (OWASP) | 25 | Мерзімі өткен | 1 | 0 | 13750.0 | 41250.0 |

### 6. Курстар рейтингі мен берілген сертификаттар (Course Ratings & Certificates)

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

## 3. Бизнес функцияларды транзакциялық тексеру (`03_business_functions.sql`)

Барлық 5 бизнес функция (курс дайындау, видеосабақ қосу, төлем + жеңілдік, тест бағалау, сертификат беру) оқшауланған транзакцияда тексеріліп, `PRAGMA foreign_key_check` сәтті өтті:

| course_id | course_title | lessons_added | paid_amount_kzt | quiz_score_pct | enrollment_status | certificate_code |
| --- | --- | --- | --- | --- | --- | --- |
| 9 | DevOps және Docker Негіздері | 3 | 42500 | 100 | completed | CERT-2026-0025 |
