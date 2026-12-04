<div align="center">

# ⚡ RunWindowsRun

### Haz que tu Windows vuelva a correr.

**Diagnóstico en un clic y 29 ajustes reversibles para que Windows 10 / 11 vaya fluido, sin tocar los efectos visuales.**

![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D6?style=for-the-badge&logo=windows&logoColor=white)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1+-5391FE?style=for-the-badge&logo=powershell&logoColor=white)
![License](https://img.shields.io/badge/licencia-MIT-7C5CFF?style=for-the-badge)
![Version](https://img.shields.io/badge/versi%C3%B3n-1.1.0-00C2FF?style=for-the-badge)

<img src="docs/diagnostico.png" alt="RunWindowsRun - Diagnóstico" width="860">

</div>

## 💬 Por qué existe

El Explorador que se cuelga, clics que no entran a la primera, un PC con 64 GB de RAM que va a tirones… Casi nunca es "que el PC es viejo": son discos que se duermen, unidades de red que no responden, servicios que nadie pidió y opciones escondidas de Windows.

**RunWindowsRun** nació arreglando un equipo real. Reúne en una sola ventana todo lo que funcionó: primero **diagnostica** qué está frenando tu PC y luego te deja **activar solo lo que quieras**, con interruptores claros y la opción de deshacerlo todo.

Sin instaladores, sin anuncios y sin tocar las animaciones ni las transparencias que te gustan.

<div align="center">
<img src="docs/rendimiento.png" alt="RunWindowsRun - Ajustes de rendimiento" width="860">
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
├── docs/                 ← capturas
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

## 👤 Autor

**Danny Medina Coronel** · [@dannymedinacoronel](https://github.com/dannymedinacoronel)

Si te ha servido, deja una ⭐ en el repo.

## 📄 Licencia

[MIT](LICENSE) © 2026 Danny Medina Coronel
