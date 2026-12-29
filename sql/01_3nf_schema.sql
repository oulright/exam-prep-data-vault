-- =====================================================================
-- ЛР №2. Вариант 1.
-- Предметная область: порядок подготовки к экзамену, предполагающий
-- получение отличной оценки.
-- Часть 1. Даталогическая модель в третьей нормальной форме (3NF).
-- СУБД: PostgreSQL 16. Кодировка: UTF-8.
-- =====================================================================
-- Модель состоит из 12 отношений. Все отношения приведены к 3NF:
--   * каждая таблица имеет первичный ключ (бизнес-ключ);
--   * неключевые атрибуты функционально полно зависят только от ПК;
--   * транзитивные зависимости устранены вынесением справочников
--     (study_group, teacher, discipline, topic, prep_task, exam);
--   * связи «многие-ко-многим» с атрибутами реализованы через
--     ассоциативные сущности plan_item и task_attempt.
-- =====================================================================

DROP SCHEMA IF EXISTS exam_3nf CASCADE;
CREATE SCHEMA exam_3nf;
SET search_path TO exam_3nf, public;

-- Учебная группа (студенческая группа).
CREATE TABLE study_group (
    group_code VARCHAR(16) PRIMARY KEY,
    group_name VARCHAR(64) NOT NULL,
    faculty VARCHAR(120) NOT NULL,
    specialty VARCHAR(120) NOT NULL,
    enrollment_year SMALLINT NOT NULL CHECK (enrollment_year BETWEEN 2015 AND 2100),
    CONSTRAINT uq_study_group_name UNIQUE (group_name)
);
COMMENT ON TABLE exam_3nf.study_group IS 'Учебная группа (студенческая группа).';
COMMENT ON COLUMN exam_3nf.study_group.group_code IS 'Бизнес-ключ учебной группы';
COMMENT ON COLUMN exam_3nf.study_group.group_name IS 'Название/шифр группы';
COMMENT ON COLUMN exam_3nf.study_group.faculty IS 'Институт/факультет';
COMMENT ON COLUMN exam_3nf.study_group.specialty IS 'Направление подготовки';
COMMENT ON COLUMN exam_3nf.study_group.enrollment_year IS 'Год поступления';

-- Студент — субъект подготовки к экзамену.
CREATE TABLE student (
    student_no VARCHAR(16) PRIMARY KEY,
    last_name VARCHAR(50) NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    patronymic VARCHAR(50),
    email VARCHAR(120) NOT NULL,
    group_code VARCHAR(16) NOT NULL REFERENCES exam_3nf.study_group(group_code) ON UPDATE CASCADE ON DELETE RESTRICT,
    status VARCHAR(16) NOT NULL DEFAULT 'учится' CHECK (status IN ('учится', 'академ.отпуск', 'отчислен', 'выпускник')),
    CONSTRAINT uq_student_email UNIQUE (email)
);
COMMENT ON TABLE exam_3nf.student IS 'Студент — субъект подготовки к экзамену.';
COMMENT ON COLUMN exam_3nf.student.student_no IS 'Номер зачётной книжки/студенческий билет (бизнес-ключ)';
COMMENT ON COLUMN exam_3nf.student.last_name IS 'Фамилия';
COMMENT ON COLUMN exam_3nf.student.first_name IS 'Имя';
COMMENT ON COLUMN exam_3nf.student.patronymic IS 'Отчество';
COMMENT ON COLUMN exam_3nf.student.email IS 'Корпоративная/учебная почта';
COMMENT ON COLUMN exam_3nf.student.group_code IS 'Учебная группа';
COMMENT ON COLUMN exam_3nf.student.status IS 'Статус студента';

