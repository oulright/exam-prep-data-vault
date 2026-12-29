# exam-prep-data-vault

Учебный проект по дисциплине «Хранилища данных»: модель базы данных для системы подготовки студентов к экзамену на отличную оценку.

Проект содержит код лабораторной работы №2 (вариант 1): реляционную модель в третьей нормальной форме (3NF) и модель хранилища данных в методологии Data Vault, реализованные на PostgreSQL 16.

## Состав проекта

```
sql/
  01_3nf_schema.sql       -- DDL схемы exam_3nf: 12 таблиц, ключи, ограничения, индексы, триггеры, представление
  02_3nf_data.sql         -- демонстрационные данные (синтетические)
  03_dv_schema.sql        -- DDL схемы exam_dv: 11 хабов, 9 связей, 12 спутников
  04_etl_to_dv.sql        -- первичная загрузка Data Vault из 3NF (идемпотентная)
  05_checks.sql           -- контрольные запросы и проверка ограничений
diagrams/
  3nf_model.png / .pdf / .dot    -- даталогическая модель 3NF
  dv_model.png / .pdf / .dot     -- даталогическая модель Data Vault
results/
  *.out                   -- вывод контрольных запусков PostgreSQL
```

## Требования

- PostgreSQL 16 (проверено на 16.16);
- клиент `psql`.

## Запуск

```sql
-- 1. Создать базу данных
CREATE DATABASE exam_prep;

-- 2. Подключиться к exam_prep и выполнить скрипты по порядку:
\i sql/01_3nf_schema.sql
\i sql/02_3nf_data.sql
\i sql/03_dv_schema.sql
\i sql/04_etl_to_dv.sql
\i sql/05_checks.sql
```

Или из командной строки:

```bash
createdb exam_prep
psql -d exam_prep -v ON_ERROR_STOP=1 -f sql/01_3nf_schema.sql
psql -d exam_prep -v ON_ERROR_STOP=1 -f sql/02_3nf_data.sql
psql -d exam_prep -v ON_ERROR_STOP=1 -f sql/03_dv_schema.sql
psql -d exam_prep -v ON_ERROR_STOP=1 -f sql/04_etl_to_dv.sql
psql -d exam_prep -v ON_ERROR_STOP=1 -f sql/05_checks.sql
```

## Краткое описание модели

Предметная область варианта 1: «Система должна описывать порядок подготовки к экзамену, предполагающий получение отличной оценки».

### 3NF (схема `exam_3nf`)

12 отношений: `study_group`, `student`, `teacher`, `discipline`, `topic`, `prep_task`, `exam`, `preparation_plan`, `plan_item`, `task_attempt`, `consultation`, `exam_result`.

- все неключевые атрибуты функционально полно зависят от первичного ключа;
- транзитивные зависимости устранены вынесением справочников;
- связь «многие-ко-многим» план ↔ задания реализована ассоциативной сущностью `plan_item`;
- целостность обеспечивается PK, FK, UNIQUE, CHECK и триггерами проверки баллов.

### Data Vault (схема `exam_dv`)

- **11 хабов** — `hub_study_group`, `hub_student`, `hub_teacher`, `hub_discipline`, `hub_topic`, `hub_task`, `hub_exam`, `hub_plan`, `hub_attempt`, `hub_consultation`, `hub_exam_result`: бизнес-ключ, суррогатный ключ, `load_date`, `record_source`;
- **9 связей** — `link_student_group`, `link_topic_discipline`, `link_task_topic`, `link_exam_discipline_teacher`, `link_plan_student_exam`, `link_plan_task`, `link_attempt_student_task`, `link_consultation_teacher_topic`, `link_result_student_exam`;
- **12 спутников** — атрибуты хабов/связи `link_plan_task` с историчностью по `(parent_id, load_date)`.

Скрипт `04_etl_to_dv.sql` очищает схему `exam_dv` и загружает все объекты из 3NF. В результате контрольного запуска загружено 32 объекта (11 хабов, 9 связей, 12 спутников); все связи разрешаются в хабы, бизнес-ключи уникальны.

## Автор

Кирилл Кошманов (GitHub: [oulright](https://github.com/oulright)).
