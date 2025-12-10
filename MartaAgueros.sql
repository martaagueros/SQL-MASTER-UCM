-- Creación de la base de datos
CREATE DATABASE IF NOT EXISTS ARTEVIDA;
USE ARTEVIDA;

-- Tabla TIPO_ACTIVIDAD (podriamos no tener esta tabla pero es mucho mas limpio tener una maestra de tipo actividad)
CREATE TABLE if not exists TIPO_ACTIVIDAD (
    ID_TIPO_ACTIVIDAD INT AUTO_INCREMENT PRIMARY KEY,
    TIPO_ACTIVIDAD VARCHAR(50) NOT NULL
);

-- Tabla ACTIVIDAD
CREATE TABLE  if not exists ACTIVIDAD (
    ID_ACTIVIDAD INT AUTO_INCREMENT PRIMARY KEY,
    NOMBRE_ACTIVIDAD VARCHAR(100) NOT NULL,
    ID_TIPO_ACTIVIDAD INT NOT NULL,
    COSTE DECIMAL(10,2),
    FOREIGN KEY (ID_TIPO_ACTIVIDAD) REFERENCES TIPO_ACTIVIDAD(ID_TIPO_ACTIVIDAD)
);

-- Tabla ARTISTA
CREATE TABLE if not exists ARTISTA (
    ID_ARTISTA INT AUTO_INCREMENT PRIMARY KEY,
    NOMBRE VARCHAR(100) NOT NULL,
    BIOGRAFIA TEXT
);

-- Tabla UBICACION
CREATE TABLE if not exists UBICACION (
    ID_UBICACION INT AUTO_INCREMENT PRIMARY KEY,
    NOMBRE_UBICACION VARCHAR(100) NOT NULL,
    DIRECCION VARCHAR(200),
    LOCALIDAD VARCHAR(100),
    AFORO BIGINT,
    PRECIO_ALQUILER DECIMAL(10,2)
);

-- Tabla ASISTENTE
CREATE TABLE if not exists ASISTENTE (
    ID_ASISTENTE INT AUTO_INCREMENT PRIMARY KEY,
    NOMBRE_COMPLETO VARCHAR(150) NOT NULL,
    EMAIL VARCHAR(100) NOT NULL
);

-- ========================
--  TABLAS RELACIONALES
-- ========================

-- Tabla REL_ARTISTA_ACTIVIDAD (N:M)-- varia el cache segun la actividad
CREATE TABLE if not exists REL_ARTISTA_ACTIVIDAD (
    ID_ARTISTA INT NOT NULL,
    ID_ACTIVIDAD INT NOT NULL,
    CACHE_ARTISTA DECIMAL(10,2),
    PRIMARY KEY (ID_ARTISTA, ID_ACTIVIDAD),
    FOREIGN KEY (ID_ARTISTA) REFERENCES ARTISTA(ID_ARTISTA),
    FOREIGN KEY (ID_ACTIVIDAD) REFERENCES ACTIVIDAD(ID_ACTIVIDAD)
);

-- Tabla CARACTERISTICAS_UBICACION -- puede tener carias caracteristicas (cocina,escenario, taquillas, restaurante, baños adaptados)
CREATE TABLE  if not exists CARACTERISTICAS_UBICACION (
    ID_UBICACION INT NOT NULL,
    CARACTERISTICA VARCHAR(50) NOT NULL,
    PRIMARY KEY (ID_UBICACION, CARACTERISTICA),
    FOREIGN KEY (ID_UBICACION) REFERENCES UBICACION(ID_UBICACION)
);

-- Tabla EVENTO
CREATE TABLE if not exists EVENTO (
    ID_EVENTO INT AUTO_INCREMENT PRIMARY KEY,
    NOMBRE_EVENTO VARCHAR(150) NOT NULL,
    ID_UBICACION INT NOT NULL,
    ID_ACTIVIDAD INT NOT NULL,
    FECHA DATE NOT NULL,
    HORA TIME NOT NULL,
    PRECIO_ENTRADA DECIMAL(10,2),
    DESCRIPCION TEXT,
    FOREIGN KEY (ID_UBICACION) REFERENCES UBICACION(ID_UBICACION),
    FOREIGN KEY (ID_ACTIVIDAD) REFERENCES ACTIVIDAD(ID_ACTIVIDAD)
);

-- Tabla REL_TELEFONOS_ASISTENTES (como indica el enunciado un asistente puede tener varios telefonos)
CREATE TABLE if not exists REL_TELEFONOS_ASISTENTES (
    ID_ASISTENTE INT NOT NULL,
    TELEFONO VARCHAR(20) NOT NULL,
    PRIMARY KEY (ID_ASISTENTE, TELEFONO),
    FOREIGN KEY (ID_ASISTENTE) REFERENCES ASISTENTE(ID_ASISTENTE)
);

