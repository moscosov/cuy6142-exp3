"""
00_bot_manual.py
Un bot "hecho a mano": cada 5 segundos le pregunta a la API de Webex si
llegó un mensaje nuevo, decide qué responder y responde con POST /messages.
Es el ciclo recibir -> decidir -> responder, sin librerías de bots.

Solo necesita la librería requests.
Para detenerlo: Ctrl+C.
"""
import time
from datetime import datetime

import requests

from utilidades import cargar_lista, cargar_token_bot

API = "https://webexapis.com/v1"
ENCABEZADOS = {"Authorization": "Bearer " + cargar_token_bot()}
PERSONA = cargar_lista("USUARIOS_PERMITIDOS")[0]  # el primer correo: con quién conversa
ESPERA = 5                                         # segundos entre consultas


def leer_mensajes():
    """RECIBIR: pide los mensajes de la conversación 1 a 1 con PERSONA.

    Devuelve la lista de mensajes, o None si esta vez no se pudo leer
    (en ese caso el bot avisa y vuelve a intentar en la próxima vuelta).
    """
    try:
        r = requests.get(API + "/messages/direct", headers=ENCABEZADOS,
                         params={"personEmail": PERSONA}, timeout=10)
    except requests.exceptions.RequestException as error:
        print("[AVISO] Sin conexión con Webex:", error)
        return None
    if r.status_code == 429:                       # demasiadas consultas
        espera = int(r.headers.get("Retry-After", 10))
        print("[429] Demasiadas consultas: espero", espera, "segundos")
        time.sleep(espera)
        return None
    if r.status_code != 200:
        print("[AVISO] Webex respondió HTTP", r.status_code, "al leer los mensajes")
        return None
    return r.json()["items"]                       # el primero es el más reciente


def decidir(texto):
    """DECIDIR: elige la respuesta según el texto recibido."""
    texto = texto.strip().lower().strip("¡!¿?.,")       # sin puntuación: "Hola!" = "hola"
    if texto == "hola":
        return "¡Hola! Soy un bot hecho a mano 🤖"
    if texto == "hora":
        return "Son las " + datetime.now().strftime("%H:%M")
    return "No entiendo «{}». Prueba con: hola, hora".format(texto)


def responder(texto):
    """RESPONDER: publica la respuesta en la misma conversación.

    Devuelve True si Webex aceptó el mensaje.
    """
    cuerpo = {"toPersonEmail": PERSONA, "text": texto}
    try:
        r = requests.post(API + "/messages", headers=ENCABEZADOS, json=cuerpo, timeout=10)
    except requests.exceptions.RequestException as error:
        print("[AVISO] Sin conexión con Webex:", error)
        return False
    if r.status_code != 200:
        print("[AVISO] Webex respondió HTTP", r.status_code, "al enviar la respuesta")
        return False
    return True


# ¿Quién soy? Sirve para no responder a los mensajes del propio bot
yo = requests.get(API + "/people/me", headers=ENCABEZADOS, timeout=10)
if yo.status_code == 401:
    print("[ERROR] El token del bot no es válido: revisa WEBEX_BOT_TOKEN en el archivo .env")
    raise SystemExit(1)
yo.raise_for_status()
correo_bot = yo.json()["emails"][0]

try:
    # Los mensajes que ya estaban en la conversación no se responden.
    # Si la primera lectura falla, se reintenta: así el bot nunca responde el historial.
    mensajes = leer_mensajes()
    while mensajes is None:
        time.sleep(ESPERA)
        mensajes = leer_mensajes()
    vistos = {m["id"] for m in mensajes}

    print("Bot manual iniciado como", correo_bot, "- conversa con", PERSONA)
    print("Escríbele desde Webex. Para detenerlo: Ctrl+C")

    while True:
        time.sleep(ESPERA)
        mensajes = leer_mensajes()
        if mensajes is None:                           # esta vez no se pudo leer
            continue
        for m in reversed(mensajes):                   # del más antiguo al más nuevo
            if m["id"] in vistos:
                continue
            vistos.add(m["id"])
            if m["personEmail"] == correo_bot:         # lo escribió el propio bot
                continue
            texto = m.get("text", "")
            print("[RECIBIDO]", m["personEmail"], "->", texto)
            respuesta = decidir(texto)
            if responder(respuesta):
                print("[ENVIADO] ", respuesta)
except KeyboardInterrupt:                      # Ctrl+C: se detiene sin mostrar el error
    print("\nBot detenido.")
