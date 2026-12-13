"""
Carga y gestión de imágenes para la interfaz gráfica.
Mantiene referencias en caché para evitar que el recolector de basura de Python
elimine las imágenes en Tkinter.
"""

from pathlib import Path
import tkinter as tk

# Ruta base del proyecto y carpeta de recursos
RUTA_PROYECTO = Path(__file__).resolve().parent.parent
RUTA_ASSETS = RUTA_PROYECTO / "assets"
RUTA_LOGO = RUTA_ASSETS / "logo.png"

# Caché para evitar que Tkinter pierda las imágenes por garbage collection
_CACHE_IMAGENES = {}


def _redondear(img_pil, radio: int, fondo_hex: str | None = None):
    """Aplica esquinas redondeadas suaves usando Pillow."""
    from PIL import Image, ImageDraw

    rgba = img_pil.convert("RGBA")
    w, h = rgba.size
    mascara = Image.new("L", (w, h), 0)
    draw = ImageDraw.Draw(mascara)
    draw.rounded_rectangle([(0, 0), (w - 1, h - 1)], radius=radio, fill=255)
    rgba.putalpha(mascara)
    if fondo_hex:
        base = Image.new("RGBA", (w, h), fondo_hex)
        return Image.alpha_composite(base, rgba).convert("RGB")
    return rgba


def cargar_logo(ancho=None, alto=None):
    """
    Carga el logo de la aplicación redimensionado al tamaño solicitado.
    Usa Pillow (PIL) si está disponible para máxima calidad de escalado (LANCZOS).
    Tiene fallback automático a tk.PhotoImage si Pillow no estuviera presente.
    """
    clave = ("logo", ancho, alto)
    if clave in _CACHE_IMAGENES:
        return _CACHE_IMAGENES[clave]

    if not RUTA_LOGO.exists():
        return None

    imagen_tk = None

    try:
        from PIL import Image, ImageTk

        img_pil = Image.open(RUTA_LOGO)
        if ancho and alto:
            img_pil = img_pil.resize((ancho, alto), Image.Resampling.LANCZOS)
        elif ancho:
            proporcion = ancho / float(img_pil.width)
            alto_calc = int(float(img_pil.height) * proporcion)
            img_pil = img_pil.resize((ancho, alto_calc), Image.Resampling.LANCZOS)
        elif alto:
            proporcion = alto / float(img_pil.height)
            ancho_calc = int(float(img_pil.width) * proporcion)
            img_pil = img_pil.resize((ancho_calc, alto), Image.Resampling.LANCZOS)

        imagen_tk = ImageTk.PhotoImage(img_pil)
    except Exception:
        try:
            foto_base = tk.PhotoImage(file=str(RUTA_LOGO))
            if ancho and alto and foto_base.width() > 0:
                factor_x = max(1, round(foto_base.width() / ancho))
                factor_y = max(1, round(foto_base.height() / alto))
                imagen_tk = foto_base.subsample(factor_x, factor_y)
            else:
                imagen_tk = foto_base
        except Exception:
            imagen_tk = None

    if imagen_tk:
        _CACHE_IMAGENES[clave] = imagen_tk

    return imagen_tk


def cargar_banner(ancho: int = 760, alto: int = 200):
    """Carga y cachea el banner promocional principal."""
    clave = ("banner", ancho, alto)
    if clave in _CACHE_IMAGENES:
        return _CACHE_IMAGENES[clave]

    ruta = RUTA_ASSETS / "banner.png"
    if not ruta.exists():
        return None

    try:
        from PIL import Image, ImageTk

        img = Image.open(ruta).convert("RGB").resize((ancho, alto), Image.Resampling.LANCZOS)
        foto = ImageTk.PhotoImage(img)
        _CACHE_IMAGENES[clave] = foto
        return foto
    except Exception:
        return None


def cargar_icono_categoria(nombre_archivo: str, fondo_hex: str, ancho: int = 44, alto: int = 44):
    """Carga un icono lineal de categoría sobre su fondo pastel."""
    clave = ("cat", nombre_archivo, fondo_hex, ancho, alto)
    if clave in _CACHE_IMAGENES:
        return _CACHE_IMAGENES[clave]

    ruta = RUTA_ASSETS / "categorias" / nombre_archivo
    if not ruta.exists():
        return None

    try:
        from PIL import Image, ImageTk

        img = Image.open(ruta).convert("RGBA").resize((ancho, alto), Image.Resampling.LANCZOS)
        fondo = Image.new("RGBA", img.size, fondo_hex)
        comp = Image.alpha_composite(fondo, img).convert("RGB")
        foto = ImageTk.PhotoImage(comp)
        _CACHE_IMAGENES[clave] = foto
        return foto
    except Exception:
        return None