-- Tabla REL_ASISTENCIA (N:M) (un asistente puede ir a mas de un evento y valora a cada uno individualmente)
CREATE TABLE if not exists REL_ASISTENCIA (
    ID_EVENTO INT NOT NULL,
    ID_ASISTENTE INT NOT NULL,
    VALORACION INT,
    PRIMARY KEY (ID_EVENTO, ID_ASISTENTE),
    FOREIGN KEY (ID_EVENTO) REFERENCES EVENTO(ID_EVENTO),
    FOREIGN KEY (ID_ASISTENTE) REFERENCES ASISTENTE(ID_ASISTENTE)
);
--  ------------------------------------------------------------------------------------
--                                   TRIGGERS
--  ------------------------------------------------------------------------------------

--  ------------------------------------------------------------------------------------
-- a. Trigger para controlar que no se exceda el aforo
-- ------------------------------------------------------------------------------------ç
DELIMITER //

CREATE TRIGGER CHECK_AFORO
BEFORE INSERT ON REL_ASISTENCIA
FOR EACH ROW
BEGIN
    -- Comprobar si el número de asistentes actuales ya alcanzó el aforo
    IF (
        (SELECT COUNT(*) 
         FROM REL_ASISTENCIA 
         WHERE ID_EVENTO = NEW.ID_EVENTO
        ) >= 
        (SELECT u.AFORO
         FROM EVENTO e
         JOIN UBICACION u ON e.ID_UBICACION = u.ID_UBICACION
         WHERE e.ID_EVENTO = NEW.ID_EVENTO)
       ) 
    THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'No se puede añadir más asistentes: aforo completo';
    END IF;
END;
//

DELIMITER ;
--  ------------------------------------------------------------------------------------
-- B. Trigger para actualizar el coste del evento
-- ------------------------------------------------------------
DELIMITER //

-- Actualizar coste de la actividad al insertar un artista
CREATE TRIGGER AFTER_INSERT_REL_ARTISTA_ACTIVIDAD
AFTER INSERT ON REL_ARTISTA_ACTIVIDAD
FOR EACH ROW
BEGIN
    UPDATE ACTIVIDAD
    SET COSTE = COSTE + NEW.CACHE_ARTISTA
    WHERE ID_ACTIVIDAD = NEW.ID_ACTIVIDAD;
END;
//

-- Actualizar coste de la actividad al eliminar un artista
CREATE TRIGGER AFTER_DELETE_REL_ARTISTA_ACTIVIDAD
AFTER DELETE ON REL_ARTISTA_ACTIVIDAD
FOR EACH ROW
BEGIN
    UPDATE ACTIVIDAD
    SET COSTE = COSTE - OLD.CACHE_ARTISTA
    WHERE ID_ACTIVIDAD = OLD.ID_ACTIVIDAD;
END;
//

-- Actualizar coste de la actividad al actualizar el  artista
CREATE TRIGGER TRG_UPDATE_COSTE_ACTIVIDAD
BEFORE UPDATE ON REL_ARTISTA_ACTIVIDAD
FOR EACH ROW
BEGIN
    -- Si cambia el caché dentro de la misma actividad
    IF NEW.CACHE_ARTISTA <> OLD.CACHE_ARTISTA AND NEW.ID_ACTIVIDAD = OLD.ID_ACTIVIDAD THEN
        SET @diferencia = NEW.CACHE_ARTISTA - OLD.CACHE_ARTISTA;
        UPDATE ACTIVIDAD
        SET COSTE = COSTE + @diferencia
        WHERE ID_ACTIVIDAD = NEW.ID_ACTIVIDAD;
    END IF;

    -- Si cambia de actividad
    IF NEW.ID_ACTIVIDAD <> OLD.ID_ACTIVIDAD THEN
        -- Restar coste de la actividad antigua
        UPDATE ACTIVIDAD
        SET COSTE = COSTE - OLD.CACHE_ARTISTA
        WHERE ID_ACTIVIDAD = OLD.ID_ACTIVIDAD;

        -- Sumar coste a la nueva actividad
        UPDATE ACTIVIDAD
        SET COSTE = COSTE + NEW.CACHE_ARTISTA
        WHERE ID_ACTIVIDAD = NEW.ID_ACTIVIDAD;
    END IF;
END;
//

DELIMITER ;


USE ARTEVIDA;
-- ------------------------------------------------------------------------------------------------
--                                    INSERTS
-- ------------------------------------------------------------------------------------------------
-- TIPO_ACTIVIDAD

INSERT INTO TIPO_ACTIVIDAD (TIPO_ACTIVIDAD)
VALUES 
('Concierto'),
('Exposición'),
('Obra de teatro'),
('Conferencia');

