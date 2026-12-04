<div align="center">

# ⚡ RunWindowsRun

**Optimizador y solucionador de problemas para Windows 10 / 11 — sin tocar los efectos visuales.**

Una sola ventana, interruptores claros y todo reversible.

![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D6?style=for-the-badge&logo=windows&logoColor=white)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1+-5391FE?style=for-the-badge&logo=powershell&logoColor=white)
![License](https://img.shields.io/badge/licencia-MIT-7C5CFF?style=for-the-badge)
![Version](https://img.shields.io/badge/versi%C3%B3n-1.1.0-00C2FF?style=for-the-badge)


</div>

---

## ✨ Qué hace

| | Sección | Para qué sirve |
|---|---|---|
| 🩺 | **Diagnóstico** | Analiza tu PC en segundos: si el Turbo del procesador funciona, salud de los discos (SMART), RAM, driver de la gráfica, espacio libre, unidades de red, programas de inicio y Bloqueo de clic |
| 🚀 | **Rendimiento** | Plan de máximo rendimiento, discos duros sin dormirse, adiós hibernación, GPU por hardware, inicio sin retraso |
| 📁 | **Explorador** | Que deje de colgarse: no analiza el tipo de carpeta, cada ventana en su proceso, sin recientes ni "Linux" en el panel |
| 🔒 | **Privacidad** | Sin telemetría, sin Bing en el Inicio, sin anuncios, sin Copilot ni widgets |
| 🧹 | **Limpieza** | Temporales, TRIM de los SSD, apps basura (Game Bar, Xbox, Noticias, Clipchamp…) y grabación de partidas |
| 🖱️ | **Ratón** | Arregla clics que no entran y ventanas que se sueltan al arrastrar (ClickLock, USB, FancyZones) |
| ⚙️ | **Servicios** | Servicios de terceros (Razer, VMware, OpenVPN…) y actualizadores que arrancan solos |
| 📜 | **Registro** | Todo lo que ha hecho, exportable a un `.txt` |

> Cada ajuste indica si es **Seguro** o **Moderado** y si está **Recomendado**. Nada se aplica sin que lo marques.

## 🛡️ Seguridad

- **Punto de restauración** automático antes de aplicar (activado por defecto).
- Botón **Deshacer marcados**: cada ajuste tiene su vuelta atrás.
- **No toca** los efectos visuales, las animaciones ni la transparencia.
- **No desactiva** Windows Defender, ni Windows Update, ni el Firewall.
- Código abierto en un solo archivo `.ps1`: puedes leerlo antes de ejecutarlo.

## 📥 Cómo usarlo

**Opción 1 — Descarga**

1. Descarga el repositorio (`Code` → `Download ZIP`) y descomprímelo.
2. Clic derecho en **`RunWindowsRun.bat`** → **Ejecutar como administrador**.

**Opción 2 — PowerShell (como administrador)**

```powershell
irm https://raw.githubusercontent.com/dannymedinacoronel/RunWindowsRun/main/RunWindowsRun.ps1 -OutFile $env:TEMP\RunWindowsRun.ps1
powershell -ExecutionPolicy Bypass -File $env:TEMP\RunWindowsRun.ps1
```

Recomendado: entra primero en **Diagnóstico → Analizar mi PC**, aplica los **recomendados** y **reinicia**.

## 🧩 Requisitos

- Windows 10 (1903+) o Windows 11
- PowerShell 5.1 (viene con Windows)
- Permisos de administrador

## 🗂️ Estructura

```
RunWindowsRun/
├── RunWindowsRun.ps1     ← la aplicación (interfaz WPF + todos los ajustes)
├── RunWindowsRun.bat     ← lanzador con permisos de administrador
├── CHANGELOG.md
└── LICENSE
```

## ➕ Añadir un ajuste

Cada ajuste es un bloque en el catálogo `$Tweaks` de `RunWindowsRun.ps1`:

```powershell
@{ Id='miajuste'; Cat='Rendimiento'; Rec=$true; Risk='Seguro'
   Name='Nombre que se ve'
   Desc='Explicación corta.'
   Apply={ <# lo que hace #> ; Log 'mensaje opcional' }
   Undo={ <# cómo se deshace #> } }
```

La interfaz lo coloca sola en su sección.

## ⚠️ Aviso

Úsalo bajo tu responsabilidad. Está pensado para equipos personales; en ordenadores de empresa consulta antes con tu departamento de IT.

## 📄 Licencia

[MIT](LICENSE)
