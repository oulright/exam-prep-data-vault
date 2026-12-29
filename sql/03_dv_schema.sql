-- =====================================================================
-- ЛР №2. Вариант 1.
-- Часть 2. Даталогическая модель Data Vault.
-- СУБД: PostgreSQL 16, схема exam_dv.
-- =====================================================================
-- Реализация учебная, но следует канонам Data Vault 2.0:
--   * Hubs содержат только бизнес-ключ и метаданные загрузки;
--   * Links хранят связи между хабами (и, при необходимости, между
--     связью и хабом через собственный суррогатный ключ);
--   * Satellites содержат описательные атрибуты и метаданные
--     (load_date, record_source), историчность обеспечивается
--     составным ключом (parent_id, load_date);
--   * в качестве ключей использованы BIGSERIAL (суррогатные ключи);
--     бизнес-ключи выделены в отдельные поля с ограничением UNIQUE.
--     Для промышленной реализации вместо BIGSERIAL можно применять
--     детерминированные SHA-256 хэш-ключи.
-- =====================================================================

DROP SCHEMA IF EXISTS exam_dv CASCADE;
CREATE SCHEMA exam_dv;
SET search_path TO exam_dv, public;

-- ---------------------------- ХАБЫ --------------------------------
-- Учебная группа: бизнес-ключ group_code из exam_3nf.study_group
CREATE TABLE hub_study_group (
    hub_study_group_id BIGSERIAL PRIMARY KEY,
    group_code VARCHAR(16) NOT NULL,
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_hub_study_group_bk UNIQUE (group_code)
);
COMMENT ON TABLE exam_dv.hub_study_group IS 'Учебная группа (хаб)';

-- Студент: бизнес-ключ student_no из exam_3nf.student
CREATE TABLE hub_student (
    hub_student_id BIGSERIAL PRIMARY KEY,
    student_no VARCHAR(16) NOT NULL,
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_hub_student_bk UNIQUE (student_no)
);
COMMENT ON TABLE exam_dv.hub_student IS 'Студент (хаб)';

-- Преподаватель: бизнес-ключ teacher_no из exam_3nf.teacher
CREATE TABLE hub_teacher (
    hub_teacher_id BIGSERIAL PRIMARY KEY,
    teacher_no VARCHAR(16) NOT NULL,
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_hub_teacher_bk UNIQUE (teacher_no)
);
COMMENT ON TABLE exam_dv.hub_teacher IS 'Преподаватель (хаб)';

-- Учебная дисциплина: бизнес-ключ discipline_code из exam_3nf.discipline
CREATE TABLE hub_discipline (
    hub_discipline_id BIGSERIAL PRIMARY KEY,
    discipline_code VARCHAR(16) NOT NULL,
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_hub_discipline_bk UNIQUE (discipline_code)
);
COMMENT ON TABLE exam_dv.hub_discipline IS 'Учебная дисциплина (хаб)';

-- Тема дисциплины: бизнес-ключ topic_code из exam_3nf.topic
CREATE TABLE hub_topic (
    hub_topic_id BIGSERIAL PRIMARY KEY,
    topic_code VARCHAR(24) NOT NULL,
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_hub_topic_bk UNIQUE (topic_code)
);
COMMENT ON TABLE exam_dv.hub_topic IS 'Тема дисциплины (хаб)';

-- Подготовительное задание: бизнес-ключ task_code из exam_3nf.prep_task
CREATE TABLE hub_task (
    hub_task_id BIGSERIAL PRIMARY KEY,
    task_code VARCHAR(24) NOT NULL,
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_hub_task_bk UNIQUE (task_code)
);
COMMENT ON TABLE exam_dv.hub_task IS 'Подготовительное задание (хаб)';

-- Экзамен: бизнес-ключ exam_code из exam_3nf.exam
CREATE TABLE hub_exam (
    hub_exam_id BIGSERIAL PRIMARY KEY,
    exam_code VARCHAR(24) NOT NULL,
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_hub_exam_bk UNIQUE (exam_code)
);
COMMENT ON TABLE exam_dv.hub_exam IS 'Экзамен (хаб)';

