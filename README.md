# La Caserita de las Camisetas

Sistema de ventas, inventario y usuarios para la tienda de Marisol Mena.
Trabajo de Programación Orientada a Objetos, Analista Programador, Duoc UC.

Si no conoces la sintaxis de Python usada aquí (clases, `try/except`, `@property`, etc.), lee `GUIA_DE_SINTAXIS.md`: explica cada concepto con ejemplos de este proyecto. Además, cada archivo `.py` tiene comentarios que explican qué hace cada parte.

## Cómo ejecutar

Requiere Python 3.10 o superior con Tkinter. No hay que instalar nada más, porque solo usa la librería estándar.

```bash
py main.py              # abre la aplicación
py -m unittest -v       # ejecuta las pruebas
```

En Mac o Linux, usa `python3` en lugar de `py`.

### Si usas Mac

El Python del sistema (3.9) es muy antiguo para este proyecto. Hay dos formas de tener un Python con Tkinter:

- **Recomendada:** instala Python desde https://www.python.org/downloads/ (ya incluye Tkinter) y ejecuta `python3 main.py`.
- **Con Homebrew:** el Python de Homebrew no trae Tkinter y al abrir aparece el error `No module named '_tkinter'`. Averigua tu versión con `python3 --version` e instala el paquete de la misma versión. Por ejemplo, para Python 3.14: `brew install python-tk@3.14`.

## Usuarios de prueba

| Usuario | Clave | Rol | Puede usar |
|---|---|---|---|
| `marisol` | `admin123` | Administrador | Ventas, Clientes, Historial, Inventario y Usuarios |
| `carlos` | `vende123` | Vendedor | Ventas, Clientes e Historial |

## Datos

Los datos se guardan en `datos/`: `prendas.json`, `clientes.json`, `usuarios.json` y `ventas.json`.

- La carpeta `datos/` **viaja con el repositorio**: lo que se cree o se elimine en la app queda en estos archivos. Para compartirlo con el equipo hay que hacer commit y push de los cambios en `datos/`, y los demás deben hacer Pull.
- Si un archivo falta, se crea con datos de ejemplo. Para volver a los datos de ejemplo, basta con borrar el archivo (o la carpeta) con la app cerrada.
- Para evitar conflictos, que una sola persona use la app y suba `datos/` a la vez; antes de usarla, hacer Pull.
- Si un archivo está dañado, se renombra como `.corrupto`, se crea uno nuevo y la aplicación avisa.

## Estructura (MVC)

El código está separado en tres capas. Cada una solo conoce a la que tiene debajo:

```text
views  →  controllers  →  models
```

| Capa | Qué hace | Qué no hace |
|---|---|---|
| `models/` (modelo) | Guarda los datos y las reglas propias de cada objeto, por ejemplo el precio de cada tipo de prenda o que el stock no sea negativo. También lee y escribe los JSON. | No sabe que existen los controladores ni las pantallas. |
| `controllers/` (controlador) | Aplica las reglas del negocio: validar la venta, cobrar, descontar stock, cancelar. Convierte lo que se escribió en pantalla (texto) en datos del modelo. | No usa Tkinter ni muestra mensajes. Si algo falla, lanza una excepción. |
| `views/` (vista) | Dibuja las pantallas, recibe los clics y muestra los resultados y los errores. | No aplica reglas del negocio: llama al controlador. |

```text
main.py                          Punto de entrada: crea el almacén, los controladores y la ventana
models/
  usuario.py                     Usuario, Cliente, Empleado, Administrador, Vendedor
  prenda.py                      Prenda, PrendaTermica, PrendaEstandar, RopaInterior
  pago.py                        MedioPago, Efectivo, Transferencia, TarjetaDebito
  venta.py                       Venta, DetalleVenta, EstadoVenta
  almacen.py                     Almacen: las listas del sistema y su guardado en JSON
  gestor_datos.py                GestorDatos: lectura y escritura de archivos JSON
  excepciones.py                 SinStockException, PagoRechazadoException
  validaciones.py                RUT, nombre, teléfono, correo, números y formato de pesos
controllers/
  controlador_usuarios.py        Inicio de sesión, crear, cambiar clave y eliminar usuarios
  controlador_clientes.py        Registrar, editar y eliminar clientes
  controlador_inventario.py      Crear prendas, ajustar stock, cambiar precios
  controlador_ventas.py          Armar el carro, cobrar, entregar, cancelar, historial
views/
  app.py                         Ventana principal y estilos
  login.py                       Inicio de sesión
  pestana_*.py                   Una clase por cada pestaña
  componentes.py                 Botones, tablas y ventana de boleta reutilizables
  texto_boleta.py                Texto de la boleta y del resumen para WhatsApp
  colores.py                     Paleta pastel
test_proyecto.py                 Pruebas automáticas
```

