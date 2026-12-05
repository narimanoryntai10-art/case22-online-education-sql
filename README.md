# CASE 22 — Online Education Platform (Онлайн білім беру платформасы)

> EdTech онлайн курстар мен сертификация платформасына арналған толық SQL дерекқор жобасы, бизнес-функциялар, аналитикалық есептер және академиялық отчет.
>
> **Авторы:** Орынтай Нариман Серікұлы  
> **GitHub:** https://github.com/narimanoryntai10-art/case22-online-education-sql

## Жоба құрылымы

```text
case22-online-education-sql/
├── .vscode/
│   ├── extensions.json          # VS Code ұсынылатын кеңейтімдері (SQLite Viewer, SQLTools, Mermaid)
│   └── tasks.json               # Бір батырмамен SQLite ДБ жинау және есептерді орындау
├── database/
│   └── online_education.db      # Дайын жиналған SQLite дерекқоры
├── docs/
│   └── REPORT_KZ.md             # Толық академиялық есеп (Отчет)
├── reports/
│   └── query_results.md         # Орындалған SQL сұраныстардың нақты нәтижелері
├── scripts/
│   └── run_reports.py           # Дерекқорды тексеру және есептерді генерациялау скрипті
└── sql/
    ├── 01_schema.sql            # 15 міндетті кесте, шектеулер, индекстер және 3 VIEW
    ├── 02_seed_data.sql         # Тесттік EdTech деректер жиынтығы
    ├── 03_business_functions.sql# 5 бизнес функцияның транзакциялық SQL сценарийі
    ├── 04_analytical_reports.sql# 3 міндетті + 3 қосымша аналитикалық есеп
    └── postgres_procedures.sql  # PostgreSQL PL/pgSQL процедуралары мен функциялары
```

## 15 міндетті кесте

`students`, `instructors`, `course_categories`, `courses`, `course_modules`, `lessons`, `enrollments`, `lesson_progress`, `quizzes`, `quiz_questions`, `quiz_attempts`, `certificates`, `payments`, `reviews`, `course_discounts`.

## ER-диаграмма (Mermaid)

```mermaid
erDiagram
    STUDENTS ||--o{ ENROLLMENTS : "жазылады"
    STUDENTS ||--o{ QUIZ_ATTEMPTS : "тапсырады"
    STUDENTS ||--o{ PAYMENTS : "төлейді"
    STUDENTS ||--o{ REVIEWS : "бағалайды"
    INSTRUCTORS ||--o{ COURSES : "жасайды"
    COURSE_CATEGORIES ||--o{ COURSES : "бөледі"
    COURSES ||--o{ COURSE_MODULES : "қамтиды"
    COURSES ||--o{ ENROLLMENTS : "тіркейді"
    COURSES ||--o{ QUIZZES : "тексереді"
    COURSES ||--o{ PAYMENTS : "қабылдайды"
    COURSES ||--o{ REVIEWS : "алады"
    COURSES ||--o{ COURSE_DISCOUNTS : "береді"
    COURSE_MODULES ||--o{ LESSONS : "енгізеді"
    ENROLLMENTS ||--o{ LESSON_PROGRESS : "сақтайды"
    LESSONS ||--o{ LESSON_PROGRESS : "белгіленеді"
    ENROLLMENTS ||--o| CERTIFICATES : "шығарады"
    QUIZZES ||--o{ QUIZ_QUESTIONS : "құрайды"
    QUIZZES ||--o{ QUIZ_ATTEMPTS : "өтіледі"
    COURSE_DISCOUNTS ||--o{ PAYMENTS : "жеңілдетеді"
```

## Бизнес функциялар

1. **Курс дайындау** — курс, модульдер және промокод құру (`03_business_functions.sql`, `fn_create_course`)
2. **Видеосабақтар қосу** — модульге видеосабақтар тіркеу (`fn_add_video_lesson`)
3. **Тест тапсырмаларын бағалау** — дұрыс жауаптар бойынша балл және өту мәртебесін есептеу (`fn_submit_quiz_attempt`)
4. **Сертификат генерациялау** — сабақтар мен тест талаптары орындалғанда сертификат беру (`fn_issue_certificate`)
5. **Төлем қабылдау** — жеңілдік қолданып төлем қабылдау және курсқа автоматты тіркеу (`sp_process_payment_and_enroll`)

## Аналитикалық есептер нәтижелері (Қысқаша)

- **Жалпы курсты аяқтау пайызы (Completion Rate):** `54.17%` (24 жазылудың 13-і аяқталған). Көшбасшы курс: *Деректер Аналитикасы: Power BI және SQL* (`66.67%`).
- **Орташа тест балы:** `73.0% – 84.0%` аралығында. Ең жоғары орташа балл: *FastAPI & PostgreSQL Қорытынды тесті* (`84.0%`, өту пайызы `100%`).
- **Ең табысты автор-оқытушылар (таза табыс бойынша):**
  1. **Нұрлан Серікұлы** — `312 000 ₸` (авторлық төлем `234 000 ₸`, үлесі `30.94%`, рейтинг `4.8`)
  2. **Айгерім Қасымова** — `292 000 ₸` (авторлық төлем `204 400 ₸`, үлесі `28.96%`, рейтинг `4.5`)
  3. **Ержан Төлегенов** — `248 000 ₸` (авторлық төлем `186 000 ₸`, үлесі `24.60%`, рейтинг `4.4`)

Толық кестелер мен есептер:
- [docs/REPORT_KZ.md](docs/REPORT_KZ.md) — толық академиялық отчет
- [reports/query_results.md](reports/query_results.md) — SQL сұраныстардың экспортталған нәтижелері

## VS Code-та іске қосу

1. VS Code-та `case22-online-education-sql` бумасын ашыңыз (`File -> Open Folder...`).
2. Ұсынылған кеңейтімдерді орнатыңыз (`SQLite Viewer`, `SQLTools`, `Markdown Preview Mermaid Support`).
3. Дерекқорды қайта жинап, барлық есептерді тексеру үшін:
   - Терминалда: `python3 scripts/run_reports.py`
   - Немесе VS Code-та `Ctrl+Shift+B` (*Run Build Task*) басыңыз.

## GitHub-қа жүктеу

```bash
git remote add origin https://github.com/narimanoryntai10-art/case22-online-education-sql.git
git push -u origin main
```
