#!/bin/bash

# 127.0.0.1:8080/display2
# Saída:
# Tela principal = Cliente
# Toque na tela  = Operador

# ==============================
# Configurações iniciais
# ==============================

# Monitor do OPERADOR

XOPERADOR='eDP-1'		        			# Porta de vídeo com Touch 
RESOLUCAO_OPERADOR="1920x1080"					# Resolução suportada pelo monitor
RATE_OPERADOR="60"		        			# Frame Rate suportada pelo monitor
LARGURA_OPERADOR=$(echo "$RESOLUCAO_OPERADOR" | cut -d'x' -f1)	# Ex.: 1920
ALTURA_OPERADOR=$(echo "$RESOLUCAO_OPERADOR" | cut -d'x' -f2)	# Ex.: 1080
POSICAO_OPERADOR="${LARGURA_OPERADOR}x0"
POSICAOX1="$(echo $POSICAO_OPERADOR | sed 's/x/,/')"

# Monitor do CLIENTE
XCLIENTE='VGA-1'					        # Porta de vídeo do Cliente
RESOLUCAO_CLIENTE="1024x768"					# Resolução suportada pelo monitor
RATE_CLIENTE="60"		        			# Frame Rate suportada pelo monitor
LARGURA_CLIENTE=$(echo "$RESOLUCAO_CLIENTE" | cut -d'x' -f1)	# Ex.: 800
ALTURA_CLIENTE=$(echo "$RESOLUCAO_CLIENTE" | cut -d'x' -f2)	# Ex.: 600
POSICAO_CLIENTE="${LARGURA_CLIENTE}x0"
POSICAOX2="$(echo $POSICAO_CLIENTE | sed 's/x/,/')"

# Indicar em qual monitor a aplicação deve permanecer após iniciar (Monitor 1 = POSICAOX1 / Monitor 2 = POSICAOX2)
MONITOR_JAVA="$POSICAOX1"
MONITOR_INTERFACE="$POSICAOX2"

# Número de IDENTIFICAÇÃO do Touch do PDV. 
# Para verificar qual o número, use o comando "xinput --list" (Apenas em GUI)
XINPUT_IDTOUCH="11"

export XOPERADOR
export RESOLUCAO_OPERADOR
export RATE_OPERADOR
export LARGURA_OPERADOR
export ALTURA_OPERADOR
export POSICAO_OPERADOR
export POSICAOX1
export XCLIENTE
export RESOLUCAO_CLIENTE
export RATE_CLIENTE
export LARGURA_CLIENTE
export ALTURA_CLIENTE
export POSICAO_CLIENTE
export POSICAOX2
export MONITOR_JAVA
export MONITOR_INTERFACE
export XINPUT_IDTOUCH

rm -rf /tmp/xmonitor.txt &>>/dev/null

echo -e "
XOPERADOR          = $XOPERADOR
RESOLUCAO_OPERADOR = $RESOLUCAO_OPERADOR
RATE_OPERADOR      = $RATE_OPERADOR
LARGURA_OPERADOR   = $LARGURA_OPERADOR
ALTURA_OPERADOR    = $ALTURA_OPERADOR
POSICAO_OPERADOR   = $POSICAO_OPERADOR
POSICAOX1          = $POSICAOX1
XCLIENTE           = $XCLIENTE
RESOLUCAO_CLIENTE  = $RESOLUCAO_CLIENTE
RATE_CLIENTE       = $RATE_CLIENTE
LARGURA_CLIENTE    = $LARGURA_CLIENTE
ALTURA_CLIENTE     = $ALTURA_CLIENTE
POSICAO_CLIENTE    = $POSICAO_CLIENTE
POSICAOX2          = $POSICAOX2
MONITOR_JAVA       = $MONITOR_JAVA
MONITOR_INTERFACE  = $MONITOR_INTERFACE
XINPUT_IDTOUCH     = $XINPUT_IDTOUCH
" >>/tmp/xmonitor.txt

# ==============================
# Funções
# ==============================

