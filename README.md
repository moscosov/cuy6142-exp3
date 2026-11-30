# CUY6142 · Experiencia 3 · Webex + Python

Materiales de la **Experiencia 3** de CUY6142 (Telepresencia y entornos innovadores de colaboración humana), Escuela de Informática y Telecomunicaciones, Duoc UC, Sede Melipilla.

Este repositorio es un fork de [nicsanchezr/cuy6142-exp3](https://github.com/nicsanchezr/cuy6142-exp3), adaptado para trabajar el laboratorio 3.3.2 en el ambiente en la nube del curso (editor web con Python y las librerías ya instaladas).

## Contenido

| Carpeta | Laboratorio |
|---|---|
| `lab1/` | 3.1.2 Creando nuestro entorno de trabajo y desarrollo |
| `lab2/` | 3.2.2 Gestionando salas, membresías y mensajes con la API de Webex |
| `lab3/` | 3.3.2 Creando un bot para Webex con Python e IA |
| `lab4/` | 3.4.2 Insertando un widget de video en una aplicación web (se publica en una instancia EC2 del Learner Lab) |
| `et3/` | Examen Transversal: sitio de OneBank (`onebank.html` y `estilo.css`) para integrar el chat y la videollamada de Webex (ítem 6), con las mismas Partes A, B y C del sitio de TeleAndes de `lab4` |
| `preparar_entorno.sh` | Instala Python 3.12 y las librerías del bot en Linux (trabajo fuera del ambiente del curso) |

## Laboratorio 3.3.2 en el ambiente del curso

En el ambiente del curso, la carpeta `lab3` ya está cargada en tu editor web, con Python y las librerías del bot instaladas. No necesitas clonar este repositorio ni instalar nada: sigue la guía del laboratorio.

Tu carpeta se conserva entre sesiones mientras el ambiente esté disponible. Los tokens van en el archivo `.env`, que nunca se sube a GitHub (está en `.gitignore`).

## Trabajar en tu propio computador (opcional)

Necesitas Python 3.10 a 3.13. La librería `webex_bot` 1.3.1 no arranca con Python 3.14.

```bash
git clone https://github.com/moscosov/cuy6142-exp3.git
```

```bash
cd cuy6142-exp3/lab3
```

```bash
python3 -m venv .venv
```

```bash
source .venv/bin/activate
```

```bash
pip install -r requirements.txt
```

Luego copia `.env.ejemplo` como `.env` y completa tus datos. En Windows, usa `py -3.13` en lugar de `python3` y activa el entorno con `.venv\Scripts\activate`.

## Cambios respecto del repositorio original (laboratorio 3)

| Archivo | Cambio |
|---|---|
| `comandos.py` | `crear sala` solo crea la sala si el mensaje empieza con ese comando. Antes, una pregunta como «¿cómo puedo crear sala en Webex?» creaba una sala con ese título |
| `00_bot_manual.py` | No se detiene ante errores de red, HTTP 429 o 5xx; si falla la primera lectura, reintenta en vez de responder el historial; explica el error 401 del token |
| `ia.py` | Explica el HTTP 404 de OpenRouter (configuración de privacidad que bloquea los modelos gratuitos) |
| `utilidades.py` | Los correos de `USUARIOS_PERMITIDOS` se leen en minúsculas |
| `requirements.txt` | Versiones fijas: `webex_bot==1.3.1`, `requests==2.34.2`, `python-dotenv==1.2.4` |
