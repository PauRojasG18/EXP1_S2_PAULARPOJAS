VARIABLE b_fecha_proceso VARCHAR2(6);
EXEC :b_fecha_proceso := TO_CHAR(SYSDATE,'MMYYYY');


TRUNCATE TABLE usuario_clave;

DECLARE
  v_id_emp          empleado.id_emp%TYPE;
  v_numrun          empleado.numrun_emp%TYPE;
  v_dvrun           empleado.dvrun_emp%TYPE;
  v_pnombre         empleado.pnombre_emp%TYPE;
  v_appaterno       empleado.appaterno_emp%TYPE;
  v_apmaterno       empleado.apmaterno_emp%TYPE;
  v_sueldo          empleado.sueldo_base%TYPE;
  v_fecha_nac       empleado.fecha_nac%TYPE;
  v_fecha_contrato  empleado.fecha_contrato%TYPE;
  v_id_ec           empleado.id_estado_civil%TYPE;
  v_nombre_empleado usuario_clave.nombre_empleado%TYPE;
  v_estado_nombre   estado_civil.nombre_estado_civil%TYPE;
  v_anios_trab NUMBER;
  v_letra_ec   VARCHAR2(1);
  v_nombre_usuario usuario_clave.nombre_usuario%TYPE;
  v_clave_usuario  usuario_clave.clave_usuario%TYPE;
  v_3letras_nombre VARCHAR2(3);
  v_largo_nombre   NUMBER;
  v_ultimo_dig_sueldo VARCHAR2(1);
  v_tercer_dig_run VARCHAR2(1);
  v_anio_nac_mas2  NUMBER;
  v_ult3_sueldo_menos1 NUMBER;
  v_ult3_sueldo_menos1_txt VARCHAR2(3);
  v_2letras_apellido VARCHAR2(2);
  v_contador NUMBER := 0;
  v_total    NUMBER := 0;
BEGIN
 -- SQL 1: Se obtiene el total de empleados a procesar para validar que el COMMIT se ejecute solo si se recorren todos
  SELECT COUNT(*)
    INTO v_total
    FROM empleado
   WHERE id_emp BETWEEN 100 AND 320;

-- PL/SQL 1: Bucle que recorre cada empleado y permite procesarlos uno por uno
  FOR r IN (
    SELECT id_emp, numrun_emp, dvrun_emp, pnombre_emp, appaterno_emp, apmaterno_emp,
           sueldo_base, fecha_nac, fecha_contrato, id_estado_civil, snombre_emp
      FROM empleado
     WHERE id_emp BETWEEN 100 AND 320
     ORDER BY id_emp
  ) LOOP
    v_contador := v_contador + 1;
    
    v_id_emp         := r.id_emp;
    v_numrun         := r.numrun_emp;
    v_dvrun          := r.dvrun_emp;
    v_pnombre        := r.pnombre_emp;
    v_appaterno      := r.appaterno_emp;
    v_apmaterno      := r.apmaterno_emp;
    v_sueldo         := r.sueldo_base;
    v_fecha_nac      := r.fecha_nac;
    v_fecha_contrato := r.fecha_contrato;
    v_id_ec          := r.id_estado_civil;

    v_nombre_empleado := TRIM(v_pnombre || ' ' || NVL(r.snombre_emp,'') || ' ' || v_appaterno || ' ' || v_apmaterno);

    -- SQL 2: Se obtiene el nombre del estado civil para aplicar reglas de generación de usuario y clave
    SELECT nombre_estado_civil
      INTO v_estado_nombre
      FROM estado_civil
     WHERE id_estado_civil = v_id_ec;

    v_letra_ec := LOWER(SUBSTR(v_estado_nombre, 1, 1));
    v_anios_trab := TRUNC(MONTHS_BETWEEN(SYSDATE, v_fecha_contrato) / 12);
    v_3letras_nombre := LOWER(SUBSTR(v_pnombre, 1, 3));
    v_largo_nombre := LENGTH(v_pnombre);
    v_ultimo_dig_sueldo := SUBSTR(TO_CHAR(TRUNC(v_sueldo)), -1, 1);
    v_nombre_usuario :=
      v_letra_ec ||
      v_3letras_nombre ||
      TO_CHAR(v_largo_nombre) ||
      '*' ||
      v_ultimo_dig_sueldo ||
      v_dvrun ||
      TO_CHAR(v_anios_trab);

    IF v_anios_trab < 10 THEN
      v_nombre_usuario := v_nombre_usuario || 'X';
    END IF;

    v_tercer_dig_run := SUBSTR(TO_CHAR(v_numrun), 3, 1);
    v_anio_nac_mas2  := TO_NUMBER(TO_CHAR(v_fecha_nac, 'YYYY')) + 2;

    v_ult3_sueldo_menos1 := MOD(TRUNC(v_sueldo), 1000) - 1;
    IF v_ult3_sueldo_menos1 < 0 THEN
      v_ult3_sueldo_menos1 := v_ult3_sueldo_menos1 + 1000; -- asegura 3 dígitos
    END IF;
    v_ult3_sueldo_menos1_txt := LPAD(TO_CHAR(v_ult3_sueldo_menos1), 3, '0');

-- PL/SQL 2: Estructura condicional para calcular las dos letras del apellido según estado civil
    IF v_id_ec IN (10, 60) THEN
      v_2letras_apellido := LOWER(SUBSTR(v_appaterno, 1, 2));
    ELSIF v_id_ec IN (20, 30) THEN
      v_2letras_apellido := LOWER(SUBSTR(v_appaterno, 1, 1) || SUBSTR(v_appaterno, -1, 1));
    ELSIF v_id_ec = 40 THEN
      v_2letras_apellido := LOWER(SUBSTR(v_appaterno, -3, 1) || SUBSTR(v_appaterno, -2, 1));
    ELSIF v_id_ec = 50 THEN
      v_2letras_apellido := LOWER(SUBSTR(v_appaterno, -2, 2));
    ELSE
      v_2letras_apellido := LOWER(SUBSTR(v_appaterno, 1, 2));
    END IF;

    v_clave_usuario :=
      v_tercer_dig_run ||
      TO_CHAR(v_anio_nac_mas2) ||
      v_ult3_sueldo_menos1_txt ||
      v_2letras_apellido ||
      TO_CHAR(v_id_emp) ||
      :b_fecha_proceso;


    INSERT INTO usuario_clave
      (id_emp, numrun_emp, dvrun_emp, nombre_empleado, nombre_usuario, clave_usuario)
    VALUES
      (v_id_emp, v_numrun, v_dvrun, v_nombre_empleado, v_nombre_usuario, v_clave_usuario);
  END LOOP;

 
  IF v_contador = v_total THEN
    COMMIT;
  ELSE
    ROLLBACK;
  END IF;
END;
/

SELECT id_emp, numrun_emp, dvrun_emp, nombre_empleado, nombre_usuario, clave_usuario
FROM usuario_clave
ORDER BY id_emp;