-- План подготовки: бизнес-ключ plan_no из exam_3nf.preparation_plan
CREATE TABLE hub_plan (
    hub_plan_id BIGSERIAL PRIMARY KEY,
    plan_no VARCHAR(20) NOT NULL,
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_hub_plan_bk UNIQUE (plan_no)
);
COMMENT ON TABLE exam_dv.hub_plan IS 'План подготовки (хаб)';

-- Попытка выполнения задания: бизнес-ключ attempt_no из exam_3nf.task_attempt
CREATE TABLE hub_attempt (
    hub_attempt_id BIGSERIAL PRIMARY KEY,
    attempt_no VARCHAR(24) NOT NULL,
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_hub_attempt_bk UNIQUE (attempt_no)
);
COMMENT ON TABLE exam_dv.hub_attempt IS 'Попытка выполнения задания (хаб)';

-- Консультация: бизнес-ключ consultation_no из exam_3nf.consultation
CREATE TABLE hub_consultation (
    hub_consultation_id BIGSERIAL PRIMARY KEY,
    consultation_no VARCHAR(20) NOT NULL,
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_hub_consultation_bk UNIQUE (consultation_no)
);
COMMENT ON TABLE exam_dv.hub_consultation IS 'Консультация (хаб)';

-- Результат экзамена: бизнес-ключ result_no из exam_3nf.exam_result
CREATE TABLE hub_exam_result (
    hub_exam_result_id BIGSERIAL PRIMARY KEY,
    result_no VARCHAR(24) NOT NULL,
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_hub_exam_result_bk UNIQUE (result_no)
);
COMMENT ON TABLE exam_dv.hub_exam_result IS 'Результат экзамена (хаб)';