def obtener_categoria_visual(prenda) -> str:
    """Clasifica una Prenda del modelo en una de las 6 categorías visuales de la tienda."""
    nombre = getattr(prenda, "nombre", "").lower()
    detalle = prenda.detalle().lower() if hasattr(prenda, "detalle") else ""
    tipo = prenda.obtener_tipo().lower() if hasattr(prenda, "obtener_tipo") else ""

    if "body" in nombre or "bodies" in nombre:
        return "Bodies"
    if "calza" in nombre or "licra" in nombre or "licre" in nombre:
        return "Calzas de licra"
    if "calzoncillo" in nombre:
        return "Calzoncillos largos"
    if "primera capa" in nombre or "beatle" in nombre or "invierno" in nombre or ("térmica" in tipo and "camiseta" not in nombre):
        return "Primera capa térmica de algodón"
    if "camiseta" in nombre:
        return "Camisetas"
    if "polera" in nombre:
        if "larga" in detalle:
            return "Primera capa térmica de algodón"
        return "Poleras manga corta"
    if "térmica" in tipo:
        return "Primera capa térmica de algodón"
    if "interior" in tipo:
        return "Calzoncillos largos"
    return "Poleras manga corta"


def _color_de_nombre(nombre: str) -> str | None:
    """Detecta el color presente en el nombre de la prenda (prioriza 'azul rey' antes de 'azul')."""
    colores_clave = [
        ("azul rey", "azul_rey"),
        ("blanco", "blanco"),
        ("blanca", "blanco"),
        ("negro", "negro"),
        ("negra", "negro"),
        ("gris", "gris"),
        ("rojo", "rojo"),
        ("roja", "rojo"),
        ("azul", "azul"),
        ("verde", "verde"),
        ("amarillo", "amarillo"),
        ("amarilla", "amarillo"),
        ("rosa", "rosa"),
    ]
    for palabra, clave in colores_clave:
        if palabra in nombre:
            return clave
    return None


def _archivo_imagen_prenda(prenda) -> str:
    """Determina el archivo de producto acorde a la prenda."""
    cat = obtener_categoria_visual(prenda)
    nombre = getattr(prenda, "nombre", "").lower()
    color = _color_de_nombre(nombre)

    if cat == "Primera capa térmica de algodón":
        if "beatle" in nombre and color in {"blanco", "negro", "gris", "rojo", "azul", "azul_rey", "verde", "amarillo"}:
            return f"beatle_{color}.png"
        return "primera_capa_gris.png" if "gris" in nombre or "beatle" in nombre else "primera_capa.png"
    if cat == "Camisetas":
        if color in {"blanco", "negro", "gris", "rojo", "azul", "azul_rey", "verde", "amarillo"}:
            return f"camiseta_{color}.png"
        return "camiseta.png"
    if cat == "Bodies":
        if color in {"blanco", "negro", "gris", "rojo", "azul", "azul_rey", "verde", "amarillo"}:
            return f"body_{color}.png"
        return "body.png"
    if cat == "Calzoncillos largos":
        if color in {"blanco", "negro", "gris", "azul"}:
            return f"calzoncillo_{color}.png"
        return "calzoncillo_azul.png" if "ceñido" in (prenda.detalle().lower() if hasattr(prenda, "detalle") else "") else "calzoncillo_largo.png"
    if cat == "Calzas de licra":
        return "calza_negro.png" if "negra" in nombre or "negro" in nombre else "calza_licra.png"
    # Poleras manga corta
    if color in {"blanco", "negro", "gris", "rojo", "azul", "azul_rey", "verde", "amarillo", "rosa"}:
        return f"polera_{color}.png"
    return "polera_manga_corta.png"


def cargar_imagen_prenda(prenda, ancho: int = 120, alto: int = 110, fondo_hex: str = "#FFFFFF"):
    """Carga y cachea la fotografía de estudio en miniatura de una prenda."""
    archivo = _archivo_imagen_prenda(prenda)
    clave = ("prod", archivo, ancho, alto, fondo_hex)
    if clave in _CACHE_IMAGENES:
        return _CACHE_IMAGENES[clave]

    ruta = RUTA_ASSETS / "productos" / archivo
    if not ruta.exists():
        return None

    try:
        from PIL import Image, ImageTk

        img = Image.open(ruta).convert("RGB").resize((ancho, alto), Image.Resampling.LANCZOS)
        img = _redondear(img, 8, fondo_hex)
        foto = ImageTk.PhotoImage(img)
        _CACHE_IMAGENES[clave] = foto
        return foto
    except Exception:
        return None


def aplicar_icono_ventana(ventana):
    """Aplica el logo como ícono de la ventana y de la barra de tareas."""
    try:
        icono = cargar_logo(48, 48)
        if icono:
            ventana.iconphoto(True, icono)
    except Exception:
        pass
