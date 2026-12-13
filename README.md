# omarchy-bar-pomodoro

Módulo QML personalizado de temporizador **Pomodoro** personalizable para la barra de **Omarchy** (Quickshell).

## Características

- **Temporizador compacto en la barra:** `25:00` por defecto con indicador visual de fase (Enfoque `󰔟` / Descanso `󰅶`).
- **Controles rápidos con el mouse:**
  - **Clic izquierdo:** iniciar / pausar.
  - **Clic derecho:** reiniciar la fase actual.
  - **Botón `󰒓` (o clic medio):** abrir/cerrar la interfaz de configuración.
- **Cambio automático de fase + notificaciones:** al llegar a `00:00` alterna entre enfoque y descanso y envía una notificación de escritorio con `notify-send`.
- **Popup de configuración ligado al widget:**
  - Controles de **Iniciar/Pausar**, **Reiniciar** y **Cambiar fase** (Enfoque ↔ Descanso).
  - **Presets rápidos:** `25/5`, `30/5`, `45/10` y `50/10`.
  - **Duración personalizable:** ajusta **Enfoque** (`1–180 min`) y **Descanso** (`1–60 min`) con botones `-5`, `-1`, `+1`, `+5` o con la rueda del mouse.
  - **Auto-iniciar siguiente fase:** interruptor activable/desactivable.
  - **Persistencia automática:** guarda tus preferencias en `~/.config/omarchy/bar/pomodoro.json`.
  - Se cierra con clic en cualquier espacio libre (incluida la barra superior) o con `Esc`.
- **Integración nativa con el tema de Omarchy:** sigue `bar.foreground`, `bar.urgent` y `bar.fontFamily` en vivo.

## Requisitos

- **Omarchy** (Quickshell bar)
- `notify-send` (`libnotify`, incluido en Omarchy)

## Instalación

### Opción rápida

```bash
git clone https://github.com/DanDiaz2210/omarchy-bar-pomodoro.git
cd omarchy-bar-pomodoro
./install.sh
```

### Opción manual

1. Copia `pomodoro.qml` a tu carpeta de módulos personalizados de la barra:

```bash
mkdir -p ~/.config/omarchy/bar/modules
cp pomodoro.qml ~/.config/omarchy/bar/modules/
```

2. Registra el módulo en `~/.config/omarchy/shell.json` dentro de `bar.layout.right` (por ejemplo, al inicio antes de `omarchy.tray`):

```json
"right": [
  { "id": "pomodoro", "type": "qml" },
  { "id": "omarchy.tray" }
]
```

3. Recarga la barra:

```bash
omarchy-restart-shell
```

## Licencia

MIT