-- Преподаватель, проводящий консультации и экзамен.
CREATE TABLE teacher (
    teacher_no VARCHAR(16) PRIMARY KEY,
    last_name VARCHAR(50) NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    patronymic VARCHAR(50),
    email VARCHAR(120) NOT NULL,
    academic_degree VARCHAR(60),
    academic_title VARCHAR(60),
    position VARCHAR(60) NOT NULL,
    department VARCHAR(120) NOT NULL,
    CONSTRAINT uq_teacher_email UNIQUE (email)
);
COMMENT ON TABLE exam_3nf.teacher IS 'Преподаватель, проводящий консультации и экзамен.';
COMMENT ON COLUMN exam_3nf.teacher.teacher_no IS 'Табельный номер (бизнес-ключ)';
COMMENT ON COLUMN exam_3nf.teacher.last_name IS 'Фамилия';
COMMENT ON COLUMN exam_3nf.teacher.first_name IS 'Имя';
COMMENT ON COLUMN exam_3nf.teacher.patronymic IS 'Отчество';
COMMENT ON COLUMN exam_3nf.teacher.email IS 'Электронная почта';
COMMENT ON COLUMN exam_3nf.teacher.academic_degree IS 'Учёная степень';
COMMENT ON COLUMN exam_3nf.teacher.academic_title IS 'Учёное звание';
COMMENT ON COLUMN exam_3nf.teacher.position IS 'Должность';
COMMENT ON COLUMN exam_3nf.teacher.department IS 'Кафедра';

-- Учебная дисциплина, по которой сдаётся экзамен.
CREATE TABLE discipline (
    discipline_code VARCHAR(16) PRIMARY KEY,
    title VARCHAR(150) NOT NULL,
    credits NUMERIC(3,1) NOT NULL CHECK (credits > 0),
    department VARCHAR(120) NOT NULL,
    description TEXT
);
COMMENT ON TABLE exam_3nf.discipline IS 'Учебная дисциплина, по которой сдаётся экзамен.';
COMMENT ON COLUMN exam_3nf.discipline.discipline_code IS 'Код дисциплины (бизнес-ключ)';
COMMENT ON COLUMN exam_3nf.discipline.title IS 'Название дисциплины';
COMMENT ON COLUMN exam_3nf.discipline.credits IS 'Трудоёмкость в зачётных единицах';
COMMENT ON COLUMN exam_3nf.discipline.department IS 'Ответственная кафедра';
COMMENT ON COLUMN exam_3nf.discipline.description IS 'Аннотация дисциплины';

-- Тема дисциплины — единица содержания экзаменационного материала.
CREATE TABLE topic (
    topic_code VARCHAR(24) PRIMARY KEY,
    discipline_code VARCHAR(16) NOT NULL REFERENCES exam_3nf.discipline(discipline_code) ON UPDATE CASCADE ON DELETE CASCADE,
    topic_no SMALLINT NOT NULL CHECK (topic_no > 0),
    title VARCHAR(200) NOT NULL,
    description TEXT,
    complexity SMALLINT NOT NULL CHECK (complexity BETWEEN 1 AND 5),
    exam_weight NUMERIC(4,3) NOT NULL CHECK (exam_weight > 0 AND exam_weight <= 1),
    CONSTRAINT uq_topic_number UNIQUE (discipline_code, topic_no)
);
COMMENT ON TABLE exam_3nf.topic IS 'Тема дисциплины — единица содержания экзаменационного материала.';
COMMENT ON COLUMN exam_3nf.topic.topic_code IS 'Код темы (бизнес-ключ)';
COMMENT ON COLUMN exam_3nf.topic.discipline_code IS 'Дисциплина';
COMMENT ON COLUMN exam_3nf.topic.topic_no IS 'Порядковый номер темы в дисциплине';
COMMENT ON COLUMN exam_3nf.topic.title IS 'Название темы';
COMMENT ON COLUMN exam_3nf.topic.description IS 'Содержание темы';
COMMENT ON COLUMN exam_3nf.topic.complexity IS 'Сложность темы (1–5)';
COMMENT ON COLUMN exam_3nf.topic.exam_weight IS 'Вес темы в экзаменационном билете (доля)';