-- --------------------------- СВЯЗИ --------------------------------
-- Связь студента с учебной группой
CREATE TABLE link_student_group (
link_student_group_id BIGSERIAL PRIMARY KEY,
    hub_student_id BIGINT NOT NULL REFERENCES exam_dv.hub_student(hub_student_id),
    hub_study_group_id BIGINT NOT NULL REFERENCES exam_dv.hub_study_group(hub_study_group_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_link_student_group UNIQUE (hub_student_id, hub_study_group_id)
);
COMMENT ON TABLE exam_dv.link_student_group IS 'Связь студента с учебной группой (связь)';

-- Связь темы с дисциплиной
CREATE TABLE link_topic_discipline (
link_topic_discipline_id BIGSERIAL PRIMARY KEY,
    hub_topic_id BIGINT NOT NULL REFERENCES exam_dv.hub_topic(hub_topic_id),
    hub_discipline_id BIGINT NOT NULL REFERENCES exam_dv.hub_discipline(hub_discipline_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_link_topic_discipline UNIQUE (hub_topic_id, hub_discipline_id)
);
COMMENT ON TABLE exam_dv.link_topic_discipline IS 'Связь темы с дисциплиной (связь)';

-- Связь задания с темой
CREATE TABLE link_task_topic (
link_task_topic_id BIGSERIAL PRIMARY KEY,
    hub_task_id BIGINT NOT NULL REFERENCES exam_dv.hub_task(hub_task_id),
    hub_topic_id BIGINT NOT NULL REFERENCES exam_dv.hub_topic(hub_topic_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_link_task_topic UNIQUE (hub_task_id, hub_topic_id)
);
COMMENT ON TABLE exam_dv.link_task_topic IS 'Связь задания с темой (связь)';

-- Экзамен: дисциплина и преподаватель
CREATE TABLE link_exam_discipline_teacher (
link_exam_discipline_teacher_id BIGSERIAL PRIMARY KEY,
    hub_exam_id BIGINT NOT NULL REFERENCES exam_dv.hub_exam(hub_exam_id),
    hub_discipline_id BIGINT NOT NULL REFERENCES exam_dv.hub_discipline(hub_discipline_id),
    hub_teacher_id BIGINT NOT NULL REFERENCES exam_dv.hub_teacher(hub_teacher_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_link_exam_discipline_teacher UNIQUE (hub_exam_id, hub_discipline_id, hub_teacher_id)
);
COMMENT ON TABLE exam_dv.link_exam_discipline_teacher IS 'Экзамен: дисциплина и преподаватель (связь)';

-- План: студент и целевой экзамен
CREATE TABLE link_plan_student_exam (
link_plan_student_exam_id BIGSERIAL PRIMARY KEY,
    hub_plan_id BIGINT NOT NULL REFERENCES exam_dv.hub_plan(hub_plan_id),
    hub_student_id BIGINT NOT NULL REFERENCES exam_dv.hub_student(hub_student_id),
    hub_exam_id BIGINT NOT NULL REFERENCES exam_dv.hub_exam(hub_exam_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_link_plan_student_exam UNIQUE (hub_plan_id, hub_student_id, hub_exam_id)
);
COMMENT ON TABLE exam_dv.link_plan_student_exam IS 'План: студент и целевой экзамен (связь)';

-- Пункт плана: план и задание
CREATE TABLE link_plan_task (
link_plan_task_id BIGSERIAL PRIMARY KEY,
    hub_plan_id BIGINT NOT NULL REFERENCES exam_dv.hub_plan(hub_plan_id),
    hub_task_id BIGINT NOT NULL REFERENCES exam_dv.hub_task(hub_task_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_link_plan_task UNIQUE (hub_plan_id, hub_task_id)
);
COMMENT ON TABLE exam_dv.link_plan_task IS 'Пункт плана: план и задание (связь)';

-- Попытка: студент и задание
CREATE TABLE link_attempt_student_task (
link_attempt_student_task_id BIGSERIAL PRIMARY KEY,
    hub_attempt_id BIGINT NOT NULL REFERENCES exam_dv.hub_attempt(hub_attempt_id),
    hub_student_id BIGINT NOT NULL REFERENCES exam_dv.hub_student(hub_student_id),
    hub_task_id BIGINT NOT NULL REFERENCES exam_dv.hub_task(hub_task_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_link_attempt_student_task UNIQUE (hub_attempt_id, hub_student_id, hub_task_id)
);
COMMENT ON TABLE exam_dv.link_attempt_student_task IS 'Попытка: студент и задание (связь)';

-- Консультация: преподаватель и тема
CREATE TABLE link_consultation_teacher_topic (
link_consultation_teacher_topic_id BIGSERIAL PRIMARY KEY,
    hub_consultation_id BIGINT NOT NULL REFERENCES exam_dv.hub_consultation(hub_consultation_id),
    hub_teacher_id BIGINT NOT NULL REFERENCES exam_dv.hub_teacher(hub_teacher_id),
    hub_topic_id BIGINT NOT NULL REFERENCES exam_dv.hub_topic(hub_topic_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_link_consultation_teacher_topic UNIQUE (hub_consultation_id, hub_teacher_id, hub_topic_id)
);
COMMENT ON TABLE exam_dv.link_consultation_teacher_topic IS 'Консультация: преподаватель и тема (связь)';

-- Результат: студент и экзамен
CREATE TABLE link_result_student_exam (
link_result_student_exam_id BIGSERIAL PRIMARY KEY,
    hub_exam_result_id BIGINT NOT NULL REFERENCES exam_dv.hub_exam_result(hub_exam_result_id),
    hub_student_id BIGINT NOT NULL REFERENCES exam_dv.hub_student(hub_student_id),
    hub_exam_id BIGINT NOT NULL REFERENCES exam_dv.hub_exam(hub_exam_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    CONSTRAINT uq_link_result_student_exam UNIQUE (hub_exam_result_id, hub_student_id, hub_exam_id)
);
COMMENT ON TABLE exam_dv.link_result_student_exam IS 'Результат: студент и экзамен (связь)';

-- ------------------------- СПУТНИКИ -------------------------------
-- Атрибуты учебной группы (родитель: hub_study_group)
CREATE TABLE sat_study_group (
    hub_study_group_id BIGINT NOT NULL REFERENCES exam_dv.hub_study_group(hub_study_group_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    group_name VARCHAR(64) NOT NULL,
    faculty VARCHAR(120) NOT NULL,
    specialty VARCHAR(120) NOT NULL,
    enrollment_year SMALLINT NOT NULL,
    CONSTRAINT pk_sat_study_group PRIMARY KEY (hub_study_group_id, load_date)
);
COMMENT ON TABLE exam_dv.sat_study_group IS 'Атрибуты учебной группы (спутник)';

-- Атрибуты студента (родитель: hub_student)
CREATE TABLE sat_student (
    hub_student_id BIGINT NOT NULL REFERENCES exam_dv.hub_student(hub_student_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    patronymic VARCHAR(50),
    email VARCHAR(120) NOT NULL,
    status VARCHAR(16) NOT NULL,
    CONSTRAINT pk_sat_student PRIMARY KEY (hub_student_id, load_date)
);
COMMENT ON TABLE exam_dv.sat_student IS 'Атрибуты студента (спутник)';

-- Атрибуты преподавателя (родитель: hub_teacher)
CREATE TABLE sat_teacher (
    hub_teacher_id BIGINT NOT NULL REFERENCES exam_dv.hub_teacher(hub_teacher_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    patronymic VARCHAR(50),
    email VARCHAR(120) NOT NULL,
    academic_degree VARCHAR(60),
    academic_title VARCHAR(60),
    position VARCHAR(60) NOT NULL,
    department VARCHAR(120) NOT NULL,
    CONSTRAINT pk_sat_teacher PRIMARY KEY (hub_teacher_id, load_date)
);
COMMENT ON TABLE exam_dv.sat_teacher IS 'Атрибуты преподавателя (спутник)';

-- Атрибуты дисциплины (родитель: hub_discipline)
CREATE TABLE sat_discipline (
    hub_discipline_id BIGINT NOT NULL REFERENCES exam_dv.hub_discipline(hub_discipline_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    title VARCHAR(150) NOT NULL,
    credits NUMERIC(3,1) NOT NULL,
    department VARCHAR(120) NOT NULL,
    description TEXT,
    CONSTRAINT pk_sat_discipline PRIMARY KEY (hub_discipline_id, load_date)
);
COMMENT ON TABLE exam_dv.sat_discipline IS 'Атрибуты дисциплины (спутник)';

-- Атрибуты темы (родитель: hub_topic)
CREATE TABLE sat_topic (
    hub_topic_id BIGINT NOT NULL REFERENCES exam_dv.hub_topic(hub_topic_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    topic_no SMALLINT NOT NULL,
    title VARCHAR(200) NOT NULL,
    description TEXT,
    complexity SMALLINT NOT NULL,
    exam_weight NUMERIC(4,3) NOT NULL,
    CONSTRAINT pk_sat_topic PRIMARY KEY (hub_topic_id, load_date)
);
COMMENT ON TABLE exam_dv.sat_topic IS 'Атрибуты темы (спутник)';

-- Атрибуты подготовительного задания (родитель: hub_task)
CREATE TABLE sat_task (
    hub_task_id BIGINT NOT NULL REFERENCES exam_dv.hub_task(hub_task_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    task_type VARCHAR(24) NOT NULL,
    title VARCHAR(200) NOT NULL,
    description TEXT,
    difficulty SMALLINT NOT NULL,
    max_points SMALLINT NOT NULL,
    estimated_minutes SMALLINT NOT NULL,
    CONSTRAINT pk_sat_task PRIMARY KEY (hub_task_id, load_date)
);
COMMENT ON TABLE exam_dv.sat_task IS 'Атрибуты подготовительного задания (спутник)';

-- Атрибуты экзамена (родитель: hub_exam)
CREATE TABLE sat_exam (
    hub_exam_id BIGINT NOT NULL REFERENCES exam_dv.hub_exam(hub_exam_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    exam_date DATE NOT NULL,
    start_time TIME NOT NULL,
    room VARCHAR(32) NOT NULL,
    exam_form VARCHAR(24) NOT NULL,
    max_points SMALLINT NOT NULL,
    CONSTRAINT pk_sat_exam PRIMARY KEY (hub_exam_id, load_date)
);
COMMENT ON TABLE exam_dv.sat_exam IS 'Атрибуты экзамена (спутник)';

-- Атрибуты плана подготовки (родитель: hub_plan)
CREATE TABLE sat_plan (
    hub_plan_id BIGINT NOT NULL REFERENCES exam_dv.hub_plan(hub_plan_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    created_at DATE NOT NULL,
    target_grade SMALLINT NOT NULL,
    planned_hours NUMERIC(5,1) NOT NULL,
    status VARCHAR(20) NOT NULL,
    CONSTRAINT pk_sat_plan PRIMARY KEY (hub_plan_id, load_date)
);
COMMENT ON TABLE exam_dv.sat_plan IS 'Атрибуты плана подготовки (спутник)';

-- Атрибуты пункта плана (спутник связи) (родитель: link_plan_task)
CREATE TABLE sat_plan_task (
    link_plan_task_id BIGINT NOT NULL REFERENCES exam_dv.link_plan_task(link_plan_task_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    item_no VARCHAR(20) NOT NULL,
    planned_date DATE NOT NULL,
    planned_minutes SMALLINT NOT NULL,
    priority SMALLINT NOT NULL,
    item_status VARCHAR(16) NOT NULL,
    CONSTRAINT pk_sat_plan_task PRIMARY KEY (link_plan_task_id, load_date)
);
COMMENT ON TABLE exam_dv.sat_plan_task IS 'Атрибуты пункта плана (спутник связи) (спутник)';

-- Атрибуты попытки выполнения (родитель: hub_attempt)
CREATE TABLE sat_attempt (
    hub_attempt_id BIGINT NOT NULL REFERENCES exam_dv.hub_attempt(hub_attempt_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    attempt_date DATE NOT NULL,
    score SMALLINT NOT NULL,
    time_spent_min SMALLINT NOT NULL,
    attempt_status VARCHAR(16) NOT NULL,
    feedback TEXT,
    CONSTRAINT pk_sat_attempt PRIMARY KEY (hub_attempt_id, load_date)
);
COMMENT ON TABLE exam_dv.sat_attempt IS 'Атрибуты попытки выполнения (спутник)';

-- Атрибуты консультации (родитель: hub_consultation)
CREATE TABLE sat_consultation (
    hub_consultation_id BIGINT NOT NULL REFERENCES exam_dv.hub_consultation(hub_consultation_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    starts_at TIMESTAMP NOT NULL,
    room_or_link VARCHAR(200) NOT NULL,
    consultation_format VARCHAR(16) NOT NULL,
    max_students SMALLINT NOT NULL,
    CONSTRAINT pk_sat_consultation PRIMARY KEY (hub_consultation_id, load_date)
);
COMMENT ON TABLE exam_dv.sat_consultation IS 'Атрибуты консультации (спутник)';

-- Атрибуты результата экзамена (родитель: hub_exam_result)
CREATE TABLE sat_exam_result (
    hub_exam_result_id BIGINT NOT NULL REFERENCES exam_dv.hub_exam_result(hub_exam_result_id),
    load_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    record_source VARCHAR(100) NOT NULL,
    attempt_no SMALLINT NOT NULL,
    result_date DATE NOT NULL,
    score SMALLINT NOT NULL,
    final_grade SMALLINT NOT NULL,
    CONSTRAINT pk_sat_exam_result PRIMARY KEY (hub_exam_result_id, load_date)
);
COMMENT ON TABLE exam_dv.sat_exam_result IS 'Атрибуты результата экзамена (спутник)';

--Индекс по дате загрузки для спутников (диагностика/историчность)

CREATE INDEX idx_sat_study_group_load_date ON exam_dv.sat_study_group (load_date);
CREATE INDEX idx_sat_student_load_date ON exam_dv.sat_student (load_date);
CREATE INDEX idx_sat_teacher_load_date ON exam_dv.sat_teacher (load_date);
CREATE INDEX idx_sat_discipline_load_date ON exam_dv.sat_discipline (load_date);
CREATE INDEX idx_sat_topic_load_date ON exam_dv.sat_topic (load_date);
CREATE INDEX idx_sat_task_load_date ON exam_dv.sat_task (load_date);
CREATE INDEX idx_sat_exam_load_date ON exam_dv.sat_exam (load_date);
CREATE INDEX idx_sat_plan_load_date ON exam_dv.sat_plan (load_date);
CREATE INDEX idx_sat_plan_task_load_date ON exam_dv.sat_plan_task (load_date);
CREATE INDEX idx_sat_attempt_load_date ON exam_dv.sat_attempt (load_date);
CREATE INDEX idx_sat_consultation_load_date ON exam_dv.sat_consultation (load_date);
CREATE INDEX idx_sat_exam_result_load_date ON exam_dv.sat_exam_result (load_date);