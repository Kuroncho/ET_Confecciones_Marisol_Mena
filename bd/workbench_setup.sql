-- =============================================================================
-- SCRIPT DE BASE DE DATOS PARA MYSQL WORKBENCH
-- Proyecto: La Caserita de las Camisetas
-- Carrera: Analista Programador (1er Semestre) - Desarrollo de Objetos
-- =============================================================================
-- Instrucciones para MySQL Workbench:
-- 1. Abre MySQL Workbench y conéctate a tu servidor local (Local instance MySQL80 / root).
-- 2. Ve al menú: File -> Open SQL Script... y selecciona este archivo.
-- 3. Presiona el botón del rayo (Execute) o presiona Ctrl + Shift + Enter.
-- 4. En el panel izquierdo "Navigator -> Schemas", haz clic derecho y "Refresh All".
--    ¡Verás la base de datos 'lacasetita' con todas sus tablas y datos cargados!
-- =============================================================================

-- 1. CREACIÓN Y SELECCIÓN DE LA BASE DE DATOS
CREATE DATABASE IF NOT EXISTS `lacasetita`
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE `lacasetita`;

-- 2. TABLA DE PRENDAS (Catálogo e Inventario)
-- Modela las 3 subclases de Prenda (Térmica, Estándar y Ropa Interior) en una sola tabla relacional.
CREATE TABLE IF NOT EXISTS `prendas` (
    `codigo` VARCHAR(20) NOT NULL,
    `tipo` VARCHAR(20) NOT NULL,
    `nombre` VARCHAR(100) NOT NULL,
    `talla` VARCHAR(5) NOT NULL,
    `precio_base` INT NOT NULL,
    `stock` INT NOT NULL,
    `tipo_cuello` VARCHAR(20) NULL,
    `nivel_termico` VARCHAR(20) NULL,
    `tipo_manga` VARCHAR(20) NULL,
    `tipo_elastico` VARCHAR(20) NULL,
    `ajuste` VARCHAR(20) NULL,
    PRIMARY KEY (`codigo`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. TABLA DE CLIENTES
CREATE TABLE IF NOT EXISTS `clientes` (
    `rut` VARCHAR(12) NOT NULL,
    `nombre` VARCHAR(100) NOT NULL,
    `telefono` VARCHAR(20) NOT NULL,
    `correo` VARCHAR(120) NOT NULL,
    PRIMARY KEY (`rut`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. TABLA DE USUARIOS (Empleados: Administrador y Vendedor)
-- La contraseña se almacena de forma segura usando función de hash SHA-256 (64 caracteres hexadecimales).
CREATE TABLE IF NOT EXISTS `usuarios` (
    `rut` VARCHAR(12) NOT NULL,
    `usuario` VARCHAR(30) NOT NULL,
    `nombre` VARCHAR(100) NOT NULL,
    `rol` VARCHAR(20) NOT NULL,
    `clave_hash` CHAR(64) NOT NULL,
    PRIMARY KEY (`rut`),
    UNIQUE KEY `uk_usuarios_usuario` (`usuario`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. TABLA DE VENTAS
-- Clave foránea hacia clientes. Si el cliente tiene compras, no se puede borrar de la base de datos.
CREATE TABLE IF NOT EXISTS `ventas` (
    `folio` INT NOT NULL,
    `fecha` DATETIME NOT NULL,
    `vendedor` VARCHAR(100) NOT NULL,
    `cliente_rut` VARCHAR(12) NOT NULL,
    `cliente_nombre` VARCHAR(100) NOT NULL,
    `descuento_cliente` INT NOT NULL,
    `estado` VARCHAR(12) NOT NULL,
    `medio_pago` VARCHAR(30) NOT NULL,
    `comprobante` VARCHAR(100) NULL,
    PRIMARY KEY (`folio`),
    CONSTRAINT `fk_ventas_cliente` FOREIGN KEY (`cliente_rut`)
        REFERENCES `clientes` (`rut`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 6. TABLA DE DETALLE DE VENTA (Líneas de la compra)
-- Relaciona cada venta con los productos vendidos (Composición 1 a Muchos).
CREATE TABLE IF NOT EXISTS `detalle_venta` (
    `id` INT NOT NULL AUTO_INCREMENT,
    `folio` INT NOT NULL,
    `codigo` VARCHAR(20) NOT NULL,
    `descripcion` VARCHAR(150) NOT NULL,
    `cantidad` INT NOT NULL,
    `subtotal` INT NOT NULL,
    PRIMARY KEY (`id`),
    CONSTRAINT `fk_detalle_venta` FOREIGN KEY (`folio`)
        REFERENCES `ventas` (`folio`) ON DELETE RESTRICT,
    CONSTRAINT `fk_detalle_prenda` FOREIGN KEY (`codigo`)
        REFERENCES `prendas` (`codigo`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 7. TABLA DE INTENTOS DE LOGIN (Seguridad contra ataques de fuerza bruta)
CREATE TABLE IF NOT EXISTS `intentos_login` (
    `usuario` VARCHAR(30) NOT NULL,
    `fallidos` INT NOT NULL DEFAULT 0,
    `bloqueado_hasta` DOUBLE NOT NULL DEFAULT 0,
    PRIMARY KEY (`usuario`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =============================================================================
-- DATOS INICIALES DE PRUEBA (INSERT IGNORE para no duplicar si ya existen)
-- =============================================================================

-- Los RUT se guardan sin puntos (12345678-5), igual que en la aplicación. Versiones anteriores de este
-- script los guardaban con puntos y dejaban clientes duplicados: aquí se borran esos duplicados y se
-- corrigen los RUT con puntos que queden. Ninguna venta usa un RUT con puntos, porque la app no los genera.
-- MySQL Workbench trae activado "Safe Updates", que rechaza estos UPDATE/DELETE (error 1175) porque su
-- WHERE no usa una clave. Se desactiva solo para este bloque y luego se deja como estaba.
SET @modo_seguro_anterior = @@SQL_SAFE_UPDATES;
SET SQL_SAFE_UPDATES = 0;
DELETE c FROM `clientes` c JOIN `clientes` n ON n.`rut` = REPLACE(c.`rut`, '.', '') WHERE c.`rut` LIKE '%.%';
UPDATE IGNORE `clientes` SET `rut` = REPLACE(`rut`, '.', '') WHERE `rut` LIKE '%.%';
DELETE u FROM `usuarios` u JOIN `usuarios` n ON n.`rut` = REPLACE(u.`rut`, '.', '') WHERE u.`rut` LIKE '%.%';
UPDATE IGNORE `usuarios` SET `rut` = REPLACE(`rut`, '.', '') WHERE `rut` LIKE '%.%';
SET SQL_SAFE_UPDATES = @modo_seguro_anterior;

-- Prendas iniciales del catálogo
INSERT IGNORE INTO `prendas` (`codigo`, `tipo`, `nombre`, `talla`, `precio_base`, `stock`, `tipo_cuello`, `nivel_termico`, `tipo_manga`, `tipo_elastico`, `ajuste`) VALUES
('BOD-BLA-2', 'Ropa Interior', 'Body blanco', '2', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Ceñido'),
('BOD-BLA-4', 'Ropa Interior', 'Body blanco', '4', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Ceñido'),
('BOD-NEG-2', 'Ropa Interior', 'Body negro', '2', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Ceñido'),
('BOD-NEG-4', 'Ropa Interior', 'Body negro', '4', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Ceñido'),
('BOD-GRI-2', 'Ropa Interior', 'Body gris', '2', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Ceñido'),
('BOD-GRI-4', 'Ropa Interior', 'Body gris', '4', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Ceñido'),
('BOD-ROJ-2', 'Ropa Interior', 'Body rojo', '2', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Ceñido'),
('BOD-ROJ-4', 'Ropa Interior', 'Body rojo', '4', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Ceñido'),
('BOD-AZU-2', 'Ropa Interior', 'Body azul', '2', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Ceñido'),
('BOD-AZU-4', 'Ropa Interior', 'Body azul', '4', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Ceñido'),
('BOD-AZR-2', 'Ropa Interior', 'Body azul rey', '2', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Ceñido'),
('BOD-AZR-4', 'Ropa Interior', 'Body azul rey', '4', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Ceñido'),
('BOD-VER-2', 'Ropa Interior', 'Body verde', '2', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Ceñido'),
('BOD-VER-4', 'Ropa Interior', 'Body verde', '4', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Ceñido'),
('BOD-AMA-2', 'Ropa Interior', 'Body amarillo', '2', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Ceñido'),
('BOD-AMA-4', 'Ropa Interior', 'Body amarillo', '4', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Ceñido'),
('CAM-BLA-2', 'Ropa Interior', 'Camiseta blanco', '2', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-NEG-2', 'Ropa Interior', 'Camiseta negro', '2', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-GRI-2', 'Ropa Interior', 'Camiseta gris', '2', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-ROJ-2', 'Ropa Interior', 'Camiseta rojo', '2', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AZU-2', 'Ropa Interior', 'Camiseta azul', '2', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AZR-2', 'Ropa Interior', 'Camiseta azul rey', '2', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-VER-2', 'Ropa Interior', 'Camiseta verde', '2', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AMA-2', 'Ropa Interior', 'Camiseta amarillo', '2', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-BLA-4', 'Ropa Interior', 'Camiseta blanco', '4', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-NEG-4', 'Ropa Interior', 'Camiseta negro', '4', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-GRI-4', 'Ropa Interior', 'Camiseta gris', '4', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-ROJ-4', 'Ropa Interior', 'Camiseta rojo', '4', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AZU-4', 'Ropa Interior', 'Camiseta azul', '4', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AZR-4', 'Ropa Interior', 'Camiseta azul rey', '4', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-VER-4', 'Ropa Interior', 'Camiseta verde', '4', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AMA-4', 'Ropa Interior', 'Camiseta amarillo', '4', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-BLA-6', 'Ropa Interior', 'Camiseta blanco', '6', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-NEG-6', 'Ropa Interior', 'Camiseta negro', '6', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-GRI-6', 'Ropa Interior', 'Camiseta gris', '6', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-ROJ-6', 'Ropa Interior', 'Camiseta rojo', '6', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AZU-6', 'Ropa Interior', 'Camiseta azul', '6', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AZR-6', 'Ropa Interior', 'Camiseta azul rey', '6', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-VER-6', 'Ropa Interior', 'Camiseta verde', '6', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AMA-6', 'Ropa Interior', 'Camiseta amarillo', '6', 2000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-BLA-8', 'Ropa Interior', 'Camiseta blanco', '8', 3000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-NEG-8', 'Ropa Interior', 'Camiseta negro', '8', 3000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-GRI-8', 'Ropa Interior', 'Camiseta gris', '8', 3000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-ROJ-8', 'Ropa Interior', 'Camiseta rojo', '8', 3000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AZU-8', 'Ropa Interior', 'Camiseta azul', '8', 3000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AZR-8', 'Ropa Interior', 'Camiseta azul rey', '8', 3000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-VER-8', 'Ropa Interior', 'Camiseta verde', '8', 3000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AMA-8', 'Ropa Interior', 'Camiseta amarillo', '8', 3000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-BLA-10', 'Ropa Interior', 'Camiseta blanco', '10', 3000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-NEG-10', 'Ropa Interior', 'Camiseta negro', '10', 3000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-GRI-10', 'Ropa Interior', 'Camiseta gris', '10', 3000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-ROJ-10', 'Ropa Interior', 'Camiseta rojo', '10', 3000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AZU-10', 'Ropa Interior', 'Camiseta azul', '10', 3000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AZR-10', 'Ropa Interior', 'Camiseta azul rey', '10', 3000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-VER-10', 'Ropa Interior', 'Camiseta verde', '10', 3000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AMA-10', 'Ropa Interior', 'Camiseta amarillo', '10', 3000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-BLA-12', 'Ropa Interior', 'Camiseta blanco', '12', 4000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-NEG-12', 'Ropa Interior', 'Camiseta negro', '12', 4000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-GRI-12', 'Ropa Interior', 'Camiseta gris', '12', 4000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-ROJ-12', 'Ropa Interior', 'Camiseta rojo', '12', 4000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AZU-12', 'Ropa Interior', 'Camiseta azul', '12', 4000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AZR-12', 'Ropa Interior', 'Camiseta azul rey', '12', 4000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-VER-12', 'Ropa Interior', 'Camiseta verde', '12', 4000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AMA-12', 'Ropa Interior', 'Camiseta amarillo', '12', 4000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-BLA-14', 'Ropa Interior', 'Camiseta blanco', '14', 4000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-NEG-14', 'Ropa Interior', 'Camiseta negro', '14', 4000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-GRI-14', 'Ropa Interior', 'Camiseta gris', '14', 4000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-ROJ-14', 'Ropa Interior', 'Camiseta rojo', '14', 4000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AZU-14', 'Ropa Interior', 'Camiseta azul', '14', 4000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AZR-14', 'Ropa Interior', 'Camiseta azul rey', '14', 4000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-VER-14', 'Ropa Interior', 'Camiseta verde', '14', 4000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-AMA-14', 'Ropa Interior', 'Camiseta amarillo', '14', 4000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-BLA-S', 'Ropa Interior', 'Camiseta blanco', 'S', 6000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-NEG-S', 'Ropa Interior', 'Camiseta negro', 'S', 6000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-GRI-S', 'Ropa Interior', 'Camiseta gris', 'S', 6000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-BLA-M', 'Ropa Interior', 'Camiseta blanco', 'M', 6000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-NEG-M', 'Ropa Interior', 'Camiseta negro', 'M', 6000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-GRI-M', 'Ropa Interior', 'Camiseta gris', 'M', 6000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-BLA-L', 'Ropa Interior', 'Camiseta blanco', 'L', 6000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-NEG-L', 'Ropa Interior', 'Camiseta negro', 'L', 6000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('CAM-GRI-L', 'Ropa Interior', 'Camiseta gris', 'L', 6000, 10, NULL, NULL, NULL, 'Angosto', 'Regular'),
('BEA-BLA-2', 'Térmica', 'Beatle blanco', '2', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-BLA-4', 'Térmica', 'Beatle blanco', '4', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-BLA-6', 'Térmica', 'Beatle blanco', '6', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-BLA-8', 'Térmica', 'Beatle blanco', '8', 2609, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-BLA-10', 'Térmica', 'Beatle blanco', '10', 2609, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-BLA-12', 'Térmica', 'Beatle blanco', '12', 3478, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-BLA-14', 'Térmica', 'Beatle blanco', '14', 3478, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-BLA-S', 'Térmica', 'Beatle blanco', 'S', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-BLA-M', 'Térmica', 'Beatle blanco', 'M', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-BLA-L', 'Térmica', 'Beatle blanco', 'L', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-NEG-2', 'Térmica', 'Beatle negro', '2', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-NEG-4', 'Térmica', 'Beatle negro', '4', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-NEG-6', 'Térmica', 'Beatle negro', '6', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-NEG-8', 'Térmica', 'Beatle negro', '8', 2609, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-NEG-10', 'Térmica', 'Beatle negro', '10', 2609, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-NEG-12', 'Térmica', 'Beatle negro', '12', 3478, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-NEG-14', 'Térmica', 'Beatle negro', '14', 3478, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-NEG-S', 'Térmica', 'Beatle negro', 'S', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-NEG-M', 'Térmica', 'Beatle negro', 'M', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-NEG-L', 'Térmica', 'Beatle negro', 'L', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-GRI-2', 'Térmica', 'Beatle gris', '2', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-GRI-4', 'Térmica', 'Beatle gris', '4', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-GRI-6', 'Térmica', 'Beatle gris', '6', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-GRI-8', 'Térmica', 'Beatle gris', '8', 2609, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-GRI-10', 'Térmica', 'Beatle gris', '10', 2609, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-GRI-12', 'Térmica', 'Beatle gris', '12', 3478, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-GRI-14', 'Térmica', 'Beatle gris', '14', 3478, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-GRI-S', 'Térmica', 'Beatle gris', 'S', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-GRI-M', 'Térmica', 'Beatle gris', 'M', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-GRI-L', 'Térmica', 'Beatle gris', 'L', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-ROJ-2', 'Térmica', 'Beatle rojo', '2', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-ROJ-4', 'Térmica', 'Beatle rojo', '4', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-ROJ-6', 'Térmica', 'Beatle rojo', '6', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-ROJ-8', 'Térmica', 'Beatle rojo', '8', 2609, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-ROJ-10', 'Térmica', 'Beatle rojo', '10', 2609, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-ROJ-12', 'Térmica', 'Beatle rojo', '12', 3478, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-ROJ-14', 'Térmica', 'Beatle rojo', '14', 3478, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-ROJ-S', 'Térmica', 'Beatle rojo', 'S', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-ROJ-M', 'Térmica', 'Beatle rojo', 'M', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-ROJ-L', 'Térmica', 'Beatle rojo', 'L', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZU-2', 'Térmica', 'Beatle azul', '2', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZU-4', 'Térmica', 'Beatle azul', '4', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZU-6', 'Térmica', 'Beatle azul', '6', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZU-8', 'Térmica', 'Beatle azul', '8', 2609, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZU-10', 'Térmica', 'Beatle azul', '10', 2609, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZU-12', 'Térmica', 'Beatle azul', '12', 3478, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZU-14', 'Térmica', 'Beatle azul', '14', 3478, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZU-S', 'Térmica', 'Beatle azul', 'S', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZU-M', 'Térmica', 'Beatle azul', 'M', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZU-L', 'Térmica', 'Beatle azul', 'L', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZR-2', 'Térmica', 'Beatle azul rey', '2', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZR-4', 'Térmica', 'Beatle azul rey', '4', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZR-6', 'Térmica', 'Beatle azul rey', '6', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZR-8', 'Térmica', 'Beatle azul rey', '8', 2609, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZR-10', 'Térmica', 'Beatle azul rey', '10', 2609, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZR-12', 'Térmica', 'Beatle azul rey', '12', 3478, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZR-14', 'Térmica', 'Beatle azul rey', '14', 3478, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZR-S', 'Térmica', 'Beatle azul rey', 'S', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZR-M', 'Térmica', 'Beatle azul rey', 'M', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AZR-L', 'Térmica', 'Beatle azul rey', 'L', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-VER-2', 'Térmica', 'Beatle verde', '2', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-VER-4', 'Térmica', 'Beatle verde', '4', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-VER-6', 'Térmica', 'Beatle verde', '6', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-VER-8', 'Térmica', 'Beatle verde', '8', 2609, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-VER-10', 'Térmica', 'Beatle verde', '10', 2609, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-VER-12', 'Térmica', 'Beatle verde', '12', 3478, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-VER-14', 'Térmica', 'Beatle verde', '14', 3478, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-VER-S', 'Térmica', 'Beatle verde', 'S', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-VER-M', 'Térmica', 'Beatle verde', 'M', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-VER-L', 'Térmica', 'Beatle verde', 'L', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AMA-2', 'Térmica', 'Beatle amarillo', '2', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AMA-4', 'Térmica', 'Beatle amarillo', '4', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AMA-6', 'Térmica', 'Beatle amarillo', '6', 1739, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AMA-8', 'Térmica', 'Beatle amarillo', '8', 2609, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AMA-10', 'Térmica', 'Beatle amarillo', '10', 2609, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AMA-12', 'Térmica', 'Beatle amarillo', '12', 3478, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AMA-14', 'Térmica', 'Beatle amarillo', '14', 3478, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AMA-S', 'Térmica', 'Beatle amarillo', 'S', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AMA-M', 'Térmica', 'Beatle amarillo', 'M', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('BEA-AMA-L', 'Térmica', 'Beatle amarillo', 'L', 5217, 10, 'Tortuga', 'Alto', NULL, NULL, NULL),
('POL-BLA-2', 'Estándar', 'Polera manga corta blanco', '2', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-BLA-4', 'Estándar', 'Polera manga corta blanco', '4', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-BLA-6', 'Estándar', 'Polera manga corta blanco', '6', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-BLA-8', 'Estándar', 'Polera manga corta blanco', '8', 3000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-BLA-10', 'Estándar', 'Polera manga corta blanco', '10', 3000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-BLA-12', 'Estándar', 'Polera manga corta blanco', '12', 4000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-BLA-14', 'Estándar', 'Polera manga corta blanco', '14', 4000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-BLA-S', 'Estándar', 'Polera manga corta blanco', 'S', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-BLA-M', 'Estándar', 'Polera manga corta blanco', 'M', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-BLA-L', 'Estándar', 'Polera manga corta blanco', 'L', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-NEG-2', 'Estándar', 'Polera manga corta negro', '2', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-NEG-4', 'Estándar', 'Polera manga corta negro', '4', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-NEG-6', 'Estándar', 'Polera manga corta negro', '6', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-NEG-8', 'Estándar', 'Polera manga corta negro', '8', 3000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-NEG-10', 'Estándar', 'Polera manga corta negro', '10', 3000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-NEG-12', 'Estándar', 'Polera manga corta negro', '12', 4000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-NEG-14', 'Estándar', 'Polera manga corta negro', '14', 4000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-NEG-S', 'Estándar', 'Polera manga corta negro', 'S', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-NEG-M', 'Estándar', 'Polera manga corta negro', 'M', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-NEG-L', 'Estándar', 'Polera manga corta negro', 'L', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-GRI-2', 'Estándar', 'Polera manga corta gris', '2', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-GRI-4', 'Estándar', 'Polera manga corta gris', '4', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-GRI-6', 'Estándar', 'Polera manga corta gris', '6', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-GRI-8', 'Estándar', 'Polera manga corta gris', '8', 3000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-GRI-10', 'Estándar', 'Polera manga corta gris', '10', 3000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-GRI-12', 'Estándar', 'Polera manga corta gris', '12', 4000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-GRI-14', 'Estándar', 'Polera manga corta gris', '14', 4000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-GRI-S', 'Estándar', 'Polera manga corta gris', 'S', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-GRI-M', 'Estándar', 'Polera manga corta gris', 'M', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-GRI-L', 'Estándar', 'Polera manga corta gris', 'L', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-ROJ-2', 'Estándar', 'Polera manga corta rojo', '2', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-ROJ-4', 'Estándar', 'Polera manga corta rojo', '4', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-ROJ-6', 'Estándar', 'Polera manga corta rojo', '6', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-ROJ-8', 'Estándar', 'Polera manga corta rojo', '8', 3000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-ROJ-10', 'Estándar', 'Polera manga corta rojo', '10', 3000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-ROJ-12', 'Estándar', 'Polera manga corta rojo', '12', 4000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-ROJ-14', 'Estándar', 'Polera manga corta rojo', '14', 4000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-ROJ-S', 'Estándar', 'Polera manga corta rojo', 'S', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-ROJ-M', 'Estándar', 'Polera manga corta rojo', 'M', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-ROJ-L', 'Estándar', 'Polera manga corta rojo', 'L', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZU-2', 'Estándar', 'Polera manga corta azul', '2', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZU-4', 'Estándar', 'Polera manga corta azul', '4', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZU-6', 'Estándar', 'Polera manga corta azul', '6', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZU-8', 'Estándar', 'Polera manga corta azul', '8', 3000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZU-10', 'Estándar', 'Polera manga corta azul', '10', 3000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZU-12', 'Estándar', 'Polera manga corta azul', '12', 4000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZU-14', 'Estándar', 'Polera manga corta azul', '14', 4000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZU-S', 'Estándar', 'Polera manga corta azul', 'S', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZU-M', 'Estándar', 'Polera manga corta azul', 'M', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZU-L', 'Estándar', 'Polera manga corta azul', 'L', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZR-2', 'Estándar', 'Polera manga corta azul rey', '2', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZR-4', 'Estándar', 'Polera manga corta azul rey', '4', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZR-6', 'Estándar', 'Polera manga corta azul rey', '6', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZR-8', 'Estándar', 'Polera manga corta azul rey', '8', 3000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZR-10', 'Estándar', 'Polera manga corta azul rey', '10', 3000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZR-12', 'Estándar', 'Polera manga corta azul rey', '12', 4000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZR-14', 'Estándar', 'Polera manga corta azul rey', '14', 4000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZR-S', 'Estándar', 'Polera manga corta azul rey', 'S', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZR-M', 'Estándar', 'Polera manga corta azul rey', 'M', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AZR-L', 'Estándar', 'Polera manga corta azul rey', 'L', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-VER-2', 'Estándar', 'Polera manga corta verde', '2', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-VER-4', 'Estándar', 'Polera manga corta verde', '4', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-VER-6', 'Estándar', 'Polera manga corta verde', '6', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-VER-8', 'Estándar', 'Polera manga corta verde', '8', 3000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-VER-10', 'Estándar', 'Polera manga corta verde', '10', 3000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-VER-12', 'Estándar', 'Polera manga corta verde', '12', 4000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-VER-14', 'Estándar', 'Polera manga corta verde', '14', 4000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-VER-S', 'Estándar', 'Polera manga corta verde', 'S', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-VER-M', 'Estándar', 'Polera manga corta verde', 'M', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-VER-L', 'Estándar', 'Polera manga corta verde', 'L', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AMA-2', 'Estándar', 'Polera manga corta amarillo', '2', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AMA-4', 'Estándar', 'Polera manga corta amarillo', '4', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AMA-6', 'Estándar', 'Polera manga corta amarillo', '6', 2000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AMA-8', 'Estándar', 'Polera manga corta amarillo', '8', 3000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AMA-10', 'Estándar', 'Polera manga corta amarillo', '10', 3000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AMA-12', 'Estándar', 'Polera manga corta amarillo', '12', 4000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AMA-14', 'Estándar', 'Polera manga corta amarillo', '14', 4000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AMA-S', 'Estándar', 'Polera manga corta amarillo', 'S', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AMA-M', 'Estándar', 'Polera manga corta amarillo', 'M', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('POL-AMA-L', 'Estándar', 'Polera manga corta amarillo', 'L', 6000, 10, NULL, NULL, 'Corta', NULL, NULL),
('CAL-GRI-2', 'Ropa Interior', 'Calzoncillo largo gris', '2', 2000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-GRI-4', 'Ropa Interior', 'Calzoncillo largo gris', '4', 2000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-GRI-6', 'Ropa Interior', 'Calzoncillo largo gris', '6', 2000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-GRI-8', 'Ropa Interior', 'Calzoncillo largo gris', '8', 3000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-GRI-10', 'Ropa Interior', 'Calzoncillo largo gris', '10', 3000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-GRI-12', 'Ropa Interior', 'Calzoncillo largo gris', '12', 4000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-GRI-14', 'Ropa Interior', 'Calzoncillo largo gris', '14', 4000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-GRI-S', 'Ropa Interior', 'Calzoncillo largo gris', 'S', 6000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-GRI-M', 'Ropa Interior', 'Calzoncillo largo gris', 'M', 6000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-GRI-L', 'Ropa Interior', 'Calzoncillo largo gris', 'L', 6000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-BLA-2', 'Ropa Interior', 'Calzoncillo largo blanco', '2', 2000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-BLA-4', 'Ropa Interior', 'Calzoncillo largo blanco', '4', 2000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-BLA-6', 'Ropa Interior', 'Calzoncillo largo blanco', '6', 2000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-BLA-8', 'Ropa Interior', 'Calzoncillo largo blanco', '8', 3000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-BLA-10', 'Ropa Interior', 'Calzoncillo largo blanco', '10', 3000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-BLA-12', 'Ropa Interior', 'Calzoncillo largo blanco', '12', 4000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-BLA-14', 'Ropa Interior', 'Calzoncillo largo blanco', '14', 4000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-BLA-S', 'Ropa Interior', 'Calzoncillo largo blanco', 'S', 6000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-BLA-M', 'Ropa Interior', 'Calzoncillo largo blanco', 'M', 6000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-BLA-L', 'Ropa Interior', 'Calzoncillo largo blanco', 'L', 6000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-NEG-2', 'Ropa Interior', 'Calzoncillo largo negro', '2', 2000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-NEG-4', 'Ropa Interior', 'Calzoncillo largo negro', '4', 2000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-NEG-6', 'Ropa Interior', 'Calzoncillo largo negro', '6', 2000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-NEG-8', 'Ropa Interior', 'Calzoncillo largo negro', '8', 3000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-NEG-10', 'Ropa Interior', 'Calzoncillo largo negro', '10', 3000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-NEG-12', 'Ropa Interior', 'Calzoncillo largo negro', '12', 4000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-NEG-14', 'Ropa Interior', 'Calzoncillo largo negro', '14', 4000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-NEG-S', 'Ropa Interior', 'Calzoncillo largo negro', 'S', 6000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-NEG-M', 'Ropa Interior', 'Calzoncillo largo negro', 'M', 6000, 10, NULL, NULL, NULL, 'Ancho', 'Regular'),
('CAL-NEG-L', 'Ropa Interior', 'Calzoncillo largo negro', 'L', 6000, 10, NULL, NULL, NULL, 'Ancho', 'Regular');

-- Clientes registrados iniciales
INSERT IGNORE INTO `clientes` (`rut`, `nombre`, `telefono`, `correo`) VALUES
('11111111-1', 'Juan Perez', '+56911223344', 'juan@correo.cl'),
('22222222-2', 'Maria Gonzalez', '+56988776655', 'maria@correo.cl');

-- Usuarios iniciales:
-- marisol / admin123 (Administrador)  -> Hash SHA-256 de 'admin123'
-- carlos / vende123  (Vendedor)       -> Hash SHA-256 de 'vende123'
INSERT IGNORE INTO `usuarios` (`rut`, `usuario`, `nombre`, `rol`, `clave_hash`) VALUES
('33333333-3', 'marisol', 'Marisol Mena', 'Administrador', '240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a9'),
('44444444-4', 'carlos', 'Carlos Baeza', 'Vendedor', 'f6d4d5a9d18e52e519b7d8d2b270726b0147cb9e4722513fce01c6f49fc35ec1');

-- =============================================================================
-- CONSULTAS DE VERIFICACIÓN (Pruébalas en Workbench seleccionando y ejecutando)
-- =============================================================================
-- SELECT * FROM prendas;
-- SELECT * FROM clientes;
-- SELECT * FROM usuarios;
-- SELECT * FROM ventas;
-- SELECT * FROM detalle_venta;
