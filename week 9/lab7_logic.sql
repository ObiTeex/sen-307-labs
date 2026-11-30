USE sen307_2411868;

-- VUA-SEN307 Database Systems
-- Week 9 Practical - Lab 7
-- Views, Stored Procedures and Triggers


-- ============================================================
-- PART 1: VIEW - student_course_summary
-- ============================================================

CREATE OR REPLACE VIEW student_course_summary AS
SELECT
    s.student_id,
    s.matric_no,
    s.full_name,
    COUNT(e.course_id) AS total_courses
FROM student s
LEFT JOIN enrolment e
    ON s.student_id = e.student_id
GROUP BY
    s.student_id,
    s.matric_no,
    s.full_name;

-- Display all students and their course counts
SELECT *
FROM student_course_summary
ORDER BY total_courses DESC;

-- List students with 3 or more courses
SELECT *
FROM student_course_summary
WHERE total_courses >= 3
ORDER BY total_courses DESC;

-- A view is better because it saves a frequently used query,
-- reduces repeated JOIN code, and makes queries easier to maintain.


-- ============================================================
-- PART 2: STORED PROCEDURE - enroll_student
-- ============================================================

DROP PROCEDURE IF EXISTS enroll_student;

DELIMITER //

CREATE PROCEDURE enroll_student(
    IN p_student_id INT,
    IN p_course_id INT
)
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM enrolment
        WHERE student_id = p_student_id
          AND course_id = p_course_id
    ) THEN

        INSERT INTO enrolment (student_id, course_id)
        VALUES (p_student_id, p_course_id);

        SELECT 'Enrolment successful' AS message;

    ELSE

        SELECT 'Student is already registered for this course'
        AS message;

    END IF;
END //

DELIMITER ;

-- Test calls (already completed during the practical)
-- CALL enroll_student(1, 10);
-- CALL enroll_student(1, 10);


-- ============================================================
-- PART 3: TRIGGER - maximum 40 students per course/session
-- ============================================================

DROP TRIGGER IF EXISTS trg_enrolment_capacity;

DELIMITER //

CREATE TRIGGER trg_enrolment_capacity
BEFORE INSERT ON enrolment
FOR EACH ROW
BEGIN
    DECLARE current_count INT;

    SELECT COUNT(*)
    INTO current_count
    FROM enrolment
    WHERE course_id = NEW.course_id
      AND academic_session = NEW.academic_session;

    IF current_count >= 40 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Enrolment rejected: course has reached its maximum capacity of 40 students';
    END IF;

END //

DELIMITER ;


-- Verify the view
SHOW FULL TABLES
WHERE Table_type = 'VIEW';

-- Verify the trigger
SHOW TRIGGERS
WHERE `Trigger` = 'trg_enrolment_capacity';


-- ============================================================
-- PART 4: TESTING THE TRIGGER
-- ============================================================

-- The following test was completed during the practical.
-- The temporary CAP students have already been removed.
-- Uncomment these instructions only if repeating the test.


-- 1. Create 40 temporary test students

-- SET SESSION cte_max_recursion_depth = 1000;

-- INSERT INTO student (matric_no, full_name)
-- WITH RECURSIVE seq(n) AS (
--     SELECT 1
--     UNION ALL
--     SELECT n + 1 FROM seq WHERE n < 40
-- )
-- SELECT
--     CONCAT('CAP', LPAD(n, 4, '0')),
--     CONCAT('Capacity Test ', n)
-- FROM seq;


-- 2. Fill course 3 up to exactly 40 students

-- SET @needed = 40 - (
--     SELECT COUNT(*)
--     FROM enrolment
--     WHERE course_id = 3
-- );

-- PREPARE fill_course FROM
-- 'INSERT INTO enrolment (student_id, course_id)
--  SELECT student_id, 3
--  FROM student
--  WHERE matric_no LIKE ''CAP%''
--  ORDER BY student_id
--  LIMIT ?';

-- EXECUTE fill_course USING @needed;

-- DEALLOCATE PREPARE fill_course;

-- SELECT COUNT(*) AS students_in_course_3
-- FROM enrolment
-- WHERE course_id = 3;


-- 3. Attempt the 41st enrolment
-- Expected: Error 1644 - capacity rejection

-- CALL enroll_student(
--     (SELECT student_id
--      FROM student
--      WHERE matric_no = 'CAP0040'),
--     3
-- );


-- 4. Remove temporary test data

-- SET SQL_SAFE_UPDATES = 0;

-- DELETE FROM enrolment
-- WHERE student_id IN (
--     SELECT student_id
--     FROM student
--     WHERE matric_no LIKE 'CAP%'
-- );

-- DELETE FROM student
-- WHERE matric_no LIKE 'CAP%';

-- SET SQL_SAFE_UPDATES = 1;


-- Verify cleanup
-- SELECT COUNT(*) AS remaining_CAP_students
-- FROM student
-- WHERE matric_no LIKE 'CAP%';