"""
Pestaña para explorar el catálogo visual, armar el carro y cobrar una venta.
Mantiene intacta toda la lógica de negocio delegada a los controladores.
"""

import tkinter as tk
from tkinter import messagebox, ttk

from views import colores
from views.componentes import (
    FUENTE,
    FUENTE_BOTON,
    FUENTE_NEGRILLA,
    FUENTE_TITULO,
    crear_boton,
    crear_etiqueta,
    crear_tabla,
    crear_tarjeta,
    fila_seleccionada,
    llenar_tabla,
    mostrar_boleta,
)
from views.imagenes import (
    cargar_banner,
    cargar_icono_categoria,
    cargar_imagen_prenda,
    obtener_categoria_visual,
)
from models.excepciones import PagoRechazadoException, SinStockException
from models.validaciones import formato_clp

# Diccionario: para cada medio de pago, el texto que se muestra sobre la caja de datos.
ETIQUETAS_PAGO = {
    "Efectivo": "Monto recibido ($):",
    "Transferencia": "Código de comprobante:",
    "Tarjeta de Débito": "Últimos 4 dígitos:",
}

CATEGORIAS_TIENDA = [
    {
        "clave": "Primera capa térmica de algodón",
        "titulo": "Primera capa\ntérmica algodón",
        "color": colores.CAT_LAVANDA,
        "icono": "cat_primera_capa.png",
        "emoji": "🧥",
    },
    {
        "clave": "Camisetas",
        "titulo": "Camisetas",
        "color": colores.CAT_CELESTE,
        "icono": "cat_camisetas.png",
        "emoji": "👕",
    },
    {
        "clave": "Bodies",
        "titulo": "Bodies",
        "color": colores.CAT_MENTA,
        "icono": "cat_bodies.png",
        "emoji": "👶",
    },
    {
        "clave": "Calzoncillos largos",
        "titulo": "Calzoncillos\nlargos",
        "color": colores.CAT_DURAZNO,
        "icono": "cat_calzoncillos.png",
        "emoji": "👖",
    },
    {
        "clave": "Poleras manga corta",
        "titulo": "Poleras\nmanga corta",
        "color": colores.CAT_CORAL,
        "icono": "cat_poleras.png",
        "emoji": "👚",
    },
    {
        "clave": "Calzas de licra",
        "titulo": "Calzas\nde licra",
        "color": colores.CAT_AQUA,
        "icono": "cat_calzas.png",
        "emoji": "🩱",
    },
]