-- Подготовительное задание (теоретический вопрос, задача, тест, практика).
CREATE TABLE prep_task (
    task_code VARCHAR(24) PRIMARY KEY,
    topic_code VARCHAR(24) NOT NULL REFERENCES exam_3nf.topic(topic_code) ON UPDATE CASCADE ON DELETE CASCADE,
    task_type VARCHAR(24) NOT NULL CHECK (task_type IN ('теория', 'задача', 'тест', 'контрольный вопрос', 'практика')),
    title VARCHAR(200) NOT NULL,
    description TEXT,
    difficulty SMALLINT NOT NULL CHECK (difficulty BETWEEN 1 AND 5),
    max_points SMALLINT NOT NULL CHECK (max_points > 0),
    estimated_minutes SMALLINT NOT NULL CHECK (estimated_minutes > 0)
);
COMMENT ON TABLE exam_3nf.prep_task IS 'Подготовительное задание (теоретический вопрос, задача, тест, практика).';
COMMENT ON COLUMN exam_3nf.prep_task.task_code IS 'Код задания (бизнес-ключ)';
COMMENT ON COLUMN exam_3nf.prep_task.topic_code IS 'Тема, к которой относится задание';
COMMENT ON COLUMN exam_3nf.prep_task.task_type IS 'Тип задания';
COMMENT ON COLUMN exam_3nf.prep_task.title IS 'Краткое название задания';
COMMENT ON COLUMN exam_3nf.prep_task.description IS 'Формулировка задания';
COMMENT ON COLUMN exam_3nf.prep_task.difficulty IS 'Сложность задания (1–5)';
COMMENT ON COLUMN exam_3nf.prep_task.max_points IS 'Максимальный балл';
COMMENT ON COLUMN exam_3nf.prep_task.estimated_minutes IS 'Оценка времени выполнения, мин';

-- Экзаменационное мероприятие по дисциплине: дата, время, аудитория, форма.
CREATE TABLE exam (
    exam_code VARCHAR(24) PRIMARY KEY,
    discipline_code VARCHAR(16) NOT NULL REFERENCES exam_3nf.discipline(discipline_code) ON UPDATE CASCADE ON DELETE RESTRICT,
    teacher_no VARCHAR(16) NOT NULL REFERENCES exam_3nf.teacher(teacher_no) ON UPDATE CASCADE ON DELETE RESTRICT,
    exam_date DATE NOT NULL,
    start_time TIME NOT NULL,
    room VARCHAR(32) NOT NULL,
    exam_form VARCHAR(24) NOT NULL CHECK (exam_form IN ('устный', 'письменный', 'тест', 'смешанный')),
    max_points SMALLINT NOT NULL CHECK (max_points > 0),
    CONSTRAINT uq_exam_schedule UNIQUE (discipline_code, teacher_no, exam_date, start_time)
);
COMMENT ON TABLE exam_3nf.exam IS 'Экзаменационное мероприятие по дисциплине: дата, время, аудитория, форма.';
COMMENT ON COLUMN exam_3nf.exam.exam_code IS 'Код экзамена (бизнес-ключ)';
COMMENT ON COLUMN exam_3nf.exam.discipline_code IS 'Дисциплина';
COMMENT ON COLUMN exam_3nf.exam.teacher_no IS 'Преподаватель/экзаменатор';
COMMENT ON COLUMN exam_3nf.exam.exam_date IS 'Дата экзамена';
COMMENT ON COLUMN exam_3nf.exam.start_time IS 'Время начала';
COMMENT ON COLUMN exam_3nf.exam.room IS 'Аудитория';
COMMENT ON COLUMN exam_3nf.exam.exam_form IS 'Форма проведения';
COMMENT ON COLUMN exam_3nf.exam.max_points IS 'Максимальный балл за экзамен';

-- Индивидуальный план подготовки студента к экзамену с целевой оценкой.
CREATE TABLE preparation_plan (
    plan_no VARCHAR(20) PRIMARY KEY,
    student_no VARCHAR(16) NOT NULL REFERENCES exam_3nf.student(student_no) ON UPDATE CASCADE ON DELETE CASCADE,
    exam_code VARCHAR(24) NOT NULL REFERENCES exam_3nf.exam(exam_code) ON UPDATE CASCADE ON DELETE RESTRICT,
    created_at DATE NOT NULL DEFAULT CURRENT_DATE,
    target_grade SMALLINT NOT NULL CHECK (target_grade BETWEEN 2 AND 5),
    planned_hours NUMERIC(5,1) NOT NULL CHECK (planned_hours > 0),
    status VARCHAR(20) NOT NULL CHECK (status IN ('черновик', 'активен', 'завершён', 'отменён')),
    CONSTRAINT uq_plan_student_exam UNIQUE (student_no, exam_code)
);
COMMENT ON TABLE exam_3nf.preparation_plan IS 'Индивидуальный план подготовки студента к экзамену с целевой оценкой.';
COMMENT ON COLUMN exam_3nf.preparation_plan.plan_no IS 'Номер плана (бизнес-ключ)';
COMMENT ON COLUMN exam_3nf.preparation_plan.student_no IS 'Студент';
COMMENT ON COLUMN exam_3nf.preparation_plan.exam_code IS 'Целевой экзамен';
COMMENT ON COLUMN exam_3nf.preparation_plan.created_at IS 'Дата создания плана';
COMMENT ON COLUMN exam_3nf.preparation_plan.target_grade IS 'Целевая оценка (для отличной — 5)';
COMMENT ON COLUMN exam_3nf.preparation_plan.planned_hours IS 'Планируемая трудоёмкость, ч';
COMMENT ON COLUMN exam_3nf.preparation_plan.status IS 'Статус плана';