configurar_monitores() {
echo -e "
	xrandr --auto --output "$XOPERADOR" --mode "$RESOLUCAO_OPERADOR" --pos 0x0 --rate "$RATE_OPERADOR" \
--auto --output "$XCLIENTE" --mode "$RESOLUCAO_CLIENTE"  --pos "$POSICAO_OPERADOR" --rate "$RATE_CLIENTE"
" >>/tmp/xmonitor.txt

	xrandr --auto --output "$XOPERADOR" --mode "$RESOLUCAO_OPERADOR" --pos 0x0 --rate "$RATE_OPERADOR" \
--auto --output "$XCLIENTE" --mode "$RESOLUCAO_CLIENTE"  --pos "$POSICAO_OPERADOR" --rate "$RATE_CLIENTE"

	# centralizar_monitor "$XOPERADOR" "$RESOLUCAO_OPERADOR" # Centralizar o monitor do OPERADOR (Chrome) = (Ainda em codificação)
	# centralizar_monitor "$XCLIENTE" "$RESOLUCAO_CLIENTE"   # Centralizar o monitor do CLIENTE (Java) = (Ainda em codificação)
}

adicionar_resolucao() {
    local PORTA_VIDEO="$1"   # Ex.: HDMI-1, DP-1, eDP-1
    local RES_X="$2"         # Largura, ex.: 1024
    local RES_Y="$3"         # Altura, ex.: 768
    local TAXA="$4"          # Taxa de atualização, ex.: 60

    # Gera o modeline
    local MODELINE
    MODELINE=$(cvt "$RES_X" "$RES_Y" "$TAXA" | grep Modeline | cut -d' ' -f2-)

    # Extrai o nome do modo (primeira palavra do modeline, sem aspas)
    local NOME_MODO
    NOME_MODO=$(echo "$MODELINE" | awk '{print $1}' | tr -d '"')

    # Cria e aplica a resolução
echo -e "
    xrandr --newmode $MODELINE
    xrandr --addmode "$PORTA_VIDEO" "$NOME_MODO" 2>/dev/null || xrandr --addmode "$PORTA_VIDEO" \""$NOME_MODO"\" 2>/dev/null
    xrandr --output "$PORTA_VIDEO" --mode "$NOME_MODO" 2>/dev/null || xrandr --output "$PORTA_VIDEO" --mode \""$NOME_MODO"\" 2>/dev/null
" >>/tmp/xmonitor.txt
    xrandr --newmode $MODELINE
    xrandr --addmode "$PORTA_VIDEO" "$NOME_MODO" 2>/dev/null || xrandr --addmode "$PORTA_VIDEO" \""$NOME_MODO"\" 2>/dev/null
    xrandr --output "$PORTA_VIDEO" --mode "$NOME_MODO" 2>/dev/null || xrandr --output "$PORTA_VIDEO" --mode \""$NOME_MODO"\" 2>/dev/null
}

# Função para definir um Loop/Tempo
sleeping() {
  local time
  time="$1"
  for i in $(seq "$time" -1 1); do
    echo -ne "$i Seg.\r"
    sleep 1
  done
}

sleeping_gui() {
  local tempo_total="$1" # Tempo total em segundos
  local num_segmentos=1  # Número de segmentos (reduzido para 5 para atingir o limite mínimo de 2 segundos) > (Fixo 1 para sem limite)

  local msg_title="Status do progresso"
  local msg_aguarde="Aguarde"
  local msg_seg="seg."
  local msg_fim="Fim da espera"

  # Cálculo dos intervalos de tempo para cada segmento
  # Troca do cálculo dos intervalos para segmento fixo,
  # Funciona melhor com seq + "tempo_total" em vez de "num_segmentos"
  # local intervalo=$(expr "$tempo_total" / "$num_segmentos")
  local intervalo="$num_segmentos"

  # Loop para exibir as mensagens de progresso
  (
    # for i in $(seq "$num_segmentos" -1 1); do
    for i in $(seq "$tempo_total" -1 1); do
      echo "# $msg_aguarde $(expr "$i" \* $intervalo) $msg_seg"
      sleeping "$intervalo"
    done
  ) |
    zenity --progress \
      --title="${msg_title}" \
      --text="${msg_fim}" \
      --percentage=0 \
      --pulsate \
      --auto-close \
      --auto-kill
}