class PestanaVentas(tk.Frame):
    """Arma la vitrina de tienda y la pantalla de ventas manteniendo intactos los controladores."""

    TAMANO_PAGINA = 15

    def __init__(self, padre, controladores, empleado, var_busqueda=None, al_actualizar_carrito=None):
        super().__init__(padre, bg=colores.BG_VENTANA, padx=14, pady=10)
        self.ctrl = controladores.ventas
        self.ctrl_clientes = controladores.clientes
        self.ctrl_inventario = controladores.inventario
        self.empleado = empleado
        self.venta = self.ctrl.nueva_venta(empleado)
        self.lista_clientes = []
        self.lista_prendas = []

        # Estado visual de filtros, paginación y pool reutilizable de tarjetas
        self.categoria_activa = None
        self.var_busqueda = var_busqueda if var_busqueda is not None else tk.StringVar()
        self.al_actualizar_carrito = al_actualizar_carrito
        self._tarjetas_cat = {}
        self._banner_ref = None
        self._limite_mostrado = self.TAMANO_PAGINA
        self._filtradas_actuales = []
        self._pool_tarjetas = []
        self._carga_pendiente = False
        self._scrollregion_pendiente = False
        self._ultimo_ancho_canvas = 0
        self._ultimo_filtro = None

        # Contenedor principal: Vitrina scrollable (Izquierda) + Carrito y Cobro (Derecha)
        izquierda_wrap = tk.Frame(self, bg=colores.BG_VENTANA)
        izquierda_wrap.pack(side="left", fill="both", expand=True, padx=(0, 12))

        self.canvas_vitrina = tk.Canvas(
            izquierda_wrap,
            bg=colores.BG_VENTANA,
            highlightthickness=0,
            bd=0,
            yscrollincrement=20,
        )
        self.scroll_v = ttk.Scrollbar(izquierda_wrap, orient="vertical", command=self.canvas_vitrina.yview)
        self.canvas_vitrina.configure(yscrollcommand=self._al_desplazar)

        self.scroll_v.pack(side="right", fill="y")
        self.canvas_vitrina.pack(side="left", fill="both", expand=True)

        self.frame_vitrina = tk.Frame(self.canvas_vitrina, bg=colores.BG_VENTANA)
        self._canvas_win = self.canvas_vitrina.create_window((0, 0), window=self.frame_vitrina, anchor="nw")
        self.frame_vitrina.bind("<Configure>", lambda e: self._programar_scrollregion())
        self.canvas_vitrina.bind("<Configure>", self._al_redimensionar_canvas)

        self._wheel_acumulado = 0
        self._wheel_pendiente = False

        def _aplicar_wheel():
            self._wheel_pendiente = False
            if self.canvas_vitrina.winfo_exists() and self._wheel_acumulado != 0:
                self.canvas_vitrina.yview_scroll(self._wheel_acumulado, "units")
                self._wheel_acumulado = 0

        def _on_wheel(event):
            if not self.canvas_vitrina.winfo_exists() or event.delta == 0:
                return
            pasos = int(round(-event.delta / 40))
            if pasos == 0:
                pasos = -1 if event.delta > 0 else 1
            self._wheel_acumulado += pasos
            if not self._wheel_pendiente:
                self._wheel_pendiente = True
                self.after(12, _aplicar_wheel)

        self.canvas_vitrina.bind("<Enter>", lambda e: self.canvas_vitrina.bind_all("<MouseWheel>", _on_wheel))
        self.canvas_vitrina.bind("<Leave>", lambda e: self.canvas_vitrina.unbind_all("<MouseWheel>"))
        self.bind("<Destroy>", lambda e: self.canvas_vitrina.unbind_all("<MouseWheel>") if e.widget is self else None)

        # Columna Derecha: Carrito + Medio de Pago + Totales (siempre visible)
        derecha = tk.Frame(self, bg=colores.BG_VENTANA, width=410)
        derecha.pack(side="right", fill="y")
        derecha.pack_propagate(False)

        # --- Secciones de la Vitrina (Izquierda) ---
        self._construir_banner(self.frame_vitrina)
        self._construir_categorias(self.frame_vitrina)
        self._construir_catalogo_visual(self.frame_vitrina)
        self._construir_selector_rapido(self.frame_vitrina)

        # --- Paneles Columna Derecha (Carrito, Pago y Totales) ---
        # 3. Carro
        self.tarjeta_carro = tk.Frame(
            derecha,
            bg=colores.BG_TARJETA,
            padx=12,
            pady=10,
            highlightbackground=colores.BORDE_TARJETA,
            highlightthickness=1,
        )
        self.tarjeta_carro.pack(fill="both", expand=True, pady=(0, 8))

        cab_carro = tk.Frame(self.tarjeta_carro, bg=colores.BG_TARJETA)
        cab_carro.pack(fill="x", pady=(0, 6))
        tk.Label(
            cab_carro,
            text="🛍️ Carro de compras",
            font=FUENTE_TITULO,
            bg=colores.BG_TARJETA,
            fg=colores.TEXTO_TITULO,
        ).pack(side="left")

        self.lbl_resumen_carro = tk.Label(
            cab_carro,
            text="0 prendas",
            font=("Segoe UI", 8, "bold"),
            bg=colores.ACCENT_PINK_SOFT,
            fg=colores.FG_TOTAL_DESTACADO,
            padx=8,
            pady=2,
        )
        self.lbl_resumen_carro.pack(side="right")

        marco, self.tabla = crear_tabla(
            self.tarjeta_carro,
            [("Código", 64), ("Prenda", 165), ("Cant.", 44), ("Subtotal", 76)],
            altura=7,
        )
        marco.pack(fill="both", expand=True)

        botones = tk.Frame(self.tarjeta_carro, bg=colores.BG_TARJETA)
        botones.pack(fill="x", pady=(8, 0))
        crear_boton(botones, "Quitar prenda", self.quitar, "ROSA").pack(side="left")
        crear_boton(botones, "Vaciar carro", self.vaciar, "DURAZNO").pack(side="left", padx=8)

        # 2. Medio de pago + 4. Totales
        tarjeta_pago = crear_tarjeta(derecha, "Medio de pago y totales")
        tarjeta_pago.pack(fill="x")

        grid_pago = tk.Frame(tarjeta_pago, bg=colores.BG_TARJETA)
        grid_pago.pack(fill="x")

        col_medio = tk.Frame(grid_pago, bg=colores.BG_TARJETA)
        col_medio.pack(side="left", fill="both", expand=True, padx=(0, 8))

        self.medio_pago = tk.StringVar(value="Efectivo")
        for nombre in ETIQUETAS_PAGO:
            tk.Radiobutton(
                col_medio,
                text=nombre,
                value=nombre,
                variable=self.medio_pago,
                font=FUENTE,
                bg=colores.BG_TARJETA,
                activebackground=colores.BG_TARJETA,
                command=self.cambiar_medio_pago,
            ).pack(anchor="w")

        self.lbl_dato_pago = crear_etiqueta(col_medio, ETIQUETAS_PAGO["Efectivo"])
        self.lbl_dato_pago.pack(anchor="w", pady=(6, 0))
        self.txt_dato_pago = tk.Entry(col_medio, font=FUENTE, width=18)
        self.txt_dato_pago.pack(fill="x", pady=(2, 0))

        col_totales = tk.Frame(grid_pago, bg=colores.BG_TARJETA)
        col_totales.pack(side="right", fill="both", expand=True)

        self.lbl_subtotal = crear_etiqueta(col_totales, "")
        self.lbl_subtotal.pack(anchor="e")
        self.lbl_descuento = crear_etiqueta(col_totales, "")
        self.lbl_descuento.pack(anchor="e")
        self.lbl_iva = crear_etiqueta(col_totales, "")
        self.lbl_iva.pack(anchor="e")

        destacado = tk.Frame(
            col_totales,
            bg=colores.BG_TOTAL_DESTACADO,
            padx=10,
            pady=6,
            highlightbackground=colores.ACCENT_PINK,
            highlightthickness=1,
        )
        destacado.pack(fill="x", pady=(6, 0))
        self.lbl_total = tk.Label(
            destacado,
            font=("Segoe UI", 13, "bold"),
            anchor="e",
            bg=colores.BG_TOTAL_DESTACADO,
            fg=colores.FG_TOTAL_DESTACADO,
        )
        self.lbl_total.pack(fill="x")

        crear_boton(tarjeta_pago, "Cobrar y emitir boleta", self.cobrar, "AZUL").pack(fill="x", pady=(10, 0))

        self.var_busqueda.trace_add("write", lambda *_: self._renderizar_tarjetas())
        self.refrescar()

    def _programar_scrollregion(self):
        """Agrupa actualizaciones de scrollregion para evitar recálculos continuos al renderizar."""
        if not self._scrollregion_pendiente:
            self._scrollregion_pendiente = True
            self.after_idle(self._actualizar_scrollregion)

    def _actualizar_scrollregion(self):
        self._scrollregion_pendiente = False
        if self.canvas_vitrina.winfo_exists():
            self.canvas_vitrina.configure(scrollregion=self.canvas_vitrina.bbox("all"))

    def _al_redimensionar_canvas(self, evento):
        if evento.width != self._ultimo_ancho_canvas:
            self._ultimo_ancho_canvas = evento.width
            self.canvas_vitrina.itemconfigure(self._canvas_win, width=evento.width)

    def _al_desplazar(self, primero, ultimo):
        """Actualiza la barra de desplazamiento y carga el siguiente bloque al acercarse al final."""
        self.scroll_v.set(primero, ultimo)
        

    def _cargar_mas_prendas(self):
        """Incrementa el límite visible en bloques de TAMANO_PAGINA sin recrear tarjetas existentes."""
        self._carga_pendiente = False
        if self._limite_mostrado < len(self._filtradas_actuales):
            self._limite_mostrado += self.TAMANO_PAGINA
            self._renderizar_tarjetas()

    def desplazar_a(self, fraccion: float):
        """Desplaza el scroll vertical de la vitrina."""
        self.canvas_vitrina.yview_moveto(fraccion)

    def enfocar_carrito(self):
        """Destaca brevemente el carro de compras y enfoca la tabla."""
        self.tarjeta_carro.configure(highlightbackground=colores.ACCENT_PINK, highlightthickness=2)
        self.after(650, lambda: self.tarjeta_carro.configure(
            highlightbackground=colores.BORDE_TARJETA, highlightthickness=1
        ))
        self.tabla.focus_set()

    # ------------------------------------------------------------------
    # BLOQUES VISUALES (BANNER, CATEGORÍAS, TARJETAS DE PRODUCTOS)
    # ------------------------------------------------------------------
    def _construir_banner(self, parent):
        wrap = tk.Frame(parent, bg=colores.BG_VENTANA, padx=4, pady=2)
        wrap.pack(fill="x", pady=(0, 14))

        banner = tk.Frame(
            wrap,
            bg=colores.BG_BANNER,
            height=200,
            highlightbackground=colores.BORDE_SUAVE,
            highlightthickness=1,
        )
        banner.pack(fill="x")
        banner.pack_propagate(False)

        self._banner_ref = cargar_banner(760, 200)
        if self._banner_ref:
            lbl_bg = tk.Label(banner, image=self._banner_ref, bg=colores.BG_BANNER, bd=0)
            lbl_bg.place(relx=1.0, rely=0.5, anchor="e")

        overlay = tk.Frame(banner, bg=colores.BG_BANNER)
        overlay.place(x=28, y=20)

        tk.Label(
            overlay,
            text="TIENDA DE ROPA TEXTIL • BÁSICOS & TÉRMICOS",
            font=("Segoe UI", 8, "bold"),
            fg=colores.FG_BANNER_TEXTO,
            bg=colores.BG_BANNER,
        ).pack(anchor="w")

        tk.Label(
            overlay,
            text="OFERTAS\nEXCLUSIVAS",
            font=("Segoe UI", 20, "bold"),
            fg=colores.FG_BANNER_TITULO,
            bg=colores.BG_BANNER,
            justify="left",
        ).pack(anchor="w", pady=(4, 4))

        tk.Label(
            overlay,
            text="Prendas térmicas, algodón y licra con descuentos por volumen.",
            font=FUENTE,
            fg=colores.FG_BANNER_TEXTO,
            bg=colores.BG_BANNER,
        ).pack(anchor="w", pady=(0, 10))

        btn_cta = tk.Button(
            overlay,
            text="Comprar ahora",
            font=FUENTE_BOTON,
            bg=colores.ACCENT_PINK,
            fg="#FFFFFF",
            activebackground=colores.ACCENT_PINK_HOVER,
            activeforeground="#FFFFFF",
            relief="flat",
            padx=16,
            pady=5,
            cursor="hand2",
            command=lambda: (self._filtrar_categoria(None), self.desplazar_a(0.36)),
        )
        btn_cta.pack(anchor="w")
        btn_cta.bind("<Enter>", lambda e: btn_cta.configure(bg=colores.ACCENT_PINK_HOVER))
        btn_cta.bind("<Leave>", lambda e: btn_cta.configure(bg=colores.ACCENT_PINK))

        dots = tk.Frame(banner, bg=colores.BG_BANNER)
        dots.place(relx=0.97, rely=0.5, anchor="center")
        for c in ("#FFFFFF", "#E6A9C3", "#E6A9C3"):
            tk.Label(dots, text="●", font=("Segoe UI", 8), fg=c, bg=colores.BG_BANNER).pack(pady=1)

    def _construir_categorias(self, parent):
        sec = tk.Frame(parent, bg=colores.BG_VENTANA, padx=4, pady=2)
        sec.pack(fill="x", pady=(0, 14))

        cab = tk.Frame(sec, bg=colores.BG_VENTANA)
        cab.pack(fill="x", pady=(0, 8))

        tk.Label(
            cab,
            text="Categorías",
            font=("Segoe UI", 13, "bold"),
            fg=colores.TEXTO_TITULO,
            bg=colores.BG_VENTANA,
        ).pack(side="left")

        btn_all = tk.Button(
            cab,
            text="Ver todo",
            font=FUENTE,
            bg=colores.BG_TARJETA,
            fg=colores.TEXTO_MUTED,
            activebackground=colores.ACCENT_PINK_SOFT,
            relief="solid",
            bd=1,
            highlightbackground=colores.BORDE_SUAVE,
            padx=10,
            pady=2,
            cursor="hand2",
            command=lambda: self._filtrar_categoria(None),
        )
        btn_all.pack(side="right")

        grid = tk.Frame(sec, bg=colores.BG_VENTANA)
        grid.pack(fill="x")

        for idx, cat in enumerate(CATEGORIAS_TIENDA):
            grid.columnconfigure(idx, weight=1, uniform="catbox")
            col_f = tk.Frame(grid, bg=colores.BG_VENTANA)
            col_f.grid(row=0, column=idx, padx=4, sticky="nsew")

            tile = tk.Frame(
                col_f,
                bg=cat["color"],
                height=82,
                highlightbackground=cat["color"],
                highlightthickness=2,
                cursor="hand2",
            )
            tile.pack(fill="x")
            tile.pack_propagate(False)
            self._tarjetas_cat[cat["clave"]] = tile

            ico = cargar_icono_categoria(cat["icono"], cat["color"], 44, 44)
            if ico:
                lbl_i = tk.Label(tile, image=ico, bg=cat["color"], bd=0, cursor="hand2")
            else:
                lbl_i = tk.Label(tile, text=cat["emoji"], font=("Segoe UI", 22), bg=cat["color"], cursor="hand2")
            lbl_i.place(relx=0.5, rely=0.5, anchor="center")

            lbl_t = tk.Label(
                col_f,
                text=cat["titulo"],
                font=("Segoe UI", 8, "bold"),
                bg=colores.BG_VENTANA,
                fg=colores.TEXTO_CUERPO,
                justify="center",
                cursor="hand2",
            )
            lbl_t.pack(pady=(5, 0))

            clave = cat["clave"]
            for w in (col_f, tile, lbl_i, lbl_t):
                w.bind("<Button-1>", lambda e, c=clave: self._filtrar_categoria(c))

    def _filtrar_categoria(self, categoria: str | None):
        if categoria is not None and self.categoria_activa == categoria:
            self.categoria_activa = None
        else:
            self.categoria_activa = categoria

        for cat in CATEGORIAS_TIENDA:
            tile = self._tarjetas_cat.get(cat["clave"])
            if tile:
                borde = colores.ACCENT_PINK if self.categoria_activa == cat["clave"] else cat["color"]
                tile.configure(highlightbackground=borde)

        self._renderizar_tarjetas()

    def _construir_catalogo_visual(self, parent):
        sec = tk.Frame(
            parent,
            bg=colores.BG_SECCION_PRODUCTOS,
            padx=12,
            pady=12,
            highlightbackground=colores.BORDE_SUAVE,
            highlightthickness=1,
        )
        sec.pack(fill="x", padx=4, pady=(0, 12))

        cab = tk.Frame(sec, bg=colores.BG_SECCION_PRODUCTOS)
        cab.pack(fill="x", pady=(0, 8))

        self.lbl_titulo_cat = tk.Label(
            cab,
            text="Catálogo de Prendas",
            font=("Segoe UI", 13, "bold"),
            fg=colores.TEXTO_TITULO,
            bg=colores.BG_SECCION_PRODUCTOS,
        )
        self.lbl_titulo_cat.pack(side="left")

        btn_ver = tk.Button(
            cab,
            text="Ver todo",
            font=FUENTE,
            bg=colores.BG_TARJETA,
            fg=colores.TEXTO_MUTED,
            activebackground=colores.ACCENT_PINK_SOFT,
            relief="solid",
            bd=1,
            highlightbackground=colores.BORDE_SUAVE,
            padx=10,
            pady=2,
            cursor="hand2",
            command=lambda: (self.var_busqueda.set(""), self._filtrar_categoria(None)),
        )
        btn_ver.pack(side="right")

        self.lbl_conteo_cat = tk.Label(
            cab,
            text="",
            font=("Segoe UI", 8),
            fg=colores.TEXTO_MUTED,
            bg=colores.BG_SECCION_PRODUCTOS,
        )
        self.lbl_conteo_cat.pack(side="right", padx=(0, 10))

        self.frame_grilla_prendas = tk.Frame(sec, bg=colores.BG_SECCION_PRODUCTOS)
        self.frame_grilla_prendas.pack(fill="x")
        for c in range(3):
            self.frame_grilla_prendas.columnconfigure(c, weight=1, uniform="prendacard")

        self.box_sin_resultados = tk.Frame(self.frame_grilla_prendas, bg=colores.BG_TARJETA, pady=22, padx=16)
        tk.Label(
            self.box_sin_resultados,
            text="No hay prendas en esta vista con el filtro actual.",
            font=FUENTE_NEGRILLA,
            fg=colores.TEXTO_MUTED,
            bg=colores.BG_TARJETA,
        ).pack()

        self.frame_paginacion = tk.Frame(sec, bg=colores.BG_SECCION_PRODUCTOS)
        self.btn_cargar_mas = tk.Button(
            self.frame_paginacion,
            text="Cargar más prendas",
            font=FUENTE_BOTON,
            bg=colores.BTN_AZUL_BG,
            fg=colores.BTN_AZUL_FG,
            activebackground=colores.BTN_AZUL_HOVER,
            activeforeground=colores.BTN_AZUL_FG,
            relief="flat",
            padx=18,
            pady=6,
            cursor="hand2",
            command=self._cargar_mas_prendas,
        )
        self.btn_cargar_mas.pack(pady=(8, 2))
        self.btn_cargar_mas.bind("<Enter>", lambda e: self.btn_cargar_mas.configure(bg=colores.BTN_AZUL_HOVER))
        self.btn_cargar_mas.bind("<Leave>", lambda e: self.btn_cargar_mas.configure(bg=colores.BTN_AZUL_BG))

    def _construir_selector_rapido(self, parent):
        """Mantiene los controles directos de cliente, prenda y cantidad intactos."""
        tarjeta = crear_tarjeta(parent, "Selección rápida de cliente y prenda")
        tarjeta.pack(fill="x", padx=4, pady=(0, 8))

        crear_etiqueta(tarjeta, "Cliente:").pack(anchor="w")
        self.cmb_cliente = ttk.Combobox(tarjeta, state="readonly", width=46, font=FUENTE)
        self.cmb_cliente.pack(fill="x", pady=(2, 8))
        self.cmb_cliente.bind("<<ComboboxSelected>>", lambda evento: self.seleccionar_cliente())

        crear_etiqueta(tarjeta, "Prenda:").pack(anchor="w")
        self.cmb_prenda = ttk.Combobox(tarjeta, state="readonly", width=46, font=FUENTE)
        self.cmb_prenda.pack(fill="x", pady=(2, 8))

        fila = tk.Frame(tarjeta, bg=colores.BG_TARJETA)
        fila.pack(fill="x")
        crear_etiqueta(fila, "Cantidad:").pack(side="left")
        self.txt_cantidad = tk.Entry(fila, font=FUENTE, width=8)
        self.txt_cantidad.insert(0, "1")
        self.txt_cantidad.pack(side="left", padx=8)
        crear_boton(fila, "Agregar al carro", self.agregar, "VERDE").pack(side="right")

    def _crear_tarjeta_pool(self) -> dict:
        """Crea una tarjeta de producto reutilizable para el pool visual."""
        card = tk.Frame(
            self.frame_grilla_prendas,
            bg=colores.BG_TARJETA,
            padx=10,
            pady=8,
            highlightbackground=colores.BORDE_TARJETA,
            highlightthickness=1,
        )

        img_box = tk.Frame(card, bg="#F6F4F5", height=118)
        img_box.pack(fill="x")
        img_box.pack_propagate(False)

        lbl_img = tk.Label(img_box, bg="#F6F4F5", bd=0, cursor="hand2")
        lbl_img.place(relx=0.5, rely=0.5, anchor="center")

        lbl_badge_tipo = tk.Label(
            img_box,
            text="",
            font=("Segoe UI", 7, "bold"),
            bg=colores.ACCENT_PINK,
            fg="#FFFFFF",
            padx=6,
            pady=1,
        )

        lbl_badge_stock = tk.Label(
            img_box,
            text="",
            font=("Segoe UI", 7, "bold"),
            padx=6,
            pady=1,
            highlightbackground=colores.BORDE_SUAVE,
            highlightthickness=1,
        )
        lbl_badge_stock.place(relx=1.0, x=-6, y=6, anchor="ne")

        lbl_nom = tk.Label(
            card,
            text="",
            font=FUENTE_NEGRILLA,
            fg=colores.TEXTO_TITULO,
            bg=colores.BG_TARJETA,
            anchor="w",
            justify="left",
            wraplength=195,
            height=2,
            cursor="hand2",
        )
        lbl_nom.pack(fill="x", pady=(6, 2))

        lbl_detalle = tk.Label(
            card,
            text="",
            font=("Segoe UI", 8),
            fg=colores.TEXTO_MUTED,
            bg=colores.BG_TARJETA,
            anchor="w",
            wraplength=195,
        )
        lbl_detalle.pack(fill="x", pady=(0, 6))

        pie = tk.Frame(card, bg=colores.BG_TARJETA)
        pie.pack(fill="x", side="bottom")

        lbl_precio = tk.Label(
            pie,
            text="",
            font=("Segoe UI", 10, "bold"),
            fg=colores.TEXTO_TITULO,
            bg=colores.BG_TARJETA,
        )
        lbl_precio.pack(side="left")

        slot = {
            "card": card,
            "lbl_img": lbl_img,
            "lbl_badge_tipo": lbl_badge_tipo,
            "lbl_badge_stock": lbl_badge_stock,
            "lbl_nom": lbl_nom,
            "lbl_detalle": lbl_detalle,
            "lbl_precio": lbl_precio,
            "btn_add": None,
            "idx_lista": -1,
            "sin_stock": False,
            "ultimo_estado": None,
        }

        btn_add = tk.Button(
            pie,
            text="+ Agregar",
            font=("Segoe UI", 8, "bold"),
            bg=colores.ACCENT_PINK,
            fg="#FFFFFF",
            activebackground=colores.ACCENT_PINK_HOVER,
            activeforeground="#FFFFFF",
            relief="flat",
            padx=10,
            pady=4,
            cursor="hand2",
            command=lambda s=slot: self._agregar_desde_tarjeta(s["idx_lista"]),
        )
        btn_add.pack(side="right")
        slot["btn_add"] = btn_add

        btn_add.bind(
            "<Enter>",
            lambda e, s=slot: s["btn_add"].configure(bg=colores.ACCENT_PINK_HOVER) if not s["sin_stock"] else None,
        )
        btn_add.bind(
            "<Leave>",
            lambda e, s=slot: s["btn_add"].configure(bg=colores.ACCENT_PINK) if not s["sin_stock"] else None,
        )

        for w_sel in (lbl_img, lbl_nom):
            w_sel.bind(
                "<Button-1>",
                lambda e, s=slot: self.cmb_prenda.current(s["idx_lista"]) if s["idx_lista"] >= 0 else None,
            )

        card.bind("<Enter>", lambda e, c=card: c.configure(highlightbackground=colores.ACCENT_PINK))
        card.bind("<Leave>", lambda e, c=card: c.configure(highlightbackground=colores.BORDE_TARJETA))

        return slot

    def _actualizar_tarjeta(self, slot: dict, pos: int, idx_lista: int, prenda):
        """Actualiza los datos de una tarjeta reutilizada del pool."""
        fila = pos // 3
        col = pos % 3
        card = slot["card"]
        info_grid = card.grid_info()
        if not info_grid or int(info_grid.get("row", -1)) != fila or int(info_grid.get("column", -1)) != col:
            card.grid(row=fila, column=col, padx=5, pady=5, sticky="nsew")

        disp = prenda.stock - self.venta.cantidad_de(prenda.codigo)
        sin_stock = disp <= 0
        precio = prenda.calcular_precio_final()
        tipo = prenda.obtener_tipo()
        estado = (prenda.codigo, prenda.descripcion, prenda.detalle(), precio, disp, tipo, idx_lista)

        if slot["ultimo_estado"] == estado:
            return

        slot["idx_lista"] = idx_lista
        slot["sin_stock"] = sin_stock
        slot["ultimo_estado"] = estado

        foto = cargar_imagen_prenda(prenda, 120, 110, "#F6F4F5")
        if foto:
            slot["lbl_img"].configure(image=foto, text="")
        else:
            slot["lbl_img"].configure(image="", text="👕", font=("Segoe UI", 28))

        if tipo == "Térmica" or disp >= 15:
            slot["lbl_badge_tipo"].configure(text="HOT" if disp >= 15 else "TÉRMICA")
            slot["lbl_badge_tipo"].place(x=6, y=6)
        else:
            slot["lbl_badge_tipo"].place_forget()

        slot["lbl_badge_stock"].configure(
            text="Agotado" if sin_stock else f"Disp.: {disp}",
            bg=colores.BTN_ROSA_BG if sin_stock else "#FFFFFF",
            fg=colores.BTN_ROSA_FG if sin_stock else colores.TEXTO_CUERPO,
        )

        slot["lbl_nom"].configure(text=prenda.descripcion)
        slot["lbl_detalle"].configure(text=f"{prenda.codigo} • {prenda.detalle()}")
        slot["lbl_precio"].configure(text=formato_clp(precio))

        slot["btn_add"].configure(
            text="+ Agregar" if not sin_stock else "Agotado",
            bg=colores.ACCENT_PINK if not sin_stock else colores.BG_PANEL_SUAVE,
            fg="#FFFFFF" if not sin_stock else colores.TEXTO_MUTED,
            cursor="hand2" if not sin_stock else "arrow",
            state="normal" if not sin_stock else "disabled",
        )

    def _renderizar_tarjetas(self):
        if not hasattr(self, "frame_grilla_prendas"):
            return

        termino = self.var_busqueda.get().strip().lower()
        filtro_actual = (self.categoria_activa, termino)
        if filtro_actual != self._ultimo_filtro:
            self._limite_mostrado = self.TAMANO_PAGINA
            self._ultimo_filtro = filtro_actual

        filtradas = []
        for idx, p in enumerate(self.lista_prendas):
            cat_p = obtener_categoria_visual(p)
            if self.categoria_activa and cat_p != self.categoria_activa:
                continue
            if termino:
                texto = f"{p.codigo} {p.nombre} {p.talla} {p.detalle()} {cat_p}".lower()
                texto = texto.replace("licra", "licra licre").replace("térmica", "térmica termica termina")
                if termino not in texto:
                    continue
            filtradas.append((idx, p))

        self._filtradas_actuales = filtradas
        visibles = filtradas[: self._limite_mostrado]

        titulo = f"Catálogo • {self.categoria_activa}" if self.categoria_activa else "Catálogo de Prendas"
        self.lbl_titulo_cat.config(text=titulo)
        if len(visibles) < len(filtradas):
            self.lbl_conteo_cat.config(text=f"Mostrando {len(visibles)} de {len(filtradas)} prendas")
        else:
            self.lbl_conteo_cat.config(text=f"{len(filtradas)} prendas")

        if not filtradas:
            for slot in self._pool_tarjetas:
                slot["card"].grid_remove()
            self.box_sin_resultados.grid(row=0, column=0, columnspan=3, sticky="ew")
            self.frame_paginacion.pack_forget()
            self._programar_scrollregion()
            return

        self.box_sin_resultados.grid_remove()

        for pos, (idx_lista, p) in enumerate(visibles):
            if pos >= len(self._pool_tarjetas):
                self._pool_tarjetas.append(self._crear_tarjeta_pool())
            self._actualizar_tarjeta(self._pool_tarjetas[pos], pos, idx_lista, p)

        for slot in self._pool_tarjetas[len(visibles):]:
            slot["card"].grid_remove()

        restantes = len(filtradas) - len(visibles)
        if restantes > 0:
            siguiente = min(self.TAMANO_PAGINA, restantes)
            self.btn_cargar_mas.configure(text=f"Cargar {siguiente} más (quedan {restantes})")
            self.frame_paginacion.pack(fill="x")
        else:
            self.frame_paginacion.pack_forget()

        self._programar_scrollregion()

    def _agregar_desde_tarjeta(self, indice: int):
        """Selecciona la prenda en el combo y ejecuta la acción intacta agregar()."""
        if 0 <= indice < len(self.lista_prendas):
            self.cmb_prenda.current(indice)
            self.agregar()

    # ------------------------------------------------------------------
    # MÉTODOS FUNCIONALES ORIGINALES (INTACTOS)
    # ------------------------------------------------------------------
    def refrescar(self):
        """Actualiza las listas, tarjetas visuales y totales con los datos actuales de la tienda."""
        self.lista_clientes = self.ctrl_clientes.clientes
        self.cmb_cliente["values"] = [f"{c.nombre} (RUT {c.rut})" for c in self.lista_clientes]
        indice = next((i for i, c in enumerate(self.lista_clientes) if c.rut == self.venta.cliente_rut), -1)
        if indice >= 0:
            self.cmb_cliente.current(indice)
        else:
            self.cmb_cliente.set("")

        self.lista_prendas = self.ctrl_inventario.prendas
        anterior = self.cmb_prenda.current()
        self.cmb_prenda["values"] = [
            f"{p.codigo} | {p.descripcion} | {formato_clp(p.calcular_precio_final())} | "
            f"Disp.: {p.stock - self.venta.cantidad_de(p.codigo)}"
            for p in self.lista_prendas
        ]
        if 0 <= anterior < len(self.lista_prendas):
            self.cmb_prenda.current(anterior)
        elif self.lista_prendas:
            self.cmb_prenda.current(0)
        else:
            self.cmb_prenda.set("")

        llenar_tabla(self.tabla, [
            (str(i), (d.codigo, d.descripcion, d.cantidad, formato_clp(d.subtotal)))
            for i, d in enumerate(self.venta.detalles)
        ])

        total_items = sum(d.cantidad for d in self.venta.detalles)
        self.lbl_resumen_carro.config(text="1 prenda" if total_items == 1 else f"{total_items} prendas")
        if self.al_actualizar_carrito is not None:
            self.al_actualizar_carrito(total_items)

        self.lbl_subtotal.config(text=f"Subtotal: {formato_clp(self.venta.calcular_subtotal())}")
        self.lbl_descuento.config(text=f"Descuento cliente frecuente: -{formato_clp(self.venta.calcular_descuento())}")
        self.lbl_iva.config(text=f"IVA incluido (19%): {formato_clp(self.venta.calcular_iva())}")
        self.lbl_total.config(text=f"TOTAL: {formato_clp(self.venta.calcular_total())}")

        self._renderizar_tarjetas()

    def seleccionar_cliente(self):
        indice = self.cmb_cliente.current()
        if indice >= 0:
            self.ctrl.asignar_cliente(self.venta, self.lista_clientes[indice].rut)
            self.refrescar()

    def cambiar_medio_pago(self):
        self.lbl_dato_pago.config(text=ETIQUETAS_PAGO[self.medio_pago.get()])
        self.txt_dato_pago.delete(0, tk.END)

    def agregar(self):
        indice = self.cmb_prenda.current()
        if indice < 0:
            messagebox.showwarning("Atención", "Seleccione una prenda.")
            return
        try:
            self.ctrl.agregar_prenda(self.venta, self.lista_prendas[indice].codigo, self.txt_cantidad.get())
        except SinStockException as error:
            messagebox.showwarning("Sin stock", str(error))
            return
        except ValueError as error:
            messagebox.showerror("Dato inválido", str(error))
            return
        self.txt_cantidad.delete(0, tk.END)
        self.txt_cantidad.insert(0, "1")
        self.refrescar()

    def quitar(self):
        fila = fila_seleccionada(self.tabla)
        if fila is None:
            messagebox.showinfo("Atención", "Seleccione una prenda del carro.")
            return
        self.ctrl.quitar_detalle(self.venta, int(fila))
        self.refrescar()

    def vaciar(self):
        if self.venta.detalles and messagebox.askyesno("Vaciar carro", "¿Desea quitar todas las prendas del carro?"):
            self.ctrl.vaciar(self.venta)
            self.refrescar()

    def cobrar(self):
        try:
            medio_pago = self.ctrl.crear_medio_pago(self.medio_pago.get(), self.txt_dato_pago.get())
            self.ctrl.registrar_venta(self.venta, medio_pago)
        except SinStockException as error:
            messagebox.showwarning("Sin stock", str(error))
            self.refrescar()
            return
        except PagoRechazadoException as error:
            messagebox.showerror("Pago rechazado", str(error))
            return
        except ValueError as error:
            messagebox.showerror("Dato inválido", str(error))
            return

        mostrar_boleta(self, self.venta)
        self.venta = self.ctrl.nueva_venta(self.empleado)
        self.txt_dato_pago.delete(0, tk.END)
        self.refrescar()