-- Пункт плана: запланированное задание с датой, приоритетом и статусом.
CREATE TABLE plan_item (
    item_no VARCHAR(20) PRIMARY KEY,
    plan_no VARCHAR(20) NOT NULL REFERENCES exam_3nf.preparation_plan(plan_no) ON UPDATE CASCADE ON DELETE CASCADE,
    task_code VARCHAR(24) NOT NULL REFERENCES exam_3nf.prep_task(task_code) ON UPDATE CASCADE ON DELETE RESTRICT,
    planned_date DATE NOT NULL,
    planned_minutes SMALLINT NOT NULL CHECK (planned_minutes > 0),
    priority SMALLINT NOT NULL DEFAULT 2 CHECK (priority BETWEEN 1 AND 3),
    item_status VARCHAR(16) NOT NULL CHECK (item_status IN ('запланировано', 'выполнено', 'пропущено', 'перенесено')),
    CONSTRAINT uq_plan_item UNIQUE (plan_no, task_code)
);
COMMENT ON TABLE exam_3nf.plan_item IS 'Пункт плана: запланированное задание с датой, приоритетом и статусом.';
COMMENT ON COLUMN exam_3nf.plan_item.item_no IS 'Номер пункта плана (бизнес-ключ)';
COMMENT ON COLUMN exam_3nf.plan_item.plan_no IS 'План подготовки';
COMMENT ON COLUMN exam_3nf.plan_item.task_code IS 'Подготовительное задание';
COMMENT ON COLUMN exam_3nf.plan_item.planned_date IS 'Плановая дата выполнения';
COMMENT ON COLUMN exam_3nf.plan_item.planned_minutes IS 'Плановая длительность, мин';
COMMENT ON COLUMN exam_3nf.plan_item.priority IS 'Приоритет (1 — высокий)';
COMMENT ON COLUMN exam_3nf.plan_item.item_status IS 'Статус выполнения пункта';

-- Попытка выполнения подготовительного задания студентом (результат самопроверки).
CREATE TABLE task_attempt (
    attempt_no VARCHAR(24) PRIMARY KEY,
    student_no VARCHAR(16) NOT NULL REFERENCES exam_3nf.student(student_no) ON UPDATE CASCADE ON DELETE CASCADE,
    task_code VARCHAR(24) NOT NULL REFERENCES exam_3nf.prep_task(task_code) ON UPDATE CASCADE ON DELETE RESTRICT,
    attempt_date DATE NOT NULL,
    score SMALLINT NOT NULL CHECK (score >= 0),
    time_spent_min SMALLINT NOT NULL CHECK (time_spent_min >= 0),
    attempt_status VARCHAR(16) NOT NULL CHECK (attempt_status IN ('успешно', 'частично', 'неудачно')),
    feedback TEXT
);
COMMENT ON TABLE exam_3nf.task_attempt IS 'Попытка выполнения подготовительного задания студентом (результат самопроверки).';
COMMENT ON COLUMN exam_3nf.task_attempt.attempt_no IS 'Номер попытки (бизнес-ключ)';
COMMENT ON COLUMN exam_3nf.task_attempt.student_no IS 'Студент';
COMMENT ON COLUMN exam_3nf.task_attempt.task_code IS 'Задание';
COMMENT ON COLUMN exam_3nf.task_attempt.attempt_date IS 'Дата попытки';
COMMENT ON COLUMN exam_3nf.task_attempt.score IS 'Набранный балл';
COMMENT ON COLUMN exam_3nf.task_attempt.time_spent_min IS 'Затраченное время, мин';
COMMENT ON COLUMN exam_3nf.task_attempt.attempt_status IS 'Итог попытки';
COMMENT ON COLUMN exam_3nf.task_attempt.feedback IS 'Комментарий/разбор ошибок';

