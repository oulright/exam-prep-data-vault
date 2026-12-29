-- =====================================================================
-- ЛР №2. Вариант 1. ETL: первичная загрузка Data Vault из модели 3NF.
-- Скрипт идемпотентен: очищает схему exam_dv и загружает её заново.
-- Запускать после 01_3nf_schema.sql, 02_3nf_data.sql, 03_dv_schema.sql.
-- =====================================================================
SET search_path TO exam_dv, public;
BEGIN;

TRUNCATE exam_dv.sat_exam_result, exam_dv.sat_consultation, exam_dv.sat_attempt, exam_dv.sat_plan_task, exam_dv.sat_plan, exam_dv.sat_exam, exam_dv.sat_task, exam_dv.sat_topic, exam_dv.sat_discipline, exam_dv.sat_teacher, exam_dv.sat_student, exam_dv.sat_study_group, exam_dv.link_result_student_exam, exam_dv.link_consultation_teacher_topic, exam_dv.link_attempt_student_task, exam_dv.link_plan_task, exam_dv.link_plan_student_exam, exam_dv.link_exam_discipline_teacher, exam_dv.link_task_topic, exam_dv.link_topic_discipline, exam_dv.link_student_group, exam_dv.hub_exam_result, exam_dv.hub_consultation, exam_dv.hub_attempt, exam_dv.hub_plan, exam_dv.hub_exam, exam_dv.hub_task, exam_dv.hub_topic, exam_dv.hub_discipline, exam_dv.hub_teacher, exam_dv.hub_student, exam_dv.hub_study_group RESTART IDENTITY CASCADE;

-- 1. Загрузка хабов: DISTINCT по бизнес-ключам
INSERT INTO exam_dv.hub_study_group (group_code, record_source)
SELECT DISTINCT group_code, 'exam_3nf.study_group' FROM exam_3nf.study_group
ORDER BY group_code
ON CONFLICT (group_code) DO NOTHING;
INSERT INTO exam_dv.hub_student (student_no, record_source)
SELECT DISTINCT student_no, 'exam_3nf.student' FROM exam_3nf.student
ORDER BY student_no
ON CONFLICT (student_no) DO NOTHING;
INSERT INTO exam_dv.hub_teacher (teacher_no, record_source)
SELECT DISTINCT teacher_no, 'exam_3nf.teacher' FROM exam_3nf.teacher
ORDER BY teacher_no
ON CONFLICT (teacher_no) DO NOTHING;
INSERT INTO exam_dv.hub_discipline (discipline_code, record_source)
SELECT DISTINCT discipline_code, 'exam_3nf.discipline' FROM exam_3nf.discipline
ORDER BY discipline_code
ON CONFLICT (discipline_code) DO NOTHING;
INSERT INTO exam_dv.hub_topic (topic_code, record_source)
SELECT DISTINCT topic_code, 'exam_3nf.topic' FROM exam_3nf.topic
ORDER BY topic_code
ON CONFLICT (topic_code) DO NOTHING;
INSERT INTO exam_dv.hub_task (task_code, record_source)
SELECT DISTINCT task_code, 'exam_3nf.prep_task' FROM exam_3nf.prep_task
ORDER BY task_code
ON CONFLICT (task_code) DO NOTHING;
INSERT INTO exam_dv.hub_exam (exam_code, record_source)
SELECT DISTINCT exam_code, 'exam_3nf.exam' FROM exam_3nf.exam
ORDER BY exam_code
ON CONFLICT (exam_code) DO NOTHING;
INSERT INTO exam_dv.hub_plan (plan_no, record_source)
SELECT DISTINCT plan_no, 'exam_3nf.preparation_plan' FROM exam_3nf.preparation_plan
ORDER BY plan_no
ON CONFLICT (plan_no) DO NOTHING;
INSERT INTO exam_dv.hub_attempt (attempt_no, record_source)
SELECT DISTINCT attempt_no, 'exam_3nf.task_attempt' FROM exam_3nf.task_attempt
ORDER BY attempt_no
ON CONFLICT (attempt_no) DO NOTHING;
INSERT INTO exam_dv.hub_consultation (consultation_no, record_source)
SELECT DISTINCT consultation_no, 'exam_3nf.consultation' FROM exam_3nf.consultation
ORDER BY consultation_no
ON CONFLICT (consultation_no) DO NOTHING;
INSERT INTO exam_dv.hub_exam_result (result_no, record_source)
SELECT DISTINCT result_no, 'exam_3nf.exam_result' FROM exam_3nf.exam_result
ORDER BY result_no
ON CONFLICT (result_no) DO NOTHING;

