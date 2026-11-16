#!/bin/bash
# instalar-ambiente.sh
# Prepara el ambiente de trabajo de CUY6142 (Actividades 3.3 y 3.4, y EP3) en la instancia EC2
# propia del estudiante: instala Docker y deja corriendo el editor web (code-server) con lab1,
# lab2 y lab3, Python y las librerias ya instaladas.
#
# Se ejecuta UNA vez, como root, desde los Datos de usuario de la instancia (cloud-init):
#
#   #!/bin/bash
#   export EDITOR_PASSWORD=<contrasena comun del editor>
#   curl -fsSL https://raw.githubusercontent.com/moscosov/cuy6142-exp3/<etiqueta>/instancia/instalar-ambiente.sh | bash
#
# La contrasena NO esta en este archivo: llega en la variable EDITOR_PASSWORD.
#
# Resultado: editor en http://<IP publica>:8080. Se levanta solo cada vez que se enciende la
# instancia (--restart unless-stopped). El trabajo del estudiante queda en el volumen de Docker
# editor-home y se conserva mientras la instancia no se TERMINE (detenerla no borra nada).
#
# Registro de la instalacion: /var/log/cuy6142-instalacion.log (tambien queda en
# /var/log/cloud-init-output.log). La ultima linea dice AMBIENTE LISTO o ERROR.
#
# Volver a ejecutarlo es seguro: recrea el contenedor del editor y conserva el volumen.
set -euo pipefail

# Imagen del editor. Se puede cambiar con la variable IMAGEN (por ejemplo, para pruebas).
IMAGEN="${IMAGEN:-moscosov/cuy6142-editor:bot-v2}"
CONTENEDOR=editor
VOLUMEN=editor-home
PUERTO=8080
MEMORIA=3g
REGISTRO=/var/log/cuy6142-instalacion.log

# Todo lo que se muestra queda tambien en el registro propio.
exec > >(tee -a "$REGISTRO") 2>&1

log() {
    echo "[cuy6142] $(date '+%Y-%m-%d %H:%M:%S') $*"
}

trap 'log "ERROR en la linea ${LINENO}: la instalacion no termino. Revise ${REGISTRO}."' ERR

if [ "$(id -u)" -ne 0 ]; then
    log "ERROR: este script se ejecuta como root (desde los Datos de usuario o con sudo)."
    exit 1
fi

if [ -z "${EDITOR_PASSWORD:-}" ]; then
    log "ERROR: falta la variable EDITOR_PASSWORD con la contrasena del editor."
    exit 1
fi

log "Inicio de la instalacion. Imagen: ${IMAGEN}."

# --- 1. Docker ------------------------------------------------------------------------------
# DPkg::Lock::Timeout: en el primer arranque, las actualizaciones automaticas de Ubuntu pueden
# tener tomado el gestor de paquetes; apt espera hasta 10 minutos en vez de fallar.
log "1/4 Instalando Docker (paquete docker.io de Ubuntu)."
export DEBIAN_FRONTEND=noninteractive
apt-get -o DPkg::Lock::Timeout=600 update -q
apt-get -o DPkg::Lock::Timeout=600 install -y -q docker.io
systemctl enable --now docker

# --- 2. Imagen del editor -------------------------------------------------------------------
# Hasta 3 intentos: una falla de red pasajera no deja la instancia sin editor.
log "2/4 Descargando la imagen del editor (unos 1,8 GB)."
for intento in 1 2 3; do
    if docker pull -q "$IMAGEN"; then
        break
    fi
    if [ "$intento" -eq 3 ]; then
        log "ERROR: no se pudo descargar ${IMAGEN} despues de 3 intentos."
        false
    fi
    log "Intento ${intento} fallido; se reintenta en 15 segundos."
    sleep 15
done

# --- 3. Contenedor del editor ---------------------------------------------------------------
# --restart unless-stopped: el editor vuelve solo cada vez que se enciende la instancia.
# --memory: deja memoria libre para el sistema, nginx (Actividad 3.4) y SSH.
# -v VOLUMEN:/home/coder: la primera vez, Docker copia al volumen la carpeta personal de la
#    imagen (laboratorios, entorno virtual y configuracion); despues conserva lo del estudiante.
log "3/4 Iniciando el editor."
docker rm -f "$CONTENEDOR" >/dev/null 2>&1 || true
docker run -d \
    --name "$CONTENEDOR" \
    --hostname editor \
    --restart unless-stopped \
    --memory "$MEMORIA" \
    -p "${PUERTO}:8080" \
    -e PASSWORD="$EDITOR_PASSWORD" \
    -v "${VOLUMEN}:/home/coder" \
    "$IMAGEN" >/dev/null

# --- 4. Verificacion ------------------------------------------------------------------------
# /healthz responde cuando code-server esta listo para recibir conexiones.
log "4/4 Esperando que el editor responda."
for intento in $(seq 1 60); do
    if curl -fs -o /dev/null "http://localhost:${PUERTO}/healthz"; then
        break
    fi
    if [ "$intento" -eq 60 ]; then
        log "ERROR: el editor no respondio en 2 minutos. Revise: docker logs ${CONTENEDOR}"
        false
    fi
    sleep 2
done

# IP publica actual, desde el servicio de metadatos de la instancia (IMDSv2). Es solo
# informativa: cambia cada vez que la instancia se enciende.
TOKEN_IMDS="$(curl -fs -X PUT -H 'X-aws-ec2-metadata-token-ttl-seconds: 60' \
    http://169.254.169.254/latest/api/token || true)"
IP_PUBLICA="$(curl -fs -H "X-aws-ec2-metadata-token: ${TOKEN_IMDS}" \
    http://169.254.169.254/latest/meta-data/public-ipv4 || true)"

log "AMBIENTE LISTO. Editor: http://${IP_PUBLICA:-IP_PUBLICA}:${PUERTO}"