-- ACTIVIDAD

INSERT INTO ACTIVIDAD (NOMBRE_ACTIVIDAD, ID_TIPO_ACTIVIDAD, COSTE)
VALUES
('Concierto de música clásica', 1, 2000.00),
('Concierto de rock', 1, 3000.00),
('Exposición de arte contemporaneo', 2, 800.00),
('Representación teatral los incomprendidos', 3, 3000.00),
('Conferencia sobre el cambio climatico', 4, 30000.00),
('Concierto tributo a Queen', 1, 4500.00),
('Festival de Jazz', 1, 6000.00),
('Exposición de Picasso', 2, 5000.00),
('Representación teatral La casa de Bernarda Alba', 3, 3500.00),
('Conferencia sobre la inversión en criptomonedas', 4, 1200.00);

INSERT INTO UBICACION (NOMBRE_UBICACION, DIRECCION, LOCALIDAD, AFORO, PRECIO_ALQUILER)
VALUES
('Teatro Real', 'Plaza de Isabel II, s/n', 'Madrid', 1746, 12000.00),
('Sala Riviera', 'Paseo Bajo de la Virgen del Puerto, s/n', 'Madrid', 2500, 6000.00),
('Museo Reina Sofía', 'Calle de Santa Isabel, 52', 'Madrid', 3000, 8000.00),
('Teatro Lope de Vega', 'Calle Gran Vía, 57', 'Madrid', 1450, 7500.00),
('Auditorio Nacional de Música', 'Calle del Príncipe de Vergara, 146', 'Madrid', 2324, 10000.00),
('Estadio Olímpico Lluís Companys', 'Passeig Olímpic, 15', 'Barcelona', 55000, 30000.00),
('Museo Picasso', 'Carrer Montcada, 15-23', 'Barcelona', 1200, 7000.00),
('Teatro María Guerrero', 'Calle de Tamayo y Baus, 4', 'Madrid', 700, 5000.00),
('Centro de Convenciones de Valencia', 'Av. Cortes Valencianas, 60', 'Valencia', 3000, 9000.00),
('Palacio de Congresos de Sevilla', 'Av. Alcalde Luis Uruñuela, 1', 'Sevilla', 3500, 9500.00);

INSERT INTO REL_ARTISTA_ACTIVIDAD (ID_ARTISTA, ID_ACTIVIDAD, CACHE_ARTISTA)
VALUES
(1, 1, 2000.00),
(2, 2, 3000.00),
(3, 3, 800.00),
(4, 4, 3000.00),
(5, 5, 30000.00),
(2, 6, 4500.00),
(1, 7, 2500.00),
(3, 8, 5000.00),
(4, 9, 3500.00),
(5, 10, 1200.00),
(6, 1, 1500.00),
(7, 7, 2000.00),
(8, 9, 1800.00),
(9, 3, 2200.00),
(10, 6, 4000.00);

INSERT INTO EVENTO (NOMBRE_EVENTO, ID_UBICACION, ID_ACTIVIDAD, FECHA, HORA, PRECIO_ENTRADA, DESCRIPCION)
VALUES
('I Festival de Música Clásica de Madrid', 1, 1, '2025-03-15', '20:00:00', 45.00, 'Una velada con las mejores piezas del repertorio clásico europeo.'),
('Noche de Rock en La Riviera', 2, 2, '2025-04-10', '22:00:00', 35.00, 'Concierto de las mejores bandas emergentes de rock nacional.'),
('Arte Contemporáneo en el Reina Sofía', 3, 3, '2025-05-20', '10:00:00', 15.00, 'Exposición de los artistas contemporáneos más influyentes del siglo XXI.'),
('Los Incomprendidos - Obra de Teatro', 4, 4, '2025-06-05', '19:30:00', 25.00, 'Representación teatral sobre las relaciones humanas en la era moderna.'),
('Foro Global del Clima 2025', 10, 5, '2025-07-12', '09:00:00', 50.00, 'Expertos internacionales debaten sobre los retos del cambio climático.'),
('Tributo a Queen en el Estadio Olímpico', 6, 6, '2025-08-22', '21:30:00', 60.00, 'El mejor tributo europeo a Queen con una puesta en escena espectacular.'),
('Festival Internacional de Jazz de Barcelona', 6, 7, '2025-09-15', '20:30:00', 55.00, 'Músicos de renombre mundial celebran el mejor jazz en vivo.'),
('Exposición Picasso Infinito', 7, 8, '2025-10-01', '11:00:00', 20.00, 'Recorrido por la evolución artística de Pablo Picasso.'),
('La Casa de Bernarda Alba', 8, 9, '2025-11-09', '19:00:00', 30.00, 'Una de las obras más representativas de García Lorca.'),
('Criptomonedas y Futuro Financiero', 9, 10, '2025-12-03', '18:00:00', 40.00, 'Conferencia sobre tendencias y riesgos en la inversión digital.');


