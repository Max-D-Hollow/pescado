# 🐟 Pescado

> Simulador de páginas de login (**Facebook** y **OnlyFans**) para clases de
> concienciación en ciberseguridad / auditorías en entornos controlados.
> Muestra **en vivo en la terminal** lo que se teclea en los campos de la página
> y cómo se envía el formulario.

<div align="center">

<a href="https://github.com/Max-D-Hollow/pescado/archive/refs/heads/main.zip">
  <img src="https://img.shields.io/badge/%E2%AC%87%EF%B8%8F%20Descargar-Todo%20(ZIP)-00aff0?style=for-the-badge" alt="Descargar todo">
</a>
<a href="https://github.com/Max-D-Hollow/pescado/raw/main/pescado.sh">
  <img src="https://img.shields.io/badge/%F0%9F%90%9F%20Descargar-Solo%20script-00aff0?style=for-the-badge" alt="Descargar pescado.sh">
</a>

</div>

---

## 📋 Requisitos

- `git` (para clonar) o el ZIP descargado
- `python3` + módulo `aiohttp`
- `figlet` (para el banner)
- `curl` (para que la opción de Internet se descargue `cloudflared`)

---

## ⬇️ Instalación

### Opción A — Clonar con git

```bash
git clone https://github.com/Max-D-Hollow/pescado.git
```

```bash
cd pescado
```

### Opción B — Descargar el ZIP

Descarga todo con el botón 📦 de arriba, descomprímelo y entra en la carpeta:

```bash
cd pescado
```

### 🧩 Dependencias

```bash
sudo apt update && sudo apt install -y python3 python3-aiohttp python3-pip figlet curl
```

> Si `python3-aiohttp` no existe en tu distro, usa: `python3 -m pip install --user aiohttp`

### 🔑 Dar permiso de ejecución (obligatorio)

```bash
chmod +x pescado.sh
```

---

## 🚀 Uso

```bash
./pescado.sh
```

El  wizard te hace 2 preguntas:

| Paso | Opciones |
|------|----------|
| **Página** | `0` = Facebook · `1` = OnlyFans |
| **Modo** | `0` = Local / misma red · `1` = Internet (Cloudflare) |

1. **`0` (Local)**: se muestra la URL local y la de tu red para el aula
   (`http://IP:8080/`).
2. **`1` (Internet)**: el script instala `cloudflared` (si falta) y te da una
   URL pública `https://xxxx.trycloudflare.com` para abrir desde los móviles.

Cuando los alumnos escriben en la página, verás en la terminal algo como:

```
[10:32:05] [email] Email → alumno1@gmail.com
[10:32:05] [pass] Password → ......

════════════════════════════════════════════════
  BOTÓN ENVIADO (FORMULARIO)
════════════════════════════════════════════════
```

### Parar en cualquier momento

Pulsa **Ctrl + C** para detener servidor y túnel y volver al terminal.

---

## 📂 Estructura

```
pescado/
├── pescado.sh          # lanzador (banner + wizard)
├── server.py           # servidor web + websocket (vista en vivo)
├── sites/
│   ├── facebook/       # clon de Facebook
│   └── onlyfans/       # login de OnlyFans
└── fonts/
    └── ANSI Shadow.flf # fuente del banner
```

---

## ⚠️ Aviso

Herramienta de **uso exclusivamente educativo y en entornos controlados
(prácticas de aula, auditorías autorizadas)**. No utilices estos simuladores
contra servicios o personas sin consentimiento.