Ejemplo: al presionar "Cobrar y emitir boleta" la vista llama a `ControladorVentas.registrar_venta()`. El controlador revisa el stock, cobra con el medio de pago y descuenta las unidades; el modelo (`Venta`, `Prenda`) guarda el resultado y el `Almacen` lo escribe en el JSON. La vista solo muestra la boleta o el mensaje de error.

## Conceptos de POO

| Concepto | Dónde se aplica |
|---|---|
| Encapsulamiento | Atributos con `_` y `@property` con validación, por ejemplo `Prenda.stock` y `Prenda.precio_base` |
| Herencia | `Usuario` → `Cliente` y `Empleado` → `Administrador` y `Vendedor`; `Prenda` → sus 3 tipos |
| Clases abstractas | `Usuario`, `Empleado` y `Prenda` no se pueden instanciar |
| Polimorfismo | `calcular_precio_final()` cambia según el tipo de prenda; `procesar_pago()` según el medio de pago |
| Interfaz | `MedioPago`: un medio de pago nuevo no requiere cambiar `ControladorVentas.registrar_venta()` |
| Composición y colecciones | `Venta` contiene una lista de `DetalleVenta`; `Almacen` contiene las listas del sistema |
| Excepciones propias | `SinStockException` y `PagoRechazadoException`, capturadas con `try/except` en la interfaz |

## Reglas del negocio

| Regla | Valor | Dónde cambiarla |
|---|---|---|
| Recargo de prendas térmicas | 15 % | `PrendaTermica.RECARGO` |
| Descuento por volumen en prendas estándar | 10 % sobre 5 unidades | `PrendaEstandar` |
| Recargo de ropa interior XL y XXL | 10 % | `RopaInterior.RECARGO_TALLA` |
| Cliente frecuente | 5 % desde 3 compras | `controllers/controlador_ventas.py` |
| IVA | 19 % incluido en el precio: `total * 19 / 119` | `models/venta.py` |
| Bloqueo de usuario (RNF-04) | 5 claves incorrectas seguidas bloquean la cuenta 10 minutos | `MAX_INTENTOS` y `MINUTOS_BLOQUEO` en `controllers/controlador_usuarios.py` |

El caso de estudio pide estas reglas, pero no indica los porcentajes ni los umbrales: los valores de esta tabla son provisionales y falta confirmarlos.

**Bloqueo por intentos fallidos:** si un usuario falla la clave 5 veces seguidas, su cuenta se bloquea 10 minutos. Antes de eso, cada clave incorrecta avisa cuántos intentos quedan. Mientras está bloqueada, el inicio de sesión se rechaza aunque la clave sea correcta, y el mensaje indica cuántos minutos faltan. Un inicio de sesión correcto reinicia el contador. Con MySQL, el estado se guarda en la tabla `intentos_login`, así que el bloqueo sigue vigente aunque se cierre la aplicación (HU16).

**Resumen por WhatsApp (HU09):** la ventana de la boleta tiene el botón "Enviar resumen por WhatsApp", que abre `https://wa.me/<número>?text=<mensaje>` en el navegador con el folio, las prendas, el total con IVA y el medio de pago. El número de la tienda es la constante `NUMERO_WHATSAPP_TIENDA` en `views/texto_boleta.py` y es **provisional**: hay que reemplazarlo por el número real.

Estados de una venta: `PENDIENTE` → `PAGADA` → `ENTREGADA`, o de `PAGADA` a `CANCELADA`. Al cancelar, el stock vuelve al inventario. El stock se descuenta solo cuando la venta se paga, por lo que armar un carro no cambia el inventario.