-- 2. Загрузка связей: соединение хабов по бизнес-ключам
-- Связь студента с учебной группой
INSERT INTO exam_dv.link_student_group (hub_student_id, hub_study_group_id, record_source)
SELECT hs.hub_student_id, hg.hub_study_group_id, 'exam_3nf.student'
FROM exam_3nf.student s
JOIN exam_dv.hub_student hs ON hs.student_no = s.student_no
JOIN exam_dv.hub_study_group hg ON hg.group_code = s.group_code
ON CONFLICT DO NOTHING;
-- Связь темы с дисциплиной
INSERT INTO exam_dv.link_topic_discipline (hub_topic_id, hub_discipline_id, record_source)
SELECT ht.hub_topic_id, hd.hub_discipline_id, 'exam_3nf.topic'
FROM exam_3nf.topic t
JOIN exam_dv.hub_topic ht ON ht.topic_code = t.topic_code
JOIN exam_dv.hub_discipline hd ON hd.discipline_code = t.discipline_code
ON CONFLICT DO NOTHING;
-- Связь задания с темой
INSERT INTO exam_dv.link_task_topic (hub_task_id, hub_topic_id, record_source)
SELECT htk.hub_task_id, ht.hub_topic_id, 'exam_3nf.prep_task'
FROM exam_3nf.prep_task pt
JOIN exam_dv.hub_task htk ON htk.task_code = pt.task_code
JOIN exam_dv.hub_topic ht ON ht.topic_code = pt.topic_code
ON CONFLICT DO NOTHING;
-- Экзамен: дисциплина и преподаватель
INSERT INTO exam_dv.link_exam_discipline_teacher (hub_exam_id, hub_discipline_id, hub_teacher_id, record_source)
SELECT he.hub_exam_id, hd.hub_discipline_id, ht.hub_teacher_id, 'exam_3nf.exam'
FROM exam_3nf.exam e
JOIN exam_dv.hub_exam he ON he.exam_code = e.exam_code
JOIN exam_dv.hub_discipline hd ON hd.discipline_code = e.discipline_code
JOIN exam_dv.hub_teacher ht ON ht.teacher_no = e.teacher_no
ON CONFLICT DO NOTHING;
-- План: студент и целевой экзамен
INSERT INTO exam_dv.link_plan_student_exam (hub_plan_id, hub_student_id, hub_exam_id, record_source)
SELECT hp.hub_plan_id, hs.hub_student_id, he.hub_exam_id, 'exam_3nf.preparation_plan'
FROM exam_3nf.preparation_plan p
JOIN exam_dv.hub_plan hp ON hp.plan_no = p.plan_no
JOIN exam_dv.hub_student hs ON hs.student_no = p.student_no
JOIN exam_dv.hub_exam he ON he.exam_code = p.exam_code
ON CONFLICT DO NOTHING;
-- Пункт плана: план и задание
INSERT INTO exam_dv.link_plan_task (hub_plan_id, hub_task_id, record_source)
SELECT hp.hub_plan_id, ht.hub_task_id, 'exam_3nf.plan_item'
FROM exam_3nf.plan_item pi
JOIN exam_dv.hub_plan hp ON hp.plan_no = pi.plan_no
JOIN exam_dv.hub_task ht ON ht.task_code = pi.task_code
ON CONFLICT DO NOTHING;
-- Попытка: студент и задание
INSERT INTO exam_dv.link_attempt_student_task (hub_attempt_id, hub_student_id, hub_task_id, record_source)
SELECT ha.hub_attempt_id, hs.hub_student_id, ht.hub_task_id, 'exam_3nf.task_attempt'
FROM exam_3nf.task_attempt a
JOIN exam_dv.hub_attempt ha ON ha.attempt_no = a.attempt_no
JOIN exam_dv.hub_student hs ON hs.student_no = a.student_no
JOIN exam_dv.hub_task ht ON ht.task_code = a.task_code
ON CONFLICT DO NOTHING;
-- Консультация: преподаватель и тема
INSERT INTO exam_dv.link_consultation_teacher_topic (hub_consultation_id, hub_teacher_id, hub_topic_id, record_source)
SELECT hc.hub_consultation_id, ht.hub_teacher_id, htp.hub_topic_id, 'exam_3nf.consultation'
FROM exam_3nf.consultation c
JOIN exam_dv.hub_consultation hc ON hc.consultation_no = c.consultation_no
JOIN exam_dv.hub_teacher ht ON ht.teacher_no = c.teacher_no
JOIN exam_dv.hub_topic htp ON htp.topic_code = c.topic_code
ON CONFLICT DO NOTHING;
-- Результат: студент и экзамен
INSERT INTO exam_dv.link_result_student_exam (hub_exam_result_id, hub_student_id, hub_exam_id, record_source)
SELECT hr.hub_exam_result_id, hs.hub_student_id, he.hub_exam_id, 'exam_3nf.exam_result'
FROM exam_3nf.exam_result r
JOIN exam_dv.hub_exam_result hr ON hr.result_no = r.result_no
JOIN exam_dv.hub_student hs ON hs.student_no = r.student_no
JOIN exam_dv.hub_exam he ON he.exam_code = r.exam_code
ON CONFLICT DO NOTHING;

