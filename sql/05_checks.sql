-- =====================================================================
-- ЛР №2. Контрольные запросы: демонстрация нормализации и работы Data Vault.
-- =====================================================================
\echo '=== 1. Структура 3NF: таблицы, первичные ключи, число атрибутов ==='
SELECT t.table_name,
       (SELECT COUNT(*) FROM information_schema.columns c WHERE c.table_schema='exam_3nf' AND c.table_name=t.table_name) AS columns_count
FROM information_schema.tables t
WHERE t.table_schema='exam_3nf' AND t.table_type='BASE TABLE'
ORDER BY t.table_name;

\echo '=== 2. Внешние ключи 3NF ==='
SELECT con.conname,
       rel.relname AS child_table,
       pg_get_constraintdef(con.oid) AS definition
FROM pg_constraint con
JOIN pg_class rel ON rel.oid=con.conrelid
JOIN pg_namespace n ON n.oid=rel.relnamespace
WHERE n.nspname='exam_3nf' AND con.contype='f'
ORDER BY child_table, con.conname;

\echo '=== 3. Прогресс выполнения планов подготовки ==='
SELECT plan_no, student_fio, discipline_title, target_grade, planned_items, completed_items, completion_percent
FROM exam_3nf.v_preparation_progress
ORDER BY plan_no;

\echo '=== 4. Проверка нормализации: транзитивных зависимостей нет, пример декомпозиции ==='
SELECT s.student_no, s.last_name, s.first_name, s.group_code, g.faculty, g.specialty
FROM exam_3nf.student s JOIN exam_3nf.study_group g ON g.group_code=s.group_code
ORDER BY s.student_no;

\echo '=== 5. Состав Data Vault по типам объектов ==='
SELECT 'Hubs' AS object_type, COUNT(*) AS objects, 0 AS rows FROM information_schema.tables WHERE table_schema='exam_dv' AND table_name LIKE 'hub_%'
UNION ALL
SELECT 'Links', (SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='exam_dv' AND table_name LIKE 'link_%'),
       (SELECT SUM(c) FROM (SELECT COUNT(*) c FROM exam_dv.link_student_group UNION ALL SELECT COUNT(*) FROM exam_dv.link_topic_discipline UNION ALL SELECT COUNT(*) FROM exam_dv.link_task_topic UNION ALL SELECT COUNT(*) FROM exam_dv.link_exam_discipline_teacher UNION ALL SELECT COUNT(*) FROM exam_dv.link_plan_student_exam UNION ALL SELECT COUNT(*) FROM exam_dv.link_plan_task UNION ALL SELECT COUNT(*) FROM exam_dv.link_attempt_student_task UNION ALL SELECT COUNT(*) FROM exam_dv.link_consultation_teacher_topic UNION ALL SELECT COUNT(*) FROM exam_dv.link_result_student_exam) q)
UNION ALL
SELECT 'Satellites', (SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='exam_dv' AND table_name LIKE 'sat_%'), 0;

\echo '=== 6. Проверка ссылочной целостности Data Vault: все связи разрешаются в хабы ==='
SELECT 'link_plan_task -> hubs' AS check_name, COUNT(*) AS total, COUNT(*) FILTER (WHERE hp.hub_plan_id IS NULL OR ht.hub_task_id IS NULL) AS broken
FROM exam_dv.link_plan_task l
LEFT JOIN exam_dv.hub_plan hp ON hp.hub_plan_id=l.hub_plan_id
LEFT JOIN exam_dv.hub_task ht ON ht.hub_task_id=l.hub_task_id;

\echo '=== 7. История загрузки спутника (record_source, load_date) ==='
SELECT hub_student_id, load_date, record_source, last_name, first_name, status
FROM exam_dv.sat_student ORDER BY hub_student_id;

\echo '=== 8. Пример восстановления витрины из Data Vault ==='
SELECT hp.plan_no, hs.student_no, ss.last_name || ' ' || ss.first_name AS student,
       hd.discipline_code, he.exam_code, sp.target_grade, sp.status AS plan_status, spi.item_no, spi.item_status
FROM exam_dv.link_plan_student_exam l
JOIN exam_dv.hub_plan hp ON hp.hub_plan_id=l.hub_plan_id
JOIN exam_dv.hub_student hs ON hs.hub_student_id=l.hub_student_id
JOIN exam_dv.sat_student ss ON ss.hub_student_id=hs.hub_student_id
JOIN exam_dv.hub_exam he ON he.hub_exam_id=l.hub_exam_id
JOIN exam_dv.link_exam_discipline_teacher ledt ON ledt.hub_exam_id=he.hub_exam_id
JOIN exam_dv.hub_discipline hd ON hd.hub_discipline_id=ledt.hub_discipline_id
JOIN exam_dv.sat_plan sp ON sp.hub_plan_id=hp.hub_plan_id
JOIN exam_dv.link_plan_task lpt ON lpt.hub_plan_id=hp.hub_plan_id
JOIN exam_dv.sat_plan_task spi ON spi.link_plan_task_id=lpt.link_plan_task_id
ORDER BY hp.plan_no, spi.item_no
LIMIT 15;

\echo '=== 9. Проверка ограничений: попытка выставить балл больше максимума должна упасть ==='
DO $$
BEGIN
    BEGIN
        INSERT INTO exam_3nf.task_attempt(attempt_no, student_no, task_code, attempt_date, score, time_spent_min, attempt_status)
        VALUES ('ATT-BAD-001', 'S-2021-001', 'DB-T01-T01', CURRENT_DATE, 999, 1, 'удачно');
        RAISE EXCEPTION 'ОШИБКА: ограничение не сработало';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'OK: попытка с баллом 999 отклонена триггером';
    END;
END $$;