-- Консультация преподавателя по теме дисциплины (очно или онлайн).
CREATE TABLE consultation (
    consultation_no VARCHAR(20) PRIMARY KEY,
    teacher_no VARCHAR(16) NOT NULL REFERENCES exam_3nf.teacher(teacher_no) ON UPDATE CASCADE ON DELETE RESTRICT,
    topic_code VARCHAR(24) NOT NULL REFERENCES exam_3nf.topic(topic_code) ON UPDATE CASCADE ON DELETE CASCADE,
    starts_at TIMESTAMP NOT NULL,
    room_or_link VARCHAR(200) NOT NULL,
    consultation_format VARCHAR(16) NOT NULL CHECK (consultation_format IN ('очно', 'онлайн')),
    max_students SMALLINT NOT NULL CHECK (max_students > 0),
    CONSTRAINT uq_consultation_schedule UNIQUE (teacher_no, starts_at)
);
COMMENT ON TABLE exam_3nf.consultation IS 'Консультация преподавателя по теме дисциплины (очно или онлайн).';
COMMENT ON COLUMN exam_3nf.consultation.consultation_no IS 'Номер консультации (бизнес-ключ)';
COMMENT ON COLUMN exam_3nf.consultation.teacher_no IS 'Преподаватель';
COMMENT ON COLUMN exam_3nf.consultation.topic_code IS 'Тема консультации';
COMMENT ON COLUMN exam_3nf.consultation.starts_at IS 'Дата и время начала';
COMMENT ON COLUMN exam_3nf.consultation.room_or_link IS 'Аудитория или ссылка на онлайн-встречу';
COMMENT ON COLUMN exam_3nf.consultation.consultation_format IS 'Формат';
COMMENT ON COLUMN exam_3nf.consultation.max_students IS 'Максимальное число участников';

-- Результат попытки сдачи экзамена студентом (итоговая оценка).
CREATE TABLE exam_result (
    result_no VARCHAR(24) PRIMARY KEY,
    student_no VARCHAR(16) NOT NULL REFERENCES exam_3nf.student(student_no) ON UPDATE CASCADE ON DELETE CASCADE,
    exam_code VARCHAR(24) NOT NULL REFERENCES exam_3nf.exam(exam_code) ON UPDATE CASCADE ON DELETE RESTRICT,
    attempt_no SMALLINT NOT NULL CHECK (attempt_no BETWEEN 1 AND 5),
    result_date DATE NOT NULL,
    score SMALLINT NOT NULL CHECK (score >= 0),
    final_grade SMALLINT NOT NULL CHECK (final_grade BETWEEN 2 AND 5),
    CONSTRAINT uq_exam_result_attempt UNIQUE (student_no, exam_code, attempt_no)
);
COMMENT ON TABLE exam_3nf.exam_result IS 'Результат попытки сдачи экзамена студентом (итоговая оценка).';
COMMENT ON COLUMN exam_3nf.exam_result.result_no IS 'Номер результата (бизнес-ключ)';
COMMENT ON COLUMN exam_3nf.exam_result.student_no IS 'Студент';
COMMENT ON COLUMN exam_3nf.exam_result.exam_code IS 'Экзамен';
COMMENT ON COLUMN exam_3nf.exam_result.attempt_no IS 'Номер попытки сдачи';
COMMENT ON COLUMN exam_3nf.exam_result.result_date IS 'Дата объявления результата';
COMMENT ON COLUMN exam_3nf.exam_result.score IS 'Набранный балл';
COMMENT ON COLUMN exam_3nf.exam_result.final_grade IS 'Итоговая оценка по шкале 2–5';

