# pdv-sh

Coleção de scripts e utilitários para manutenção, diagnóstico e integração de sistemas de Ponto de Venda (PDV) em Linux.

> Os scripts são específicos para ambientes Zanthus/Zeus, equipamentos periféricos e instalações Ubuntu/Linux. Revise os caminhos, portas e dispositivos antes de executar em outro computador.

## Visão geral

Os scripts deste repositório estão divididos em configuração de periféricos, operação do PDV, monitoramento, manutenção e diagnóstico de hardware.

## Scripts de periféricos

| Script | Descrição |
|---|---|
| [`device_pinpad.sh`](device_pinpad.sh) | Detecta pinpads Gertec pelo identificador USB e atualiza a configuração `Porta=` no `CliSiTef.ini`. |
| [`device_self.sh`](device_self.sh) | Detecta balanças USB/serial, Toledo e Datalogic Magellan. Remove os dispositivos correspondentes em `/dev/ttyS*` e cria links simbólicos para eles em `/dev/ttyS2`, `/dev/ttyS3` e `/dev/ttyS4`. |
| [`device_sweda.sh`](device_sweda.sh) | Detecta impressoras Sweda SL300-S por `/dev/serial/by-id` e atualiza a porta serial no `CONVERSOR.ini`. |
| [`monitor-set.sh`](monitor-set.sh) | Configura monitores do operador e do cliente com `xrandr`, resoluções, taxas de atualização, posição das telas e parâmetros de touch. Também cria e aplica resoluções personalizadas. |
| [`set_keyboard-layout.sh`](set_keyboard-layout.sh) | Executa um loop que verifica a cada cinco segundos o layout do teclado e força o layout `us` caso outro esteja ativo. |

## Scripts de operação do PDV

| Script | Descrição |
|---|---|
| [`pkill-pdv.sh`](pkill-pdv.sh) | Força o encerramento dos processos do PDV, como Java, Chromium e `lnx_receb`, remove o arquivo `ZEUSPDV_EXEC.UNICO` e entra no diretório Java do Zeus. |
| [`pdv-cupom_virtual.sh`](pdv-cupom_virtual.sh) | Depois de 55 segundos, abre o arquivo de cupom virtual em um terminal XTerm associado ao terminal `:0`, acompanhando o arquivo `/Zanthus/Zeus/pdvJava/Q91Q0001.XXX`. |
| [`pdv-monitora.sh`](pdv-monitora.sh) | Inicia em segundo plano uma coleta a cada minuto de carga, memória, processos, sockets, portas, uso de CPU e resposta do serviço Manager. Os dados são gravados em `/root/monit.log`. |
| [`pdv-monitora-8899.sh`](pdv-monitora-8899.sh) | Monitora a porta 8899 e os processos Chromium em segundo plano, registrando as informações a cada dez segundos em `/root/monit8899.log`. |

## Scripts de manutenção e diagnóstico

| Script | Descrição |
|---|---|
| [`limpar_cache`](limpar_cache) | Reinicia o `memcached` e limpa os caches de página e dentries do sistema Linux, além da área de swap do kernel por meio de `vm.drop_caches=3`. |
| [`limpar_logs_manager`](limpar_logs_manager) | Remove diretórios com mais de sete dias e subdiretórios de pelo menos 1 GB dentro de `/usr/local/apache22/htdocs/manager/Logs`. |
| [`pdv-otimiza-pwr-ether.sh`](pdv-otimiza-pwr-ether.sh) | Desativa economia de energia em Wi-Fi, Ethernet e PCIe, configura Wake-on-LAN, registra regras udev persistentes e aplica ajustes do sistema em DNS, IPv6 e buffers/TCP. Pode exigir reinicialização. |
| [`progresso_backup.sh`](progresso_backup.sh) | Exibe o tamanho da origem PostgreSQL, o espaço usado e livre em `/dev/sdc1` e uma estimativa percentual do progresso da cópia. |
| [`smart-check.sh`](smart-check.sh) | Faz diagnóstico completo de disco, logs do kernel, sistema de arquivos, modelo, informações SMART e atributos do disco. Salva a saída em `~/smart.txt` e oferece testes opcionais de saúde, badblocks e localização de LBA. |
| [`temp_upload.sh`](temp_upload.sh) | Envia um arquivo para `https://temp.sh/upload` e imprime o link temporário. Arquivos enviados expiram em três dias e o serviço informa um limite atual de 4 GB. |

## Testes de balança

Há três implementações para detectar a velocidade serial de uma balança Toledo, enviando o comando ENQ (`\x05`) nas taxas 2400, 4800 e 9600 bps:

| Script | Uso |
|---|---|
| [`teste_balanca.sh`](teste_balanca.sh) | Versão Bash. Usa a porta `/dev/ttyUSB0` por padrão, pausa processos que possam estar usando a porta e restaura a configuração serial na saída. |
| [`teste_balanca.py`](teste_balanca.py) | Versão Python. Usa `/dev/ttyS4` por padrão e aceita o dispositivo como argumento: `python3 teste_balanca.py /dev/ttyS4`. |
| [`teste_balanca.php`](teste_balanca.php) | Versão PHP CLI. Usa `/dev/ttyS4` por padrão e aceita o dispositivo como argumento: `php teste_balanca.php /dev/ttyS4`. |

As três versões mostram a resposta em hexadecimal/ASCII e procuram marcadores `0x02` e `0x03` para apresentar o peso recebido.

## Uso geral

Alguns scripts exigem interface gráfica, privilégios administrativos ou dispositivos específicos. Antes de executar:

```bash
chmod +x script.sh
./script.sh
```

Para scripts sem extensão ou com outro nome de arquivo:

```bash
chmod +x limpar_cache limpar_logs_manager
./limpar_cache
./limpar_logs_manager
```

Scripts que alteram rede, disco, relógio do sistema, arquivos de configuração ou processos do PDV devem ser executados somente com permissão do administrador da máquina e após a criação de um backup.

## Dependências comuns

Dependendo do script, podem ser necessários:

- Bash e utilitários GNU/Linux (`find`, `du`, `df`, `pkill`, `stty`, `xrandr`);
- Python 3;
- PHP CLI;
- `sudo`, `iw`, `iwconfig`, `ethtool`, `NetworkManager` e `update-grub`;
- `memcached`, `smartctl`, `hdparm`, `badblocks`, `debugfs` e `fsck`;
- ambiente gráfico X11, `xinput`, `zenity` e `unclutter`;
- `curl` ou `wget`;
- acesso aos diretórios e serviços Zanthus/Zeus;
- periféricos compatíveis com os identificadores USB presentes nos scripts.

## Exemplo: diagnóstico de disco

```bash
chmod +x smart-check.sh
./smart-check.sh
./smart-check.sh --long-test
./smart-check.sh --badblocks
./smart-check.sh --result
./smart-check.sh --lba 123456
```

É possível alterar o disco e a partição usados:

```bash
DISK=/dev/sdb PART=/dev/sdb1 ./smart-check.sh
```

## Exemplo: upload temporário

```bash
chmod +x temp_upload.sh
./temp_upload.sh arquivo.tar.gz
```

Também pode ser chamado diretamente pelo Bash:

```bash
bash <(curl -s https://elppans.github.io/pdv-sh/temp_upload.sh) arquivo.tar.gz
```
