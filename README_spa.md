<!-- =============================================================================
NEXUSWAVE-IOS
Copyright (C) JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
GPL-3.0-or-later - see LICENSE
============================================================================= -->

<p align="center">
  <img src="images/NEXUSWAVE_BANNER.svg" alt="NEXUSWAVE-IOS banner" width="100%">
</p>

# NEXUSWAVE-IOS

<p align="center">
  <a href="README.md">English</a> |
  <b>Español</b> |
  <a href="README_deu.md">Deutsch</a> |
  <a href="README_fra.md">Français</a> |
  <a href="README_ita.md">Italiano</a> |
  <a href="README_jpn.md">日本語</a> |
  <a href="README_zho.md">简体中文</a> |
  <a href="README_por.md">Português</a>
</p>

### Operación remota y supervisión en iPhone

<p align="center">
  <img src="https://img.shields.io/badge/License-GPL--3.0--or--later-0284c7.svg" alt="License">
  <img src="https://img.shields.io/badge/Version-0.0.1-1d4ed8.svg" alt="Version">
  <img src="https://img.shields.io/badge/Maturity-scaffolding-94a3b8.svg" alt="Maturity">
</p>

---

**Dónde está:** versión 0.0.1. La aplicación está escrita y tiene pruebas unitarias en macOS y una compilación para el simulador de iPhone. No se ha probado en un iPhone ni contra un servidor instalado, y nada se ha probado en hardware real.

## Resumen

NEXUSWAVE es una plataforma modular de nodos, subsistemas y herramientas para generar, procesar, distribuir, supervisar y controlar radiodifusión FM analógica. Trabaja con MPX en banda base; no genera ni amplifica RF.

La aplicación para iPhone y iPad para ver y manejar el sistema a través del servidor, adaptación de la de Android, sin funciones críticas en tiempo real. Se conecta a NEXUSWAVE-SERVER solo por HTTPS, con el certificado propio del servidor fijado por su huella, y muestra el estado del enlace y de los nodos; los datos antiguos nunca se presentan como actuales. Tiene inicio de sesión con los roles del servidor y segundo factor opcional (o un token de lectura opcional), varios servidores guardados, actualizaciones y copia de seguridad cifrada según el rol, las alarmas, el audio y el RDS de cada nodo y las cadenas principal y de reserva. Los roles autorizados reconocen alarmas, eligen camino y envían órdenes a los nodos, cada una tras confirmar; reiniciar un nodo solo se ofrece a administradores y técnicos, y arrancar un transmisor activa la RF y exige marcar además una casilla. No hay aplicación para Apple Watch. Las pruebas unitarias se ejecutan en macOS y la aplicación se compila para el simulador de iPhone: no se ha probado en un iPhone ni contra un servidor instalado.

## Estado del proyecto

🟢 Hecho y verificado · 🟡 Funciona, con límites conocidos · 🟠 Hecho en parte o sin verificar · 🔴 Sin hacer

| Área | Estado | Qué significa aquí |
|---|---|---|
| Software | 🟠 | Escrito en parte: existen las primeras piezas; el resto de las funciones previstas no está escrito. |
| Pruebas | 🟠 | Pruebas automáticas en un PC con datos inventados; sin equipos reales. |
| Hardware | 🔴 | Nada ha funcionado en hardware real. |
| Documentación | 🟠 | Ocho README y primeras notas; crecerá con el código. |

## Alcance previsto

- Estado de nodos y alarmas
- Órdenes confirmadas a través del servidor
- Ocho idiomas

## Arquitectura

<p align="center">
  <img src="images/architecture.svg" alt="NEXUSWAVE-IOS - Arquitectura" width="100%">
</p>

Partes principales: NexuswaveCore package, SwiftUI screens.

## Estructura del repositorio

<p align="center">
  <img src="images/repository-structure.svg" alt="NEXUSWAVE-IOS - Estructura del repositorio" width="100%">
</p>

## Primeros pasos

Clona el repositorio y ejecuta la comprobación y las pruebas (Python 3.11 o superior; el resto de herramientas depende del lenguaje del repositorio):

```bash
git clone https://github.com/JuanenRac/NEXUSWAVE-IOS.git
cd NEXUSWAVE-IOS
python tools/nexuswave_ci_validate.py
swift test
# On a Mac, to open the app in Xcode:
brew install xcodegen && xcodegen generate
```

## Reglas básicas

- Nada de aquí está validado en hardware real; los resultados proceden de documentos, pruebas o simuladores.
- Las protecciones críticas son físicas o de un controlador independiente; ningún rol ni comando las anula y cada nodo conserva autonomía local.
- En el banco, usa carga ficticia o ninguna etapa de RF y cumple la ley de tu país.

## Repositorios relacionados