-- 3. Загрузка спутников хабов
-- Атрибуты учебной группы
INSERT INTO exam_dv.sat_study_group (hub_study_group_id, record_source, group_name, faculty, specialty, enrollment_year)
SELECT h.hub_study_group_id, 'exam_3nf.study_group', s.group_name, s.faculty, s.specialty, s.enrollment_year
FROM exam_3nf.study_group s
JOIN exam_dv.hub_study_group h ON h.group_code = s.group_code
ON CONFLICT DO NOTHING;
-- Атрибуты студента
INSERT INTO exam_dv.sat_student (hub_student_id, record_source, last_name, first_name, patronymic, email, status)
SELECT h.hub_student_id, 'exam_3nf.student', s.last_name, s.first_name, s.patronymic, s.email, s.status
FROM exam_3nf.student s
JOIN exam_dv.hub_student h ON h.student_no = s.student_no
ON CONFLICT DO NOTHING;
-- Атрибуты преподавателя
INSERT INTO exam_dv.sat_teacher (hub_teacher_id, record_source, last_name, first_name, patronymic, email, academic_degree, academic_title, position, department)
SELECT h.hub_teacher_id, 'exam_3nf.teacher', s.last_name, s.first_name, s.patronymic, s.email, s.academic_degree, s.academic_title, s.position, s.department
FROM exam_3nf.teacher s
JOIN exam_dv.hub_teacher h ON h.teacher_no = s.teacher_no
ON CONFLICT DO NOTHING;
-- Атрибуты дисциплины
INSERT INTO exam_dv.sat_discipline (hub_discipline_id, record_source, title, credits, department, description)
SELECT h.hub_discipline_id, 'exam_3nf.discipline', s.title, s.credits, s.department, s.description
FROM exam_3nf.discipline s
JOIN exam_dv.hub_discipline h ON h.discipline_code = s.discipline_code
ON CONFLICT DO NOTHING;
-- Атрибуты темы
INSERT INTO exam_dv.sat_topic (hub_topic_id, record_source, topic_no, title, description, complexity, exam_weight)
SELECT h.hub_topic_id, 'exam_3nf.topic', s.topic_no, s.title, s.description, s.complexity, s.exam_weight
FROM exam_3nf.topic s
JOIN exam_dv.hub_topic h ON h.topic_code = s.topic_code
ON CONFLICT DO NOTHING;
-- Атрибуты подготовительного задания
INSERT INTO exam_dv.sat_task (hub_task_id, record_source, task_type, title, description, difficulty, max_points, estimated_minutes)
SELECT h.hub_task_id, 'exam_3nf.prep_task', s.task_type, s.title, s.description, s.difficulty, s.max_points, s.estimated_minutes
FROM exam_3nf.prep_task s
JOIN exam_dv.hub_task h ON h.task_code = s.task_code
ON CONFLICT DO NOTHING;
-- Атрибуты экзамена
INSERT INTO exam_dv.sat_exam (hub_exam_id, record_source, exam_date, start_time, room, exam_form, max_points)
SELECT h.hub_exam_id, 'exam_3nf.exam', s.exam_date, s.start_time, s.room, s.exam_form, s.max_points
FROM exam_3nf.exam s
JOIN exam_dv.hub_exam h ON h.exam_code = s.exam_code
ON CONFLICT DO NOTHING;
-- Атрибуты плана подготовки
INSERT INTO exam_dv.sat_plan (hub_plan_id, record_source, created_at, target_grade, planned_hours, status)
SELECT h.hub_plan_id, 'exam_3nf.preparation_plan', s.created_at, s.target_grade, s.planned_hours, s.status
FROM exam_3nf.preparation_plan s
JOIN exam_dv.hub_plan h ON h.plan_no = s.plan_no
ON CONFLICT DO NOTHING;
-- Атрибуты попытки выполнения
INSERT INTO exam_dv.sat_attempt (hub_attempt_id, record_source, attempt_date, score, time_spent_min, attempt_status, feedback)
SELECT h.hub_attempt_id, 'exam_3nf.task_attempt', s.attempt_date, s.score, s.time_spent_min, s.attempt_status, s.feedback
FROM exam_3nf.task_attempt s
JOIN exam_dv.hub_attempt h ON h.attempt_no = s.attempt_no
ON CONFLICT DO NOTHING;
-- Атрибуты консультации
INSERT INTO exam_dv.sat_consultation (hub_consultation_id, record_source, starts_at, room_or_link, consultation_format, max_students)
SELECT h.hub_consultation_id, 'exam_3nf.consultation', s.starts_at, s.room_or_link, s.consultation_format, s.max_students
FROM exam_3nf.consultation s
JOIN exam_dv.hub_consultation h ON h.consultation_no = s.consultation_no
ON CONFLICT DO NOTHING;
-- Атрибуты результата экзамена
INSERT INTO exam_dv.sat_exam_result (hub_exam_result_id, record_source, attempt_no, result_date, score, final_grade)
SELECT h.hub_exam_result_id, 'exam_3nf.exam_result', s.attempt_no, s.result_date, s.score, s.final_grade
FROM exam_3nf.exam_result s
JOIN exam_dv.hub_exam_result h ON h.result_no = s.result_no
ON CONFLICT DO NOTHING;
-- Спутник связи link_plan_task: атрибуты пункта плана
INSERT INTO exam_dv.sat_plan_task (link_plan_task_id, record_source, item_no, planned_date, planned_minutes, priority, item_status)
SELECT l.link_plan_task_id, 'exam_3nf.plan_item', pi.item_no, pi.planned_date, pi.planned_minutes, pi.priority, pi.item_status
FROM exam_3nf.plan_item pi
JOIN exam_dv.hub_plan hp ON hp.plan_no = pi.plan_no
JOIN exam_dv.hub_task ht ON ht.task_code = pi.task_code
JOIN exam_dv.link_plan_task l ON l.hub_plan_id = hp.hub_plan_id AND l.hub_task_id = ht.hub_task_id
ON CONFLICT DO NOTHING;