-- Индексы по внешним ключам для ускорения соединений
CREATE INDEX idx_student_group ON exam_3nf.student (group_code);
CREATE INDEX idx_topic_discipline ON exam_3nf.topic (discipline_code);
CREATE INDEX idx_task_topic ON exam_3nf.prep_task (topic_code);
CREATE INDEX idx_exam_discipline ON exam_3nf.exam (discipline_code);
CREATE INDEX idx_exam_teacher ON exam_3nf.exam (teacher_no);
CREATE INDEX idx_plan_student ON exam_3nf.preparation_plan (student_no);
CREATE INDEX idx_plan_exam ON exam_3nf.preparation_plan (exam_code);
CREATE INDEX idx_plan_item_plan ON exam_3nf.plan_item (plan_no);
CREATE INDEX idx_plan_item_task ON exam_3nf.plan_item (task_code);
CREATE INDEX idx_attempt_student ON exam_3nf.task_attempt (student_no);
CREATE INDEX idx_attempt_task ON exam_3nf.task_attempt (task_code);
CREATE INDEX idx_consultation_teacher ON exam_3nf.consultation (teacher_no);
CREATE INDEX idx_consultation_topic ON exam_3nf.consultation (topic_code);
CREATE INDEX idx_result_student ON exam_3nf.exam_result (student_no);
CREATE INDEX idx_result_exam ON exam_3nf.exam_result (exam_code);

-- =====================================================================
-- Триггеры целостности: балл не может превышать максимум родительской сущности
-- (проверка межтабличного ограничения, которое нельзя выразить CHECK).
-- =====================================================================
CREATE OR REPLACE FUNCTION exam_3nf.check_attempt_score()
RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
    v_max SMALLINT;
BEGIN
    SELECT max_points INTO v_max FROM exam_3nf.prep_task WHERE task_code = NEW.task_code;
    IF v_max IS NOT NULL AND NEW.score > v_max THEN
        RAISE EXCEPTION 'Балл попытки % превышает max_points=% задания %', NEW.attempt_no, v_max, NEW.task_code
            USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_attempt_score_check
    BEFORE INSERT OR UPDATE OF score, task_code ON exam_3nf.task_attempt
    FOR EACH ROW EXECUTE FUNCTION exam_3nf.check_attempt_score();

CREATE OR REPLACE FUNCTION exam_3nf.check_exam_result_score()
RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
    v_max SMALLINT;
BEGIN
    SELECT max_points INTO v_max FROM exam_3nf.exam WHERE exam_code = NEW.exam_code;
    IF v_max IS NOT NULL AND NEW.score > v_max THEN
        RAISE EXCEPTION 'Балл результата % превышает max_points=% экзамена %', NEW.result_no, v_max, NEW.exam_code
            USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
END;
$$;
CREATE TRIGGER trg_exam_result_score_check
    BEFORE INSERT OR UPDATE OF score, exam_code ON exam_3nf.exam_result
    FOR EACH ROW EXECUTE FUNCTION exam_3nf.check_exam_result_score();

-- Представление для контроля готовности студентов (удобно для отчёта).
CREATE OR REPLACE VIEW exam_3nf.v_preparation_progress AS
SELECT p.plan_no,
       s.student_no,
       s.last_name || ' ' || s.first_name || COALESCE(' ' || s.patronymic, '') AS student_fio,
       d.discipline_code,
       d.title AS discipline_title,
       p.target_grade,
       p.status AS plan_status,
       COUNT(pi.item_no) AS planned_items,
       COUNT(*) FILTER (WHERE pi.item_status = 'выполнено') AS completed_items,
       ROUND(100.0 * COUNT(*) FILTER (WHERE pi.item_status = 'выполнено') / NULLIF(COUNT(pi.item_no), 0), 1) AS completion_percent
FROM exam_3nf.preparation_plan p
JOIN exam_3nf.student s ON s.student_no = p.student_no
JOIN exam_3nf.exam e ON e.exam_code = p.exam_code
JOIN exam_3nf.discipline d ON d.discipline_code = e.discipline_code
LEFT JOIN exam_3nf.plan_item pi ON pi.plan_no = p.plan_no
GROUP BY p.plan_no, s.student_no, s.last_name, s.first_name, s.patronymic,
         d.discipline_code, d.title, p.target_grade, p.status;
COMMENT ON VIEW exam_3nf.v_preparation_progress IS 'Прогресс выполнения индивидуальных планов подготовки к экзаменам';