**NEXUSWAVE** está formado por repositorios independientes. Cada uno tiene su versión, sus pruebas y su README; esta es la familia completa:

* **[NEXUSWAVE-DOCS](https://github.com/JuanenRac/NEXUSWAVE-DOCS)** - Documentación, marca y generador de README de NEXUSWAVE
* **[NEXUSWAVE-CORE](https://github.com/JuanenRac/NEXUSWAVE-CORE)** - Contratos, modelos y esquemas compartidos de NEXUSWAVE
* **[NEXUSWAVE-API](https://github.com/JuanenRac/NEXUSWAVE-API)** - Contrato HTTP, WebSocket y MQTT versionado de NEXUSWAVE
* **[NEXUSWAVE-SDK](https://github.com/JuanenRac/NEXUSWAVE-SDK)** - Librerías cliente del API de NEXUSWAVE
* **[NEXUSWAVE-TEST](https://github.com/JuanenRac/NEXUSWAVE-TEST)** - Simuladores, vectores de conformidad y bancos de NEXUSWAVE
* **[NEXUSWAVE-AUDIO-DSP](https://github.com/JuanenRac/NEXUSWAVE-AUDIO-DSP)** - Algoritmos DSP reutilizables y motores MPX y RDS
* **[NEXUSWAVE-FIRMWARE](https://github.com/JuanenRac/NEXUSWAVE-FIRMWARE)** - Software embebido común de los nodos NEXUSWAVE
* **[NEXUSWAVE-NODE-IP-MPX](https://github.com/JuanenRac/NEXUSWAVE-NODE-IP-MPX)** - Audio IP a MPX estéreo y RDS
* **[NEXUSWAVE-NODE-RDS](https://github.com/JuanenRac/NEXUSWAVE-NODE-RDS)** - Nodo de generación RDS
* **[NEXUSWAVE-NODE-AUDIO-PROCESSOR](https://github.com/JuanenRac/NEXUSWAVE-NODE-AUDIO-PROCESSOR)** - Nodo de procesado de audio y redundancia de fuentes
* **[NEXUSWAVE-NODE-MONITOR](https://github.com/JuanenRac/NEXUSWAVE-NODE-MONITOR)** - Monitor y analizador de audio, MPX y RDS
* **[NEXUSWAVE-NODE-TRANSMITTER-CONTROL](https://github.com/JuanenRac/NEXUSWAVE-NODE-TRANSMITTER-CONTROL)** - Telemetría, alarmas y control autorizado de transmisores
* **[NEXUSWAVE-SERVER](https://github.com/JuanenRac/NEXUSWAVE-SERVER)** - Servidor del API de NEXUSWAVE
* **[NEXUSWAVE-NETWORK](https://github.com/JuanenRac/NEXUSWAVE-NETWORK)** - Transporte, descubrimiento y comunicación segura
* **[NEXUSWAVE-MONITORING](https://github.com/JuanenRac/NEXUSWAVE-MONITORING)** - Servicio de telemetría y alarmas del servidor
* **[NEXUSWAVE-UI](https://github.com/JuanenRac/NEXUSWAVE-UI)** - Componentes web compartidos y reglas de diseño
* **[NEXUSWAVE-STUDIO](https://github.com/JuanenRac/NEXUSWAVE-STUDIO)** - Consola web de NEXUSWAVE
* **[NEXUSWAVE-HMI-LOCAL](https://github.com/JuanenRac/NEXUSWAVE-HMI-LOCAL)** - Pantalla táctil local de operación
* **[NEXUSWAVE-HARDWARE](https://github.com/JuanenRac/NEXUSWAVE-HARDWARE)** - Electrónica, mecánica y cadena MPX analógica
* **[NEXUSWAVE-TOOLS](https://github.com/JuanenRac/NEXUSWAVE-TOOLS)** - Utilidades de prueba, diagnóstico y mantenimiento
* **[NEXUSWAVE-UPDATER](https://github.com/JuanenRac/NEXUSWAVE-UPDATER)** - Instala y actualiza NEXUSWAVE en un ordenador
* **[NEXUSWAVE-ANDROID](https://github.com/JuanenRac/NEXUSWAVE-ANDROID)** - Operación remota y supervisión en Android
* **NEXUSWAVE-IOS** (este repositorio) - Operación remota y supervisión en iPhone
* **[NEXUSWAVE-WATCH-ANDROID](https://github.com/JuanenRac/NEXUSWAVE-WATCH-ANDROID)** - Estado y alarmas en un reloj Wear OS

## 👤 Autor

**JuanenRac (Electro Hobby 3D)** · electrohobby3d@gmail.com

## Licencia

GPL-3.0-or-later. Ver [LICENSE](LICENSE). Revisa las licencias del código de terceros antes de reutilizarlo.
