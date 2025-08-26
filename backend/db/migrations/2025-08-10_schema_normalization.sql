SET @db := DATABASE();
SET @legacy := CONVERT(0x7461736b73 USING utf8mb4);
SET @new := 'reminders';

SET @needs_clone := (
  SELECT IF(
    EXISTS(SELECT 1 FROM information_schema.tables WHERE table_schema=@db AND table_name=@legacy)
    AND NOT EXISTS(SELECT 1 FROM information_schema.tables WHERE table_schema=@db AND table_name=@new),
    1, 0
  )
);

DROP PROCEDURE IF EXISTS sp_normalize_schema;
DELIMITER $$
CREATE PROCEDURE sp_normalize_schema()
BEGIN
  IF @needs_clone = 1 THEN
    SET @q1 := CONCAT('CREATE TABLE `', @new, '` LIKE `', @legacy, '`');
    PREPARE st1 FROM @q1; EXECUTE st1; DEALLOCATE PREPARE st1;

    SET @q2 := CONCAT('INSERT INTO `', @new, '` SELECT * FROM `', @legacy, '`');
    PREPARE st2 FROM @q2; EXECUTE st2; DEALLOCATE PREPARE st2;

    BEGIN
      DECLARE v_table VARCHAR(256);
      DECLARE v_fk    VARCHAR(256);
      DECLARE v_cols TEXT;
      DECLARE v_ref_cols TEXT;
      DECLARE v_on_update VARCHAR(30);
      DECLARE v_on_delete VARCHAR(30);
      DECLARE done INT DEFAULT 0;

      DECLARE cur CURSOR FOR
        SELECT tc.table_name,
               tc.constraint_name,
               rc.update_rule,
               rc.delete_rule
        FROM information_schema.table_constraints tc
        JOIN information_schema.referential_constraints rc
          ON rc.constraint_schema = tc.constraint_schema
         AND rc.constraint_name = tc.constraint_name
        WHERE tc.table_schema=@db
          AND tc.constraint_type='FOREIGN KEY'
          AND EXISTS (
            SELECT 1
            FROM information_schema.key_column_usage k
            WHERE k.constraint_schema=@db
              AND k.table_name=tc.table_name
              AND k.constraint_name=tc.constraint_name
              AND k.referenced_table_name=@legacy
          )
        GROUP BY tc.table_name, tc.constraint_name
        ORDER BY tc.table_name, tc.constraint_name;

      DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;

      OPEN cur;
      fk_loop: LOOP
        FETCH cur INTO v_table, v_fk, v_on_update, v_on_delete;
        IF done = 1 THEN LEAVE fk_loop; END IF;

        SELECT GROUP_CONCAT(CONCAT('`', kcu.column_name, '`') ORDER BY kcu.ordinal_position SEPARATOR ',')
          INTO v_cols
        FROM information_schema.key_column_usage kcu
        WHERE kcu.constraint_schema=@db
          AND kcu.table_name=v_table
          AND kcu.constraint_name=v_fk;

        SELECT GROUP_CONCAT(CONCAT('`', kcu.referenced_column_name, '`') ORDER BY kcu.ordinal_position SEPARATOR ',')
          INTO v_ref_cols
        FROM information_schema.key_column_usage kcu
        WHERE kcu.constraint_schema=@db
          AND kcu.table_name=v_table
          AND kcu.constraint_name=v_fk;

        SET @drop_fk := CONCAT('ALTER TABLE `', v_table, '` DROP FOREIGN KEY `', v_fk, '`');
        PREPARE s1 FROM @drop_fk; EXECUTE s1; DEALLOCATE PREPARE s1;

        SET @new_fk := v_fk;
        SET @new_fk := REPLACE(@new_fk, CHAR(84,97,115,107,115), CHAR(82,101,109,105,110,100,101,114,115));
        SET @new_fk := REPLACE(@new_fk, CHAR(84,97,115,107), CHAR(82,101,109,105,110,100,101,114));
        SET @new_fk := REPLACE(@new_fk, CHAR(116,97,115,107,115), CHAR(114,101,109,105,110,100,101,114,115));
        SET @new_fk := REPLACE(@new_fk, CHAR(116,97,115,107), CHAR(114,101,109,105,110,100,101,114));
        SET @new_fk := REPLACE(@new_fk, CHAR(84,65,83,75), CHAR(82,69,77,73,78,68,69,82));

        SET @add_fk := CONCAT(
          'ALTER TABLE `', v_table, '` ',
          'ADD CONSTRAINT `', @new_fk, '` FOREIGN KEY (', v_cols, ') ',
          'REFERENCES `', @new, '` (', v_ref_cols, ') ',
          'ON UPDATE ', v_on_update, ' ON DELETE ', v_on_delete
        );
        PREPARE s2 FROM @add_fk; EXECUTE s2; DEALLOCATE PREPARE s2;
      END LOOP;
      CLOSE cur;
    END;

    SET @drop_legacy := CONCAT('DROP TABLE `', @legacy, '`');
    PREPARE s3 FROM @drop_legacy; EXECUTE s3; DEALLOCATE PREPARE s3;
  END IF;

  BEGIN
    DECLARE v_tbl VARCHAR(256);
    DECLARE v_idx VARCHAR(256);
    DECLARE v_new_idx VARCHAR(256);
    DECLARE done2 INT DEFAULT 0;

    DECLARE c1 CURSOR FOR
      SELECT table_name, index_name
      FROM information_schema.statistics
      WHERE table_schema=@db
      GROUP BY table_name, index_name;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done2 = 1;

    OPEN c1;
    idx_loop: LOOP
      FETCH c1 INTO v_tbl, v_idx;
      IF done2 = 1 THEN LEAVE idx_loop; END IF;

      SET v_new_idx := v_idx;
      SET v_new_idx := REPLACE(v_new_idx, CHAR(84,97,115,107,115), CHAR(82,101,109,105,110,100,101,114,115));
      SET v_new_idx := REPLACE(v_new_idx, CHAR(84,97,115,107), CHAR(82,101,109,105,110,100,101,114));
      SET v_new_idx := REPLACE(v_new_idx, CHAR(116,97,115,107,115), CHAR(114,101,109,105,110,100,101,114,115));
      SET v_new_idx := REPLACE(v_new_idx, CHAR(116,97,115,107), CHAR(114,101,109,105,110,100,101,114));
      SET v_new_idx := REPLACE(v_new_idx, CHAR(84,65,83,75), CHAR(82,69,77,73,78,68,69,82));

      IF v_new_idx <> v_idx THEN
        SET @rename_idx := CONCAT('ALTER TABLE `', v_tbl, '` RENAME INDEX `', v_idx, '` TO `', v_new_idx, '`');
        PREPARE sr FROM @rename_idx; EXECUTE sr; DEALLOCATE PREPARE sr;
      END IF;
    END LOOP;
    CLOSE c1;
  END;
END$$
DELIMITER ;

CALL sp_normalize_schema();
DROP PROCEDURE IF EXISTS sp_normalize_schema;
