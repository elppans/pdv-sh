#!/bin/bash

# ============================================
# Script para desativar suspensão/hibernação da rede (Wi-Fi e Ethernet)
# Compatível com Ubuntu 16.x e 22.x
#
# Links:
# https://elppans.github.io/doc-linux/ubuntu_otimizacao_de_rede_e_comunicacao
# https://elppans.github.io/doc-linux/linux_comandos_para_analise_rede_local
# https://elppans.github.io/doc-linux/ubuntu_monitorar_consumo_de_energia
# https://github.com/elppans/doc-linux/blob/main/desabilitar_economia_energia_rede_no_linux.txt
#
# ============================================

echo ">>> Desativando economia de energia do Wi-Fi..."
for iface in $(iw dev | awk '$1=="Interface"{print $2}'); do
    sudo iwconfig $iface power off
    echo "Wi-Fi $iface configurado para não dormir."
done

echo ">>> Configurando NetworkManager para manter Wi-Fi ativo..."
sudo mkdir -p /etc/NetworkManager/conf.d
echo "[connection]
wifi.powersave = 2" | sudo tee /etc/NetworkManager/conf.d/default-wifi-powersave-off.conf > /dev/null
sudo systemctl restart NetworkManager

echo ">>> Desativando economia de energia do PCIe (Ethernet)..."
# Adiciona parâmetro ao GRUB
sudo sed -i 's/GRUB_CMDLINE_LINUX_DEFAULT="/GRUB_CMDLINE_LINUX_DEFAULT="pcie_aspm=off /' /etc/default/grub
sudo update-grub
# Verificar se a opção está realmente sendo usada:
# grep -o 'pcie_aspm=[^ ]*' /proc/cmdline # Verificar se o sistema iniciou com a opção
# grep 'pcie_aspm' /boot/grub/grub.cfg # Verificar se a configuração foi gravada no boot legacy
# grep 'pcie_aspm' /boot/efi/EFI/ubuntu/grub.cfg # Verificar se a configuração foi gravada no boot EFI

echo ">>> Desativando Wake-on-LAN em todas interfaces Ethernet..."
for iface in $(ls /sys/class/net | grep -E '^eth|^en'); do
    sudo ethtool -s $iface wol d
    echo "Ethernet $iface configurada sem Wake-on-LAN."
    # Torna permanente
    sudo bash -c "echo -e '#!/bin/sh\nethtool -s $iface wol d' > /etc/network/if-up.d/disable-${iface}-power"
    sudo chmod +x /etc/network/if-up.d/disable-${iface}-power
done

echo ">>> Criando regra udev para garantir persistência..."
sudo bash -c 'cat > /etc/udev/rules.d/10-network-card.rules <<EOF
ACTION=="add", SUBSYSTEM=="net", KERNEL=="eth*", RUN+="/usr/sbin/ethtool -s %k wol d"
ACTION=="add", SUBSYSTEM=="net", KERNEL=="wlan*", RUN+="/sbin/iwconfig %k power off"
EOF'

###
# Otimizando dns
sudo sed -i 's/^hosts:          files.*/hosts:          files dns/' /etc/nsswitch.conf

# Desabilitar IPv6, fazer otimização de rede do Ubuntu (Kernel TCP Tuning) e configurar Mitigação na Infraestrutura / Backend
echo -e '
# Desabilitar IPV6 no Sistema
net.ipv6.conf.all.disable_ipv6 = 1
net.ipv6.conf.default.disable_ipv6 = 1
net.ipv6.conf.lo.disable_ipv6 = 1
# Aumenta o tamanho máximo do buffer de recepção TCP
net.core.rmem_max = 16777216
net.core.wmem_max = 16777216
# Ajusta os limites dinâmicos do TCP (min, default, max em bytes)
net.ipv4.tcp_rmem = 4096 87380 16777216
net.ipv4.tcp_wmem = 4096 65536 16777216
# Ativa o TCP Window Scaling (essencial para conexões de alta latência)
net.ipv4.tcp_window_scaling = 1
# MTU/MSS Probing, para resolver encapsulamento (VPN/SD-WAN) e evitar TLS fragmentados
net.ipv4.tcp_mtu_probing = 1
' | sudo tee /etc/sysctl.d/99-sysctl.conf | sudo tee -a /dev/null

# Ver como ficou o arquivo:
# cat /etc/sysctl.d/99-sysctl.conf

# Aplicar as configurações e reiniciar o sistema
sudo sysctl -p
# reboot

###
echo ">>> Todas as configurações aplicadas. Reinicie o sistema para garantir efeito completo."