INSERT INTO ASISTENTE (ID_ASISTENTE, NOMBRE_COMPLETO, EMAIL)
VALUES
(1, 'Laura Fernández García', 'laura.fernandez@example.com'),
(2, 'Carlos Martínez Pérez', 'carlos.martinez@example.com'),
(3, 'María López Ruiz', 'maria.lopez@example.com'),
(4, 'Javier Gómez Ortega', 'javier.gomez@example.com'),
(5, 'Ana Torres Delgado', 'ana.torres@example.com'),
(6, 'Sergio Navarro Gil', 'sergio.navarro@example.com'),
(7, 'Patricia Morales Soto', 'patricia.morales@example.com'),
(8, 'Luis Herrera Díaz', 'luis.herrera@example.com'),
(9, 'Elena Ramos Pardo', 'elena.ramos@example.com'),
(10, 'Raúl Jiménez Alba', 'raul.jimenez@example.com'),
(11, 'Beatriz Sánchez León', 'beatriz.sanchez@example.com'),
(12, 'Iván Castillo Romero', 'ivan.castillo@example.com'),
(13, 'Nuria Delgado Peña', 'nuria.delgado@example.com'),
(14, 'David Molina Castro', 'david.molina@example.com'),
(15, 'Marta Cano Serrano', 'marta.cano@example.com'),
(16, 'Pablo Iglesias Núñez', 'pablo.iglesias@example.com'),
(17, 'Lucía Prieto Ramos', 'lucia.prieto@example.com'),
(18, 'Óscar Vázquez Rubio', 'oscar.vazquez@example.com'),
(19, 'Sofía Rivas Ortega', 'sofia.rivas@example.com'),
(20, 'Andrés Blanco Medina', 'andres.blanco@example.com');


INSERT INTO REL_TELEFONOS_ASISTENTES (ID_ASISTENTE, TELEFONO)
VALUES

(1, '600123456'),
(2, '600234567'),
(3, '600345678'),
(4, '600456789'),
(5, '600567890'),
(6, '600678901'),
(7, '600789012'),
(8, '600890123'),
(9, '600901234'),
(10, '600012345'),
(11, '601123456'),
(11, '691223456'),
(12, '601234567'),
(13, '601345678'),
(14, '601456789'),
(15, '601567890'),
(16, '601678901'),
(17, '601789012');


-- las valoraciones son del 1-5 y las he planteado de tal manera que luego podamos hacer alguna consulta interesante con ellas
INSERT INTO REL_ASISTENCIA (ID_EVENTO, ID_ASISTENTE, VALORACION)
VALUES
(1, 1, 5),
(1, 3, 5),
(1, 5, 5),
(1, 8, 5),
(1, 12, 5),
(2, 2, 3),
(2, 4, 4),
(2, 6, 3),
(2, 9, 4),
(2, 15, 3),
(3, 7, 3),
(3, 10, 4),
(3, 13, 3),
(3, 17, 4),
(4, 11, 3),
(4, 14, 2),
(4, 18, 4),
(4, 19, 3),
(5, 1, 4),
(5, 3, 3),
(5, 5, 3),
(5, 20, 4),
(6, 2, 5),
(6, 6, 5),
(6, 8, 5),
(6, 16, 5),
(7, 4, 4),
(7, 7, 3),
(7, 9, 4),
(7, 13, 3),
(7, 18, 4),
(8, 10, 3),
(8, 11, 4),
(8, 12, 3),
(8, 19, 4),
(9, 14, 3),
(9, 15, 4),
(9, 17, 3),
(9, 20, 4),
(10, 1, 3);

-- Caracteristicas propias de cada ubicación
INSERT INTO CARACTERISTICAS_UBICACION (ID_UBICACION, CARACTERISTICA)
VALUES
(1, 'Parking propio'),
(1, 'Accesible para personas con movilidad reducida'),
(1, 'Climatización completa'),
(2, 'Iluminación profesional'),
(2, 'Zona de restauración'),
(2, 'Parking cercano'),
(3, 'sala de exposición capacidad > 500'),
(3, 'Seguridad 24h'),
(4, 'Zona de restauración'),
(4, 'Butacas ergonómicas'),
(5, 'Equipamiento audiovisual'),
(5, 'Espacio para conferencias'),
(6, 'Capacidad alta'),
(6, 'Escenario principal al aire libre'),
(7, 'Colección permanente de arte moderno'),
(8, 'Escenario clásico'),
(8, 'Excelente iluminación teatral'),
(9, 'Salas con tecnología multimedia'),
(10, 'Espacio coworking y streaming habilitado'),
(10, 'Zona de prensa');