COMMIT;

-- Контроль количества загруженных записей
SELECT 'hub_study_group' AS dv_object, COUNT(*) AS rows FROM exam_dv.hub_study_group
UNION ALL SELECT 'hub_student', COUNT(*) FROM exam_dv.hub_student
UNION ALL SELECT 'hub_teacher', COUNT(*) FROM exam_dv.hub_teacher
UNION ALL SELECT 'hub_discipline', COUNT(*) FROM exam_dv.hub_discipline
UNION ALL SELECT 'hub_topic', COUNT(*) FROM exam_dv.hub_topic
UNION ALL SELECT 'hub_task', COUNT(*) FROM exam_dv.hub_task
UNION ALL SELECT 'hub_exam', COUNT(*) FROM exam_dv.hub_exam
UNION ALL SELECT 'hub_plan', COUNT(*) FROM exam_dv.hub_plan
UNION ALL SELECT 'hub_attempt', COUNT(*) FROM exam_dv.hub_attempt
UNION ALL SELECT 'hub_consultation', COUNT(*) FROM exam_dv.hub_consultation
UNION ALL SELECT 'hub_exam_result', COUNT(*) FROM exam_dv.hub_exam_result
UNION ALL SELECT 'link_student_group', COUNT(*) FROM exam_dv.link_student_group
UNION ALL SELECT 'link_topic_discipline', COUNT(*) FROM exam_dv.link_topic_discipline
UNION ALL SELECT 'link_task_topic', COUNT(*) FROM exam_dv.link_task_topic
UNION ALL SELECT 'link_exam_discipline_teacher', COUNT(*) FROM exam_dv.link_exam_discipline_teacher
UNION ALL SELECT 'link_plan_student_exam', COUNT(*) FROM exam_dv.link_plan_student_exam
UNION ALL SELECT 'link_plan_task', COUNT(*) FROM exam_dv.link_plan_task
UNION ALL SELECT 'link_attempt_student_task', COUNT(*) FROM exam_dv.link_attempt_student_task
UNION ALL SELECT 'link_consultation_teacher_topic', COUNT(*) FROM exam_dv.link_consultation_teacher_topic
UNION ALL SELECT 'link_result_student_exam', COUNT(*) FROM exam_dv.link_result_student_exam
UNION ALL SELECT 'sat_study_group', COUNT(*) FROM exam_dv.sat_study_group
UNION ALL SELECT 'sat_student', COUNT(*) FROM exam_dv.sat_student
UNION ALL SELECT 'sat_teacher', COUNT(*) FROM exam_dv.sat_teacher
UNION ALL SELECT 'sat_discipline', COUNT(*) FROM exam_dv.sat_discipline
UNION ALL SELECT 'sat_topic', COUNT(*) FROM exam_dv.sat_topic
UNION ALL SELECT 'sat_task', COUNT(*) FROM exam_dv.sat_task
UNION ALL SELECT 'sat_exam', COUNT(*) FROM exam_dv.sat_exam
UNION ALL SELECT 'sat_plan', COUNT(*) FROM exam_dv.sat_plan
UNION ALL SELECT 'sat_plan_task', COUNT(*) FROM exam_dv.sat_plan_task
UNION ALL SELECT 'sat_attempt', COUNT(*) FROM exam_dv.sat_attempt
UNION ALL SELECT 'sat_consultation', COUNT(*) FROM exam_dv.sat_consultation
UNION ALL SELECT 'sat_exam_result', COUNT(*) FROM exam_dv.sat_exam_result
ORDER BY dv_object;