mapear_touchscreens() {
    sleeping_gui 30
    echo -e "
    xinput map-to-output "$XINPUT_IDTOUCH" "$XOPERADOR"
    " >>/tmp/xmonitor.txt
    xinput map-to-output "$XINPUT_IDTOUCH" "$XOPERADOR"
    # xinput map-to-output 12 "$XCLIENTE" &
    ajustar_energia_tela
}

ajustar_energia_tela() {
echo -e "
    xrandr --output "$XOPERADOR" --auto
    xset -dpms
    xset s noblank
    xset s off
" >>/tmp/xmonitor.txt
    xrandr --output "$XOPERADOR" --auto
    # xrandr --output "$XCLIENTE" --auto
    xset -dpms
    xset s noblank
    xset s off
}

centralizar_monitor() {
    local SAIDA="$1"
    local RES_DESEJADA="$2"

    # Resolução física atual do monitor
    local RES_FISICA=$(xrandr | grep -A1 "^$SAIDA " | tail -n1 | awk '{print $1}')
    local LARG_FISICA=$(echo "$RES_FISICA" | cut -d'x' -f1)
    local ALT_FISICA=$(echo "$RES_FISICA" | cut -d'x' -f2)

    # Resolução desejada
    local LARG_DESEJADA=$(echo "$RES_DESEJADA" | cut -d'x' -f1)
    local ALT_DESEJADA=$(echo "$RES_DESEJADA" | cut -d'x' -f2)

    # Cálculo do deslocamento para centralizar
    local OFFSET_X=$(( (LARG_FISICA - LARG_DESEJADA) / 2 ))
    local OFFSET_Y=$(( (ALT_FISICA - ALT_DESEJADA) / 2 ))

    # Aplica resolução e centraliza
    echo -e "
    xrandr --output "$SAIDA" --mode "$RES_DESEJADA" \
           --panning "${LARG_DESEJADA}x${ALT_DESEJADA}+${OFFSET_X}+${OFFSET_Y}" \
           --transform 1,0,0,0,1,0,0,0,1
" >>/tmp/xmonitor.txt
    xrandr --output "$SAIDA" --mode "$RES_DESEJADA" \
           --panning "${LARG_DESEJADA}x${ALT_DESEJADA}+${OFFSET_X}+${OFFSET_Y}" \
           --transform 1,0,0,0,1,0,0,0,1
}

ocultar_cursor() {
    /usr/bin/unclutter 1> /dev/null &
}

# ==============================
# Execução principal
# ==============================

main() {
	adicionar_resolucao "$XOPERADOR" "$LARGURA_OPERADOR" "$ALTURA_OPERADOR" "$RATE_OPERADOR"           # Exemplo: criar resolução 1024x768 a 60Hz na saída HDMI-2 (adicionar_resolucao "HDMI-2" 1024 768 60)
	# adicionar_resolucao "$XCLIENTE" 1024 768 60            # Exemplo: criar resolução 1024x768 a 60Hz na saída DP-1 (adicionar_resolucao "DP-1" 1024 768 60)
	configurar_monitores
	#mapear_touchscreens &
	#sleeping 5
	#ocultar_cursor
}

main

# ==============================
# Configurar no arquivo PDV*.sh
# ==============================

# chmod +x /usr/local/bin/monitor-set.sh
# /usr/local/bin/monitor-set.sh

# ==============================
# Exemplos de comandos
# ==============================

# O comando para adicionar o modo pode dar erro pois há diferenças na execução de acordo com os parâmetros no Script.
#  
# cvt 1920 1080 60 | grep Modeline | cut -d' ' -f2-
# "1920x1080_60.00"  173.00  1920 2048 2248 2576  1080 1083 1088 1120 -hsync +vsync
# cvt 1920 1080 60 | grep Modeline | cut -d' ' -f2- | awk '{print $1}' | tr -d '"'
# 1920x1080_60.00
# cvt 1920 1080 60 | grep Modeline | cut -d' ' -f2- | awk '{print $1}'
# "1920x1080_60.00"
#
# Para adicionar, deve usar exatamente o nome do modo que foi criado:
# xrandr --addmode eDP-1 "1920x1080_60.00"
# xrandr --output eDP-1 --mode "1920x1080_60.00"