-- ------------------------------------------------------------------------------------------------
--                    CONSULTAS
-- ------------------------------------------------------------------------------------------------
-- ----------------------------------------------------------------------------------
-- 1. VALORACION MEDIA DE CADA EVENTO ORDENADO POR LA MEDIA DE MAS A MENOS
-- ----------------------------------------------------------------------------------
SELECT e.NOMBRE_EVENTO, ROUND(AVG(r.VALORACION),2) AS VALORACION_MEDIA
FROM EVENTO e
JOIN REL_ASISTENCIA r ON e.ID_EVENTO = r.ID_EVENTO
GROUP BY e.NOMBRE_EVENTO
ORDER BY VALORACION_MEDIA DESC;
-- -------------------------------------------------------------------------------
-- 2. MOSTRAR AQUELLOS ASISTENTES QUE HAN IDO A MAS DE UN EVENTO 
-- ------------------------------------------------------------------------------
SELECT a.NOMBRE_COMPLETO, COUNT(r.ID_EVENTO) AS EVENTOS_ASISTIDOS
FROM ASISTENTE a
JOIN REL_ASISTENCIA r ON a.ID_ASISTENTE = r.ID_ASISTENTE
GROUP BY a.NOMBRE_COMPLETO
HAVING COUNT(r.ID_EVENTO) > 1;
-- -------------------------------------------------------------------------------
-- 3.AFORO DISPONIBLE 
-- -------------------------------------------------------------------------------
SELECT 
    e.NOMBRE_EVENTO, 
    u.NOMBRE_UBICACION,
    u.AFORO,
    COUNT(r.ID_ASISTENTE) AS NUM_ASISTENTES_ACTUAL,
    (u.AFORO - COUNT(r.ID_ASISTENTE)) AS DISPONIBILIDAD
FROM EVENTO e
JOIN UBICACION u ON e.ID_UBICACION = u.ID_UBICACION
LEFT JOIN REL_ASISTENCIA r ON e.ID_EVENTO = r.ID_EVENTO
GROUP BY e.ID_EVENTO, u.ID_UBICACION;

-- ----------------------------
-- 4. CALCULAR EL BENEFICIO DE CADA EVENTO
-- -- BENEFICIO (O PERDIDA) HASTA EL MOMENTO SI SE LLENA UN 50% UN 75% O TODO VENDIDO.
-- ----------------------------
SELECT 
    e.NOMBRE_EVENTO,
    u.NOMBRE_UBICACION,
    COUNT(DISTINCT ra.ID_ASISTENTE) AS ASISTENTES_ACTUALES,
    u.AFORO,
    e.PRECIO_ENTRADA,
    u.PRECIO_ALQUILER AS COSTE_UBICACION,
    SUM(rac.CACHE_ARTISTA) AS COSTE_ARTISTAS,
    -- Beneficio actual
    ((COUNT(DISTINCT ra.ID_ASISTENTE) * e.PRECIO_ENTRADA) - (u.PRECIO_ALQUILER + SUM(rac.CACHE_ARTISTA))) AS BENEFICIO_ACTUAL,
      -- Beneficio si se vende el 50% del aforo
    (((u.AFORO * 0.5) * e.PRECIO_ENTRADA)- (u.PRECIO_ALQUILER + SUM(rac.CACHE_ARTISTA))) AS BENEFICIO_50,
    -- Beneficio si se vende el 75% del aforo
    (((u.AFORO * 0.75) * e.PRECIO_ENTRADA) - (u.PRECIO_ALQUILER + SUM(rac.CACHE_ARTISTA))) AS BENEFICIO_75,
   -- Beneficio si se llena el aforo
    ((u.AFORO * e.PRECIO_ENTRADA) - (u.PRECIO_ALQUILER + SUM(rac.CACHE_ARTISTA))) AS BENEFICIO_MAXIMO
FROM EVENTO e
JOIN UBICACION u ON e.ID_UBICACION = u.ID_UBICACION
JOIN ACTIVIDAD a ON e.ID_ACTIVIDAD = a.ID_ACTIVIDAD
JOIN REL_ARTISTA_ACTIVIDAD rac ON a.ID_ACTIVIDAD = rac.ID_ACTIVIDAD
LEFT JOIN REL_ASISTENCIA ra ON e.ID_EVENTO = ra.ID_EVENTO
GROUP BY e.ID_EVENTO, e.NOMBRE_EVENTO, u.NOMBRE_UBICACION, u.AFORO, e.PRECIO_ENTRADA, u.PRECIO_ALQUILER
ORDER BY BENEFICIO_ACTUAL DESC;


-- ----------------------------
-- 5. Artistas que mas eventos realizan ordenados por numero de eventos descendente
-- ----------------------------

