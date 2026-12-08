#!/bin/bash
PORTA=/dev/ttyUSB0
PIDS=$(fuser $PORTA 2>/dev/null)
ORIGINAL=$(stty -F $PORTA -g)

restaura() {
  stty -F $PORTA $ORIGINAL
  [ -n "$PIDS" ] && kill -CONT $PIDS
}
trap restaura EXIT
trap 'exit 1' INT TERM HUP

[ -n "$PIDS" ] && kill -STOP $PIDS
exec 3<>$PORTA

for B in 2400 4800 9600 19200 38400 57600 115200; do
  stty -F $PORTA $B cs8 -parenb -cstopb raw -echo min 0 time 10
  timeout 1 cat <&3 >/dev/null
  printf '\005' >&3
  echo "=== $B ==="
  timeout 2 cat <&3 | od -A n -t x1z
done

### Exemplo de resultado de teste:
#
# === 9600 ===
# 02 30 30 30 30 30 03                             >.00000.<
#
# === 9600 ===
# 02 30 30 33 33 30 03                             >.00330.<
#
# A balança em 9600 baud, com 8 bits de dados, sem paridade e 1 stop bit, igual ao que está configurado no sistema.
#
# Ela respondeu somente nessa velocidade, com um quadro válido (02 início, peso, 03 fim):
#
# No 1º teste veio 00000, ou seja, balança zerada.
# No 2º veio 00330, provavelmente 0,330 kg. 

### Falha no final do teste:
#
# O erro "unable to perform all requested operations" aparece depois do bloco de 115200, 
# pode ser resultado da restauração da configuração original no fim do script. 
# Para conferir se a porta voltou ao normal:
# 
# stty -F /dev/ttyUSB0 speed
# 
# Se não retornar 9600, ajuste:
# 
# stty -F /dev/ttyUSB0 9600 cs8 -parenb -cstopb
