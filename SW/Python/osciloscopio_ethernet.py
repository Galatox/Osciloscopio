#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
URJC - DCSE: Osciloscopio y Generador de Funciones por Ethernet TCP/IP
Plataforma: Zybo Z7-10 (lwIP TCP Server + DAC Segmentado + MAV + f_estimator + FIR HW)
"""

import sys
import socket
import threading
import queue
import numpy as np

from PyQt5 import QtWidgets, QtCore
import pyqtgraph as pg

IP_ZYBO_DEFECTO = "192.168.1.10"
PUERTO_DEFECTO = 7

TAMANO_BUFFER = 8192
VENTANA_VISIBLE_DEFECTO = 4096
COLA_MAXIMA = 262144
BYTES_RECV = 65536

NIVEL_TRIGGER_DEFECTO = 1.65
V_REF = 3.3
RESOLUCION = 4095.0

# Niveles de zoom tipo osciloscopio
PASOS_ZOOM_V = [2.0, 1.5, 1.0, 0.5, 0.25, 0.1]          # Semi-amplitud en voltios respecto al centro
PASOS_ZOOM_H = [8192, 4096, 2048, 1024, 512, 256, 128]   # Muestras visibles en el eje X


def buscar_indice_trigger_movil(senal, nivel, flanco="subida"):
    """
    Busca el último cruce de nivel con un trigger móvil de umbral único.
    - 'subida': pasa de < nivel a >= nivel.
    - 'bajada': pasa de > nivel a <= nivel.
    """
    if senal.shape[0] < 2:
        return None

    if flanco == "bajada":
        cruces = np.where((senal[:-1] > nivel) & (senal[1:] <= nivel))[0]
    else:
        cruces = np.where((senal[:-1] < nivel) & (senal[1:] >= nivel))[0]

    if cruces.size > 0:
        return int(cruces[-1]) + 1
    return None


class ClienteEthernet(QtCore.QObject):
    """Hilo dedicado a la recepción TCP continua y envío de comandos de control."""
    estado_conexion = QtCore.pyqtSignal(bool, str)

    def __init__(self, cola_destino):
        super().__init__()
        self.sock = None
        self.ejecutando = False
        self.hilo = None
        self.lock_tx = threading.Lock()
        self.cola_destino = cola_destino

    def conectar(self, ip, puerto):
        try:
            self.desconectar(emitir=False)
            self.sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            self.sock.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 524288)
            self.sock.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
            self.sock.settimeout(2.0)
            self.sock.connect((ip, puerto))
            self.sock.settimeout(0.25)
            self.ejecutando = True
            self.hilo = threading.Thread(target=self._bucle_recepcion, daemon=True)
            self.hilo.start()
            self.estado_conexion.emit(True, f"Conectado a {ip}:{puerto}")
            return True
        except Exception as e:
            self.estado_conexion.emit(False, f"Error TCP: {e}")
            return False

    def desconectar(self, emitir=True):
        self.ejecutando = False
        sock = self.sock
        self.sock = None
        if sock:
            try:
                sock.shutdown(socket.SHUT_RDWR)
            except Exception:
                pass
            try:
                sock.close()
            except Exception:
                pass
        if emitir:
            self.estado_conexion.emit(False, "Desconectado")

    def enviar_comando(self, cmd_str):
        if self.ejecutando and self.sock:
            with self.lock_tx:
                try:
                    self.sock.sendall(cmd_str.encode("ascii"))
                except Exception as e:
                    self.estado_conexion.emit(False, f"Error TX: {e}")

    def _push_muestra(self, item):
        try:
            self.cola_destino.put_nowait(item)
        except queue.Full:
            try:
                self.cola_destino.get_nowait()
                self.cola_destino.put_nowait(item)
            except queue.Empty:
                pass

    def _bucle_recepcion(self):
        buffer_rx = ""
        while self.ejecutando and self.sock:
            try:
                datos = self.sock.recv(BYTES_RECV)
                if not datos:
                    if self.ejecutando:
                        self.desconectar()
                    break

                buffer_rx += datos.decode("ascii", errors="ignore")
                if len(buffer_rx) > 2000000:
                    ultimo_nl = buffer_rx.rfind("\n")
                    buffer_rx = buffer_rx[ultimo_nl + 1:] if ultimo_nl != -1 else ""

                while "\n" in buffer_rx:
                    linea, buffer_rx = buffer_rx.split("\n", 1)
                    linea = linea.strip()
                    if not linea:
                        continue

                    partes = linea.split(",")
                    if partes[0] == "D" and len(partes) >= 5:
                        dac_raw = float(partes[1])
                        adc_raw = float(partes[2])
                        mav_raw = float(partes[3])

                        if len(partes) >= 6:
                            fir_raw = float(partes[4])
                            freq_val = float(partes[5])
                        else:
                            fir_raw = adc_raw
                            freq_val = float(partes[4])

                        freq_hz = freq_val / 100.0 if "." not in str(freq_val) else freq_val

                        v_dac = (dac_raw / RESOLUCION) * V_REF
                        v_adc = (adc_raw / RESOLUCION) * V_REF
                        v_mav = (mav_raw / RESOLUCION) * V_REF
                        v_fir = (fir_raw / RESOLUCION) * V_REF

                        self._push_muestra((v_dac, v_adc, v_mav, v_fir, freq_hz))
            except socket.timeout:
                continue
            except OSError:
                if self.ejecutando:
                    self.desconectar()
                break
            except Exception:
                continue


class VentanaOsciloscopioEthernet(QtWidgets.QMainWindow):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("URJC DCSE - Osciloscopio & Generador Ethernet (Zybo Z7-10)")
        self.resize(1260, 780)

        self.en_marcha = True
        self.offset_vertical = 0.0
        self.desplazamiento_horizontal = 0
        self.idx_zoom_v = 0
        self.idx_zoom_h = 1  # Empieza en 4096 muestras visibles
        self.ventana_visible = PASOS_ZOOM_H[self.idx_zoom_h]
        self.cola_muestras = queue.Queue(maxsize=COLA_MAXIMA)

        self.cliente_eth = ClienteEthernet(self.cola_muestras)
        self.cliente_eth.estado_conexion.connect(self._actualizar_estado)

        self.buffer_dac = np.zeros(TAMANO_BUFFER)
        self.buffer_adc = np.zeros(TAMANO_BUFFER)
        self.buffer_mav = np.zeros(TAMANO_BUFFER)
        self.buffer_fir = np.zeros(TAMANO_BUFFER)
        self.ultima_freq = 0.0

        self._iniciar_ui()

        self.timer_plot = QtCore.QTimer()
        self.timer_plot.timeout.connect(self._actualizar_grafica)
        self.timer_plot.start(40)

    def _iniciar_ui(self):
        widget_central = QtWidgets.QWidget()
        self.setCentralWidget(widget_central)
        layout_principal = QtWidgets.QHBoxLayout(widget_central)

        scroll = QtWidgets.QScrollArea()
        scroll.setWidgetResizable(True)
        scroll.setFixedWidth(355)
        panel_lateral = QtWidgets.QWidget()
        layout_lat = QtWidgets.QVBoxLayout(panel_lateral)
        scroll.setWidget(panel_lateral)

        # 1. Conexión Ethernet TCP/IP y RUN/STOP
        grupo_eth = QtWidgets.QGroupBox("1. Conexión Ethernet (lwIP TCP)")
        layout_eth = QtWidgets.QFormLayout(grupo_eth)

        self.txt_ip = QtWidgets.QLineEdit(IP_ZYBO_DEFECTO)
        self.spin_puerto = QtWidgets.QSpinBox()
        self.spin_puerto.setRange(1, 65535)
        self.spin_puerto.setValue(PUERTO_DEFECTO)

        self.btn_conectar = QtWidgets.QPushButton("Conectar a Zybo")
        self.btn_conectar.clicked.connect(self._toggle_conexion)

        self.btn_run_stop = QtWidgets.QPushButton("STOP (Congelar)")
        self.btn_run_stop.setCheckable(True)
        self.btn_run_stop.setStyleSheet(
            "background-color: #2e7d32; color: white; font-weight: bold; padding: 6px;"
        )
        self.btn_run_stop.clicked.connect(self._toggle_run_stop)

        self.lbl_estado = QtWidgets.QLabel("Desconectado")
        self.lbl_estado.setStyleSheet("color: #f44336; font-weight: bold;")

        layout_eth.addRow("IP Zybo:", self.txt_ip)
        layout_eth.addRow("Puerto TCP:", self.spin_puerto)
        layout_eth.addRow(self.btn_conectar)
        layout_eth.addRow(self.btn_run_stop)
        layout_eth.addRow(self.lbl_estado)
        layout_lat.addWidget(grupo_eth)

        # 2. Control del Generador Segmentado y Filtro FIR
        grupo_gen = QtWidgets.QGroupBox("2. Generador DAC & Filtro FIR (HW)")
        layout_gen = QtWidgets.QVBoxLayout(grupo_gen)

        layout_gen.addWidget(QtWidgets.QLabel("Sección de RAM activa en el DAC:"))
        self.combo_onda = QtWidgets.QComboBox()
        self.combo_onda.addItem("0: Seno ", 0)
        self.combo_onda.addItem("1: Triángulo ", 1)
        self.combo_onda.addItem("2: Rampa ", 2)
        self.combo_onda.addItem("3: Seno Ruidoso ", 3)
        layout_gen.addWidget(self.combo_onda)

        caja_freq = QtWidgets.QHBoxLayout()
        caja_freq.addWidget(QtWidgets.QLabel("Frecuencia (Hz):"))
        self.spin_freq_gen = QtWidgets.QSpinBox()
        self.spin_freq_gen.setRange(10, 500000)
        self.spin_freq_gen.setValue(100)
        self.spin_freq_gen.setSingleStep(50)
        caja_freq.addWidget(self.spin_freq_gen)
        layout_gen.addLayout(caja_freq)

       

        self.btn_aplicar_hw = QtWidgets.QPushButton("Aplicar Cambios en Zybo")
        self.btn_aplicar_hw.setStyleSheet(
            "background-color: #1976d2; color: white; font-weight: bold; padding: 6px;"
        )
        self.btn_aplicar_hw.clicked.connect(self._enviar_configuracion_hw)
        layout_gen.addWidget(self.btn_aplicar_hw)
        layout_lat.addWidget(grupo_gen)

        # 3. Estimador de Frecuencia Hardware
        grupo_freq = QtWidgets.QGroupBox("3. Frecuencia Estimada (HW)")
        layout_freq = QtWidgets.QVBoxLayout(grupo_freq)

        self.lbl_freq_val = QtWidgets.QLabel("---.-- Hz")
        self.lbl_freq_val.setAlignment(QtCore.Qt.AlignCenter)
        self.lbl_freq_val.setStyleSheet(
            "font-size: 20px; font-weight: bold; color: #e040fb; "
            "background-color: #212121; border: 1px solid #424242; "
            "border-radius: 4px; padding: 6px;"
        )
        self.lbl_periodo_val = QtWidgets.QLabel("Período (T): ---.-- ms")
        self.lbl_periodo_val.setAlignment(QtCore.Qt.AlignCenter)
        self.lbl_periodo_val.setStyleSheet("font-size: 12px; color: #b0bec5;")

        layout_freq.addWidget(self.lbl_freq_val)
        layout_freq.addWidget(self.lbl_periodo_val)
        layout_lat.addWidget(grupo_freq)

        # 4. Lecturas de Tensión
        grupo_datos = QtWidgets.QGroupBox("4. Medidas Instantáneas")
        layout_datos = QtWidgets.QVBoxLayout(grupo_datos)

        self.lbl_adc_val = QtWidgets.QLabel("ADC (Crudo): --- V")
        self.lbl_adc_val.setStyleSheet("font-weight: bold; color: #00e5ff;")
        self.lbl_mav_val = QtWidgets.QLabel("MAV (Promedio): --- V")
        self.lbl_mav_val.setStyleSheet("font-weight: bold; color: #76ff03;")
        self.lbl_fir_val = QtWidgets.QLabel("FIR (Filtrada): --- V")
        self.lbl_fir_val.setStyleSheet("font-weight: bold; color: #ff4081;")

        layout_datos.addWidget(self.lbl_adc_val)
        layout_datos.addWidget(self.lbl_mav_val)
        layout_datos.addWidget(self.lbl_fir_val)
        layout_lat.addWidget(grupo_datos)

        # 5. Controles de Osciloscopio (Posición + Zoom V/H), Canales y Trigger
        grupo_vis = QtWidgets.QGroupBox("5. Escala Osciloscopio, Canales y Trigger")
        layout_vis = QtWidgets.QVBoxLayout(grupo_vis)

        # Posición Vertical (Offset V)
        fila_vert = QtWidgets.QHBoxLayout()
        self.btn_ajustar_vertical = QtWidgets.QPushButton("Pos. Vertical (+0.25 V)")
        self.btn_ajustar_vertical.clicked.connect(self._ajustar_vertical)
        self.spin_offset_v = QtWidgets.QDoubleSpinBox()
        self.spin_offset_v.setRange(-5.0, 5.0)
        self.spin_offset_v.setDecimals(2)
        self.spin_offset_v.setSingleStep(0.25)
        self.spin_offset_v.setValue(0.0)
        self.spin_offset_v.valueChanged.connect(self._on_offset_vertical_cambiado)
        fila_vert.addWidget(self.btn_ajustar_vertical)
        fila_vert.addWidget(self.spin_offset_v)

        # Posición Horizontal (Desplazamiento en muestras)
        fila_horiz = QtWidgets.QHBoxLayout()
        self.btn_ajustar_horizontal = QtWidgets.QPushButton("Pos. Horizontal (+256)")
        self.btn_ajustar_horizontal.clicked.connect(self._ajustar_horizontal)
        self.spin_offset_h = QtWidgets.QSpinBox()
        self.spin_offset_h.setRange(-4096, 4096)
        self.spin_offset_h.setSingleStep(256)
        self.spin_offset_h.setValue(0)
        self.spin_offset_h.valueChanged.connect(self._on_offset_horizontal_cambiado)
        fila_horiz.addWidget(self.btn_ajustar_horizontal)
        fila_horiz.addWidget(self.spin_offset_h)

        # Botones de Zoom Vertical (Volts/div)
        fila_zoom_v = QtWidgets.QHBoxLayout()
        self.btn_zoom_v_in = QtWidgets.QPushButton("Zoom V +")
        self.btn_zoom_v_out = QtWidgets.QPushButton("Zoom V -")
        self.lbl_zoom_v = QtWidgets.QLabel("±2.00 V")
        self.lbl_zoom_v.setAlignment(QtCore.Qt.AlignCenter)
        self.btn_zoom_v_in.clicked.connect(lambda: self._cambiar_zoom_vertical(1))
        self.btn_zoom_v_out.clicked.connect(lambda: self._cambiar_zoom_vertical(-1))
        fila_zoom_v.addWidget(self.btn_zoom_v_in)
        fila_zoom_v.addWidget(self.btn_zoom_v_out)
        fila_zoom_v.addWidget(self.lbl_zoom_v)

        # Botones de Zoom Horizontal (Muestras/pantalla)
        fila_zoom_h = QtWidgets.QHBoxLayout()
        self.btn_zoom_h_in = QtWidgets.QPushButton("Zoom H +")
        self.btn_zoom_h_out = QtWidgets.QPushButton("Zoom H -")
        self.lbl_zoom_h = QtWidgets.QLabel("4096 m")
        self.lbl_zoom_h.setAlignment(QtCore.Qt.AlignCenter)
        self.btn_zoom_h_in.clicked.connect(lambda: self._cambiar_zoom_horizontal(1))
        self.btn_zoom_h_out.clicked.connect(lambda: self._cambiar_zoom_horizontal(-1))
        fila_zoom_h.addWidget(self.btn_zoom_h_in)
        fila_zoom_h.addWidget(self.btn_zoom_h_out)
        fila_zoom_h.addWidget(self.lbl_zoom_h)

        self.btn_reset_ejes = QtWidgets.QPushButton("Auto / Reset Escalas y Posición")
        self.btn_reset_ejes.clicked.connect(self._reset_ajuste_vh)

        self.chk_adc = QtWidgets.QCheckBox("Mostrar ADC (Crudo)")
        self.chk_adc.setChecked(True)
        self.chk_adc.toggled.connect(lambda c: self.curva_adc.setVisible(c))

        self.chk_mav = QtWidgets.QCheckBox("Mostrar MAV (Hardware)")
        self.chk_mav.setChecked(True)
        self.chk_mav.toggled.connect(lambda c: self.curva_mav.setVisible(c))

        self.chk_fir = QtWidgets.QCheckBox("Mostrar FIR (Hardware)")
        self.chk_fir.setChecked(True)
        self.chk_fir.toggled.connect(lambda c: self.curva_fir.setVisible(c))

        self.chk_dac = QtWidgets.QCheckBox("Mostrar DAC (Referencia)")
        self.chk_dac.setChecked(False)
        self.chk_dac.toggled.connect(lambda c: self.curva_dac.setVisible(c))

        self.chk_trigger = QtWidgets.QCheckBox("Activar Trigger Móvil")
        self.chk_trigger.setChecked(True)
        self.chk_trigger.toggled.connect(self._on_trigger_cambiado)

        fila_flanco = QtWidgets.QHBoxLayout()
        fila_flanco.addWidget(QtWidgets.QLabel("Flanco:"))
        self.combo_flanco = QtWidgets.QComboBox()
        self.combo_flanco.addItem("Subida", "subida")
        self.combo_flanco.addItem("Bajada", "bajada")
        self.combo_flanco.currentIndexChanged.connect(self._on_trigger_cambiado)
        fila_flanco.addWidget(self.combo_flanco)

        fila_nivel = QtWidgets.QHBoxLayout()
        fila_nivel.addWidget(QtWidgets.QLabel("Nivel (V):"))
        self.spin_nivel_trig = QtWidgets.QDoubleSpinBox()
        self.spin_nivel_trig.setRange(0.0, V_REF)
        self.spin_nivel_trig.setDecimals(3)
        self.spin_nivel_trig.setSingleStep(0.05)
        self.spin_nivel_trig.setValue(NIVEL_TRIGGER_DEFECTO)
        self.spin_nivel_trig.valueChanged.connect(self._on_trigger_cambiado)
        fila_nivel.addWidget(self.spin_nivel_trig)

        self.slider_nivel_trig = QtWidgets.QSlider(QtCore.Qt.Horizontal)
        self.slider_nivel_trig.setRange(0, int(V_REF * 1000))
        self.slider_nivel_trig.setValue(int(NIVEL_TRIGGER_DEFECTO * 1000))
        self.slider_nivel_trig.valueChanged.connect(self._on_slider_cambiado)

        layout_vis.addLayout(fila_vert)
        layout_vis.addLayout(fila_horiz)
        layout_vis.addLayout(fila_zoom_v)
        layout_vis.addLayout(fila_zoom_h)
        layout_vis.addWidget(self.btn_reset_ejes)
        layout_vis.addWidget(self.chk_adc)
        layout_vis.addWidget(self.chk_mav)
        layout_vis.addWidget(self.chk_fir)
        layout_vis.addWidget(self.chk_dac)
        layout_vis.addWidget(self.chk_trigger)
        layout_vis.addLayout(fila_flanco)
        layout_vis.addLayout(fila_nivel)
        layout_vis.addWidget(self.slider_nivel_trig)
        layout_lat.addWidget(grupo_vis)

        layout_lat.addStretch()
        layout_principal.addWidget(scroll)

        vista_grafica = pg.GraphicsLayoutWidget()
        vista_grafica.setBackground("#181818")
        layout_principal.addWidget(vista_grafica)

        self.grafica = vista_grafica.addPlot(
            title="<b>Adquisición y Procesamiento en Tiempo Real (Ethernet TCP/IP)</b>"
        )
        self.grafica.setLabel("left", "Tensión", units="V")
        self.grafica.setLabel("bottom", "Muestras")
        self.grafica.showGrid(x=True, y=True, alpha=0.3)
        self.grafica.addLegend()

        self.curva_dac = self.grafica.plot(pen=pg.mkPen(color="#ff9800", width=1.5), name="DAC Ref")
        self.curva_dac.setVisible(False)
        self.curva_adc = self.grafica.plot(pen=pg.mkPen(color="#00e5ff", width=1.5), name="ADC (AD1)")
        self.curva_mav = self.grafica.plot(pen=pg.mkPen(color="#76ff03", width=2.0), name="MAV (HW)")
        self.curva_fir = self.grafica.plot(pen=pg.mkPen(color="#ff4081", width=2.5), name="FIR (HW)")

        self.linea_trigger = pg.InfiniteLine(
            angle=0,
            pos=self.spin_nivel_trig.value(),
            pen=pg.mkPen(color="#ffd54f", width=1.4, style=QtCore.Qt.DashLine),
            label="Trigger",
            labelOpts={"position": 0.02, "color": "#ffd54f"}
        )
        self.grafica.addItem(self.linea_trigger)
        self.linea_trigger.setVisible(self.chk_trigger.isChecked())
        self._aplicar_rango_vertical()

    def _aplicar_rango_vertical(self):
        span_v = PASOS_ZOOM_V[self.idx_zoom_v]
        centro = (V_REF / 2.0) + self.offset_vertical
        self.grafica.setYRange(centro - span_v, centro + span_v, padding=0.02)
        self.lbl_zoom_v.setText(f"±{span_v:.2f} V")

    def _cambiar_zoom_vertical(self, delta):
        nuevo_idx = max(0, min(len(PASOS_ZOOM_V) - 1, self.idx_zoom_v + delta))
        self.idx_zoom_v = nuevo_idx
        self._aplicar_rango_vertical()

    def _cambiar_zoom_horizontal(self, delta):
        nuevo_idx = max(0, min(len(PASOS_ZOOM_H) - 1, self.idx_zoom_h + delta))
        self.idx_zoom_h = nuevo_idx
        self.ventana_visible = PASOS_ZOOM_H[self.idx_zoom_h]
        self.lbl_zoom_h.setText(f"{self.ventana_visible} m")
        self._redibujar_desde_buffer()

    def _ajustar_vertical(self):
        nuevo_offset = self.spin_offset_v.value() + 0.25
        if nuevo_offset > 3.5:
            nuevo_offset = -1.0
        self.spin_offset_v.setValue(nuevo_offset)

    def _on_offset_vertical_cambiado(self, valor):
        self.offset_vertical = float(valor)
        self._aplicar_rango_vertical()
        self._redibujar_desde_buffer()

    def _ajustar_horizontal(self):
        nuevo_desp = self.spin_offset_h.value() + 256
        if nuevo_desp > 2048:
            nuevo_desp = -2048
        self.spin_offset_h.setValue(nuevo_desp)

    def _on_offset_horizontal_cambiado(self, valor):
        self.desplazamiento_horizontal = int(valor)
        self._redibujar_desde_buffer()

    def _reset_ajuste_vh(self):
        self.spin_offset_v.setValue(0.0)
        self.spin_offset_h.setValue(0)
        self.idx_zoom_v = 0
        self.idx_zoom_h = 1
        self.ventana_visible = PASOS_ZOOM_H[self.idx_zoom_h]
        self.lbl_zoom_h.setText(f"{self.ventana_visible} m")
        self._aplicar_rango_vertical()
        self._redibujar_desde_buffer()

    def _on_slider_cambiado(self, valor_mv):
        voltios = valor_mv / 1000.0
        self.spin_nivel_trig.blockSignals(True)
        self.spin_nivel_trig.setValue(voltios)
        self.spin_nivel_trig.blockSignals(False)
        self._on_trigger_cambiado()

    def _on_trigger_cambiado(self):
        nivel = self.spin_nivel_trig.value()
        mv = int(round(nivel * 1000))
        if self.slider_nivel_trig.value() != mv:
            self.slider_nivel_trig.blockSignals(True)
            self.slider_nivel_trig.setValue(mv)
            self.slider_nivel_trig.blockSignals(False)

        self.linea_trigger.setPos(nivel + self.offset_vertical)
        self.linea_trigger.setVisible(self.chk_trigger.isChecked())

        if not self.en_marcha:
            self._redibujar_desde_buffer()

    def _vaciar_cola(self):
        while not self.cola_muestras.empty():
            try:
                self.cola_muestras.get_nowait()
            except queue.Empty:
                break

    def _toggle_run_stop(self):
        if self.btn_run_stop.isChecked():
            self.en_marcha = False
            self.btn_run_stop.setText("RUN (Reanudar)")
            self.btn_run_stop.setStyleSheet(
                "background-color: #d84315; color: white; font-weight: bold; padding: 6px;"
            )
        else:
            self._vaciar_cola()
            self.en_marcha = True
            self.btn_run_stop.setText("STOP (Congelar)")
            self.btn_run_stop.setStyleSheet(
                "background-color: #2e7d32; color: white; font-weight: bold; padding: 6px;"
            )

    def _toggle_conexion(self):
        if not self.cliente_eth.ejecutando:
            ip = self.txt_ip.text().strip()
            puerto = self.spin_puerto.value()
            self._vaciar_cola()
            if self.cliente_eth.conectar(ip, puerto):
                self.btn_conectar.setText("Desconectar")
        else:
            self.cliente_eth.desconectar()
            self.btn_conectar.setText("Conectar a Zybo")

    def _enviar_configuracion_hw(self):
        onda_id = self.combo_onda.currentData()
        freq_hz = self.spin_freq_gen.value()
        fir_on = 1 if self.chk_fir_hw.isChecked() else 0
        comando = f"CFG,{onda_id},{freq_hz},{fir_on}\n"
        self.cliente_eth.enviar_comando(comando)

    def _actualizar_estado(self, conectado, msg):
        self.lbl_estado.setText(msg)
        color = "#4caf50" if conectado else "#f44336"
        self.lbl_estado.setStyleSheet(f"color: {color}; font-weight: bold;")
        if not conectado:
            self.btn_conectar.setText("Conectar a Zybo")

    def _redibujar_desde_buffer(self):
        ventana = min(self.ventana_visible, TAMANO_BUFFER)
        nivel = self.spin_nivel_trig.value()
        flanco = self.combo_flanco.currentData()
        desp_h = self.desplazamiento_horizontal

        ini_base = TAMANO_BUFFER - ventana
        if self.chk_trigger.isChecked():
            limite_busqueda = TAMANO_BUFFER - ventana
            if limite_busqueda > 1:
                idx_cruce = buscar_indice_trigger_movil(
                    self.buffer_adc[:limite_busqueda],
                    nivel,
                    flanco=flanco
                )
                if idx_cruce is not None:
                    ini_base = idx_cruce

        ini = max(0, min(TAMANO_BUFFER - ventana, ini_base + desp_h))
        fin = ini + ventana

        dac_p = self.buffer_dac[ini:fin]
        adc_p = self.buffer_adc[ini:fin]
        mav_p = self.buffer_mav[ini:fin]
        fir_p = self.buffer_fir[ini:fin]

        off = self.offset_vertical
        self.curva_dac.setData(dac_p + off)
        self.curva_adc.setData(adc_p + off)
        self.curva_mav.setData(mav_p + off)
        self.curva_fir.setData(fir_p + off)
        self.linea_trigger.setPos(nivel + off)

        # Medidas instantáneas reales (sin offset visual)
        self.lbl_adc_val.setText(f"ADC (Crudo): {adc_p[-1]:.3f} V")
        self.lbl_mav_val.setText(f"MAV (Promedio): {mav_p[-1]:.3f} V")
        self.lbl_fir_val.setText(f"FIR (Filtrada): {fir_p[-1]:.3f} V")

        if self.ultima_freq > 0.0:
            self.lbl_freq_val.setText(f"{self.ultima_freq:.2f} Hz")
            self.lbl_periodo_val.setText(f"Período (T): {1000.0 / self.ultima_freq:.2f} ms")

    def _actualizar_grafica(self):
        if not self.en_marcha:
            return

        lote = []
        while len(lote) < COLA_MAXIMA:
            try:
                lote.append(self.cola_muestras.get_nowait())
            except queue.Empty:
                break

        if not lote:
            return

        arr = np.asarray(lote, dtype=np.float64)
        n = arr.shape[0]
        frecuencias_validas = arr[arr[:, 4] > 0.0, 4]
        if frecuencias_validas.size > 0:
            self.ultima_freq = float(frecuencias_validas[-1])

        if n >= TAMANO_BUFFER:
            self.buffer_dac[:] = arr[-TAMANO_BUFFER:, 0]
            self.buffer_adc[:] = arr[-TAMANO_BUFFER:, 1]
            self.buffer_mav[:] = arr[-TAMANO_BUFFER:, 2]
            self.buffer_fir[:] = arr[-TAMANO_BUFFER:, 3]
        else:
            self.buffer_dac = np.roll(self.buffer_dac, -n)
            self.buffer_adc = np.roll(self.buffer_adc, -n)
            self.buffer_mav = np.roll(self.buffer_mav, -n)
            self.buffer_fir = np.roll(self.buffer_fir, -n)

            self.buffer_dac[-n:] = arr[:, 0]
            self.buffer_adc[-n:] = arr[:, 1]
            self.buffer_mav[-n:] = arr[:, 2]
            self.buffer_fir[-n:] = arr[:, 3]

        self._redibujar_desde_buffer()

    def closeEvent(self, event):
        self.cliente_eth.desconectar()
        event.accept()


if __name__ == "__main__":
    app = QtWidgets.QApplication(sys.argv)
    ventana = VentanaOsciloscopioEthernet()
    ventana.show()
    sys.exit(app.exec_())