SELECT 
    ar.NOMBRE AS ARTISTA,
    COUNT(DISTINCT e.ID_EVENTO) AS NUM_EVENTOS
FROM ARTISTA ar
JOIN REL_ARTISTA_ACTIVIDAD ra ON ar.ID_ARTISTA = ra.ID_ARTISTA
JOIN ACTIVIDAD a ON ra.ID_ACTIVIDAD = a.ID_ACTIVIDAD
JOIN EVENTO e ON a.ID_ACTIVIDAD = e.ID_ACTIVIDAD
GROUP BY ar.NOMBRE
ORDER BY NUM_EVENTOS DESC;


-- ----------------------------
-- 6. actividades que tengan mas de un artista asociado y el coste total 
-- ----------------------------

SELECT 
    a.NOMBRE_ACTIVIDAD,
    COUNT(rac.ID_ARTISTA) AS NUM_ARTISTAS,
    a.COSTE AS COSTE_TOTAL
FROM ACTIVIDAD a
JOIN REL_ARTISTA_ACTIVIDAD rac ON a.ID_ACTIVIDAD = rac.ID_ACTIVIDAD
GROUP BY a.ID_ACTIVIDAD, a.NOMBRE_ACTIVIDAD, a.COSTE
HAVING NUM_ARTISTAS > 1
ORDER BY NUM_ARTISTAS DESC, COSTE_TOTAL DESC;

-- ----------------------------
-- 7. Artistas con mas facturacion
-- ----------------------------

SELECT 
    a.NOMBRE AS ARTISTA,
    SUM(rac.CACHE_ARTISTA) AS FACTURACION_TOTAL
FROM ARTISTA a
JOIN REL_ARTISTA_ACTIVIDAD rac ON a.ID_ARTISTA = rac.ID_ARTISTA
JOIN EVENTO e ON rac.ID_ACTIVIDAD = e.ID_ACTIVIDAD
GROUP BY a.NOMBRE
ORDER BY FACTURACION_TOTAL DESC
LIMIT 5;

-- ------------------------------------
-- 8. Clasificacion de los eventos en mañana, Tarde y noche
-- ------------------------------------

SELECT 
    e.NOMBRE_EVENTO,
    e.FECHA,
    e.HORA,
    u.NOMBRE_UBICACION,
    a.NOMBRE_ACTIVIDAD,
    CASE 
        WHEN e.HORA BETWEEN '06:00:00' AND '12:00:00' THEN 'Mañana'
        WHEN e.HORA BETWEEN '12:01:00' AND '19:59:59' THEN 'Tarde'
        ELSE 'Noche'
    END AS FRANJA_HORARIA
FROM EVENTO e
JOIN UBICACION u ON e.ID_UBICACION = u.ID_UBICACION
JOIN ACTIVIDAD a ON e.ID_ACTIVIDAD = a.ID_ACTIVIDAD
ORDER BY FRANJA_HORARIA, e.FECHA, e.HORA;

-- ------------------------------------
-- 9. Caracteristicas mas comunes de las ubicaciones
-- ------------------------------------

SELECT 
    u.NOMBRE_UBICACION,
    c.CARACTERISTICA,
    COUNT(e.ID_EVENTO) AS NUM_EVENTOS
FROM UBICACION u
JOIN CARACTERISTICAS_UBICACION c ON u.ID_UBICACION = c.ID_UBICACION
LEFT JOIN EVENTO e ON u.ID_UBICACION = e.ID_UBICACION
GROUP BY u.NOMBRE_UBICACION, c.CARACTERISTICA
ORDER BY NUM_EVENTOS DESC, u.NOMBRE_UBICACION;


-- -----------------------------------------------------------
-- 10. Asistentes sin telefono registrado ,se muestra su email para su contacto.
-- --------------------------------------------------------------

SELECT 
    a.NOMBRE_COMPLETO,
    a.EMAIL
FROM ASISTENTE a
LEFT JOIN REL_TELEFONOS_ASISTENTES t ON a.ID_ASISTENTE = t.ID_ASISTENTE
WHERE t.TELEFONO IS NULL
ORDER BY a.NOMBRE_COMPLETO;

-- ---------------------------------------------------------------
-- 11. Ubicaciones en Barcelona con aforo suprior a 5000
-- -------------------------------------------------------------

SELECT 
    ID_UBICACION,
    NOMBRE_UBICACION,
    DIRECCION,
    LOCALIDAD,
    AFORO,
    PRECIO_ALQUILER
FROM UBICACION
WHERE LOCALIDAD = 'Barcelona'
and AFORO > 5000
ORDER BY NOMBRE_UBICACION;

-- ----------------------------------------------------------------------
--                               VISTAS-
-- ----------------------------------------------------------------------
-- 1.  resumen de eventos con los datos mas importantes

CREATE OR REPLACE VIEW V_EVENTO_RESUMEN AS
SELECT 
    e.ID_EVENTO,
    e.NOMBRE_EVENTO,
    e.FECHA,
    e.HORA,
    u.NOMBRE_UBICACION,
    a.NOMBRE_ACTIVIDAD,
    t.TIPO_ACTIVIDAD,
    u.AFORO,
    COUNT(ra.ID_ASISTENTE) AS NUM_ASISTENTES,
    e.PRECIO_ENTRADA,
    a.COSTE + u.PRECIO_ALQUILER AS COSTE_TOTAL,
    (COUNT(ra.ID_ASISTENTE) * e.PRECIO_ENTRADA - (a.COSTE + u.PRECIO_ALQUILER)) AS BENEFICIO_ACTUAL,
    COUNT(DISTINCT rac.ID_ARTISTA) AS NUM_ARTISTAS,
    ROUND(AVG(ra.VALORACION),2) AS VALORACION_MEDIA
FROM EVENTO e
JOIN UBICACION u ON e.ID_UBICACION = u.ID_UBICACION
JOIN ACTIVIDAD a ON e.ID_ACTIVIDAD = a.ID_ACTIVIDAD
JOIN TIPO_ACTIVIDAD t ON a.ID_TIPO_ACTIVIDAD = t.ID_TIPO_ACTIVIDAD
LEFT JOIN REL_ASISTENCIA ra ON e.ID_EVENTO = ra.ID_EVENTO
LEFT JOIN REL_ARTISTA_ACTIVIDAD rac ON a.ID_ACTIVIDAD = rac.ID_ACTIVIDAD
GROUP BY 
    e.ID_EVENTO, e.NOMBRE_EVENTO, e.FECHA, e.HORA, u.NOMBRE_UBICACION,
    a.NOMBRE_ACTIVIDAD, t.TIPO_ACTIVIDAD, u.AFORO, e.PRECIO_ENTRADA, a.COSTE, u.PRECIO_ALQUILER
ORDER BY e.FECHA, e.HORA;


-- 2. Vista que proporciona los beneficios de los eventos 

CREATE OR REPLACE VIEW V_BENEFICIOS_EVENTOS_ESCENARIOS AS
SELECT 
    e.NOMBRE_EVENTO,
    u.NOMBRE_UBICACION,
    COUNT(DISTINCT ra.ID_ASISTENTE) AS ASISTENTES_ACTUALES,
    u.AFORO,
    e.PRECIO_ENTRADA,
    u.PRECIO_ALQUILER AS COSTE_UBICACION,
    SUM(rac.CACHE_ARTISTA) AS COSTE_ARTISTAS,
    -- Beneficio actual
    ((COUNT(DISTINCT ra.ID_ASISTENTE) * e.PRECIO_ENTRADA) - (u.PRECIO_ALQUILER + SUM(rac.CACHE_ARTISTA))) AS BENEFICIO_ACTUAL,
      -- Beneficio si se vende el 50% del aforo
    (((u.AFORO * 0.5) * e.PRECIO_ENTRADA)- (u.PRECIO_ALQUILER + SUM(rac.CACHE_ARTISTA))) AS BENEFICIO_50,
    -- Beneficio si se vende el 75% del aforo
    (((u.AFORO * 0.75) * e.PRECIO_ENTRADA) - (u.PRECIO_ALQUILER + SUM(rac.CACHE_ARTISTA))) AS BENEFICIO_75,
   -- Beneficio si se llena el aforo
    ((u.AFORO * e.PRECIO_ENTRADA) - (u.PRECIO_ALQUILER + SUM(rac.CACHE_ARTISTA))) AS BENEFICIO_MAXIMO
FROM EVENTO e
JOIN UBICACION u ON e.ID_UBICACION = u.ID_UBICACION
JOIN ACTIVIDAD a ON e.ID_ACTIVIDAD = a.ID_ACTIVIDAD
JOIN REL_ARTISTA_ACTIVIDAD rac ON a.ID_ACTIVIDAD = rac.ID_ACTIVIDAD
LEFT JOIN REL_ASISTENCIA ra ON e.ID_EVENTO = ra.ID_EVENTO
GROUP BY e.ID_EVENTO, e.NOMBRE_EVENTO, u.NOMBRE_UBICACION, u.AFORO, e.PRECIO_ENTRADA, u.PRECIO_ALQUILER
ORDER BY BENEFICIO_ACTUAL DESC;

SELECT * 
FROM artevida.v_evento_resumen;
SELECT *
FROM artevida.v_beneficios_eventos_escenarios;

-- ----------------------------------------------------------------------
-- COMPROBACIONES TRIGGERS
-- ----------------------------------------------------------------------
-- 1. COMPROBACION TRIGGER AFORO

INSERT INTO TIPO_ACTIVIDAD (ID_TIPO_ACTIVIDAD, TIPO_ACTIVIDAD)
VALUES (10, 'Cena Privada');

INSERT INTO ACTIVIDAD (ID_ACTIVIDAD, NOMBRE_ACTIVIDAD, ID_TIPO_ACTIVIDAD, COSTE)
VALUES (100, 'Cena con showcooking', 10, 500.00);

INSERT INTO UBICACION (ID_UBICACION, NOMBRE_UBICACION, DIRECCION, LOCALIDAD, AFORO, PRECIO_ALQUILER)
VALUES (100, 'Restaurante Privado', 'Calle Gourmet 10', 'Madrid', 4, 1000.00);

INSERT INTO CARACTERISTICAS_UBICACION (ID_UBICACION, CARACTERISTICA)
VALUES 
(100, 'Exclusiva'),
(100, 'Cocina en vivo');

INSERT INTO ARTISTA (ID_ARTISTA, NOMBRE, BIOGRAFIA)
VALUES (100, 'Ferran Adrià', 'Chef español de renombre internacional, pionero en la cocina molecular.');

INSERT INTO EVENTO (ID_EVENTO, NOMBRE_EVENTO, ID_UBICACION, ID_ACTIVIDAD, FECHA, HORA, PRECIO_ENTRADA, DESCRIPCION)
VALUES (100, 'Cena privada con Ferran Adrià', 100, 100, '2025-11-10', '20:00:00', 250.00, 'Cena exclusiva con showcooking del chef Ferran Adrià.');

INSERT INTO ASISTENTE ( NOMBRE_COMPLETO, EMAIL)
VALUES 
(1000,'Ana López', 'ana@example.com'),
(1001, 'Luis García', 'luis@example.com'),
(1002, 'María Pérez', 'maria@example.com'),
(1003, 'Javier Martínez', 'javier@example.com');


INSERT INTO REL_ASISTENCIA (ID_EVENTO, ID_ASISTENTE, VALORACION)
VALUES 
(100, 1000, 5),
(100, 1001, 4),
(100, 1002, 5),
(100, 1003, 4);

INSERT INTO ASISTENTE (ID_ASISTENTE, NOMBRE_COMPLETO, EMAIL)
VALUES (1004, 'Sofía Hernández', 'sofia@example.com');

-- ESTE FALLA PORQUE EL EVENTO ESTA COMPLETO .. OK
INSERT INTO REL_ASISTENCIA (ID_EVENTO, ID_ASISTENTE, VALORACION)
VALUES (100, 1004, 5);



-- 2. COMPROBACION TRIGGER  COSTE ACTIVIDAD

-- Comprobar las actividades y sus IDs
SELECT ID_ACTIVIDAD, NOMBRE_ACTIVIDAD, ID_TIPO_ACTIVIDAD, COSTE
FROM ACTIVIDAD
WHERE NOMBRE_ACTIVIDAD LIKE '%Festival de Jazz%'; -- AQUI CUESTA 6000

INSERT INTO ARTISTA (ID_ARTISTA, NOMBRE, BIOGRAFIA)
VALUES (14, 'Ricky jazzy', 'Reconocido musico de jazz.');

INSERT INTO REL_ARTISTA_ACTIVIDAD (ID_ARTISTA, ID_ACTIVIDAD, CACHE_ARTISTA)
VALUES (14, 7, 202.00);

SELECT ID_ACTIVIDAD, NOMBRE_ACTIVIDAD, ID_TIPO_ACTIVIDAD, COSTE
FROM ACTIVIDAD
WHERE NOMBRE_ACTIVIDAD LIKE '%Festival de Jazz%'; -- AQUI CUESTA 6202

delete from REL_ARTISTA_ACTIVIDAD 
where id_artista =14 and id_actividad =7;

SELECT ID_ACTIVIDAD, NOMBRE_ACTIVIDAD, ID_TIPO_ACTIVIDAD, COSTE
FROM ACTIVIDAD
WHERE NOMBRE_ACTIVIDAD LIKE '%Festival de Jazz%'; -- AQUI CUESTA 6000

select*
from  REL_ARTISTA_ACTIVIDAD 
where id_actividad=7;

update REL_ARTISTA_ACTIVIDAD
set cache_artista =1000
where id_actividad=7 and id_artista =7;

SELECT ID_ACTIVIDAD, NOMBRE_ACTIVIDAD, ID_TIPO_ACTIVIDAD, COSTE
FROM ACTIVIDAD
WHERE NOMBRE_ACTIVIDAD LIKE '%Festival de Jazz%'; -- AQUI CUESTA 5000

