# Wi-Fi USB AIC8800DC no Polvo OS

Documento técnico da integração do adaptador Wi-Fi USB baseado no
chipset AIC8800DC no Polvo OS (Debian 13 Trixie, amd64, live-build).

## 1. Resumo

- **Comportamento esperado:** plugar o adaptador → o sistema reconhece,
  carrega o driver, disponibiliza o firmware, cria a interface Wi-Fi e
  o NetworkManager permite procurar redes e conectar. Nada manual.
- **Driver usado:** `shenmintao/aic8800d80`, branch `main`, commit
  `12ee411369f36330c57db7bb77e55a3a31792208` (2026-12-03), tarball
  sha256 `fc33a4a7b513b94e4d5cabb16eb01f841de30209568f597c0d274a73a1f66d0d`.
- **Módulos reais:** `aic8800_fdrv` (Wi-Fi) e `aic_load_fw`
  (carregador de firmware / Bluetooth). **Não existe módulo chamado
  `aic8800dc`.**
- **Firmware:** só `fw/aic8800DC/` — 22 arquivos em
  `/lib/firmware/aic8800DC/` (lista em
  `config/aic8800/aic8800dc-firmware.txt`).
- **Kernel alvo:** série **6.12.x** do Debian Trixie. O hook descobre
  o kernel instalado no chroot e aborta o build se ele não for 6.12.x.
- **Sem DKMS na imagem final.** Ver §7.

## 2. Por que NÃO o repositório `shenmintao/aic8800dc`

O repositório indicado na tarefa existe, mas está **descontinuado**:

- Último commit: `a87cb2dc` — `docs: redirect users to unified
  driver` (2026-08-09). O README atual diz, literalmente:
  > "Maintenance has moved to [`shenmintao/aic8800d80`](https://github.com/shenmintao/aic8800d80).
  > The newer repository supports AIC8800DC (`a69c:88dc`) and
  > AIC8800DE (`a69c:88de` ...) and receives current Linux kernel
  > compatibility updates. Please use it for new installations."
- O `aic8800dc` só tinha uma branch (`main`), 34 estrelas, 10 forks,
  último código de 2026-06-10 (com correções de kernel até 6.19, mas
  sem manutenção ativa desde então).
- **Limitação prática do `aic8800dc`:** ele não suporta o
  TP-Link Archer TX1U Nano (`3625:0110`). No `aic8800dc`, o
  `aicwf_usb_chipmatch()` só mapeia `a69c:88dc`/`88de` para
  `PRODUCT_ID_AIC8800DC`. No `aic8800d80`, a tabela USB inclui
  `{USB_DEVICE_AND_INTERFACE_INFO(0x3625, 0x0110, ...)}` e o
  chipmatch mapeia `0x0110` (via `PRODUCT_ID_AIC8800DW`) para o
  firmware `aic8800DC`. Como o TX1U Nano é um dos adaptadores
  AIC8800DC mais vendidos, usar o repositório antigo deixaria
  esse hardware sem suporte.
- O `aic8800dc` também tem firmware mais antigo/incompleto:
  15 arquivos em `fw/aic8800DC/`, contra 22 no `aic8800d80`
  (faltam, por exemplo, `fw_adid_8800dc_u02*.bin` e as variantes
  `_h_u02`). Os nomes de firmware declarados via `MODULE_FIRMWARE`
  no `aic8800d80` (`drivers/aic8800/aicwf_firmware.h`) são os 22
  arquivos instalados aqui.
- As regras udev do `aic8800dc` só tratam `a69c:5721`/`5722`. As do
  `aic8800d80` tratam `5721`–`5727`, `572a`, `572c`, `572f`, `5730`,
  `5732` e o caso Pandora `1111:1111` (com `usb_modeswitch`).

**Decisão:** usar o `aic8800d80` unificado, conforme a indicação
explícita do próprio mantenedor. Não houve "substituição sem
verificar": a procedência é o mesmo autor (`shenmintao`), o mesmo
código-base (derivado do driver do Tenda U11) e a migração está
documentada no README do repositório original.

## 3. Hardware suportado (verificado no código)

Tabela USB de `aic8800_fdrv` (`drivers/aic8800/aic8800_fdrv/aicwf_usb.c`,
`aicwf_usb_id_table[]`, com `CONFIG_USB_BT=y`):

| USB ID | Dispositivo | Chip interno |
| --- | --- | --- |
| `a69c:88dc` | AIC8800DC genérico | AIC8800DC |
| `a69c:88de` | AIC8800DE (variante DC) | AIC8800DC |
| `3625:0110` | TP-Link Archer TX1U Nano | AIC8800DW → firmware `aic8800DC` |
| `a69c:88dd` | AIC8800DW | AIC8800DW → firmware `aic8800DC` |

Modo storage (antes do switch): o adaptador pode aparecer primeiro
como `a69c:5721` ou `a69c:5722` (disco USB). A regra udev
`aic.rules` faz `eject` desse disco, o que faz o dispositivo
reaparecer no modo Wi-Fi (`88dc`/`88de`). Sem a regra, o adaptador
fica preso como pendrive. Outros PIDs de storage cobertos pelo
`aic.rules` do `aic8800d80`: `5723`–`5727`, `572a`, `572c`, `572f`,
`5730`, `5732`.

**Não confundir com o AIC8800D80** (`a69c:8d81`, Tenda U11 etc.):
é outro chip, com outro firmware (`aic8800D80/`), embora use o mesmo
driver unificado. Esta integração instala **só** o firmware DC.

## 4. Compatibilidade de kernel

- **Debian 13 Trixie, série 6.12.x LTS.** No momento da verificação
  (2026-12-06), o metapacote `linux-image-amd64` em trixie era
  `6.12.117-1` (main; `6.12.118-1` em security, conforme o índice
  de pacotes). O número de patch muda a cada point release — por
  isso o hook **não fixa** `6.12.117` nem `6.12.118`: ele descobre
  o kernel instalado no chroot (`/lib/modules/*-amd64`) e exige
  a série `6.12.*`.
- **Evidência de funcionamento em 6.12.x:** o README do
  `aic8800d80` cita a issue #110 — usuário com Debian 13 e kernel
  `6.12.111+deb13-amd64` relatando Wi-Fi funcionando, inclusive
  após reboot e reconexão USB (com a branch `legacy-mcu1`, ver §5).
  O próprio README do driver diz "Tested on Linux kernel 6.16
  with Ubuntu 25.04 and 6.1.0.27 with Debian 12".
- **Armadilha do `uname -r`:** dentro do chroot do live-build,
  `uname -r` retorna o kernel do **host** do GitHub Actions, não
  o kernel da ISO. O Makefile do driver usa
  `KVER := $(shell uname -r)` — se o hook chamasse `make` sem
  argumentos, compilaria contra o kernel errado. O hook passa
  `KVER`, `KDIR` e `MODDESTDIR` explicitamente na linha de comando
  (em GNU make, variável de linha de comando vence a do Makefile).
- **trixie-backports (kernel 7.3.x):** NÃO suportado por esta
  integração. O hook aborta o build para qualquer kernel fora de
  6.12.x, a menos que `AIC8800_ALLOW_UNTESTED_KERNEL=1` seja
  passado explicitamente. O código tem referências a
  `KERNEL_VERSION(7, 1, 0)` / `(7, 3, 0)` para o cfg80211, mas
  isso não é uma validação de compilação em 7.x — revalidar antes
  de liberar.

## 5. Branch `main` vs `legacy-mcu1` — o ponto mais importante

O hardware AIC8800DC/DW tem duas revisões de MCU, e **o firmware
certo depende da revisão**:

- `main` — para `chip_mcu_id=0` ou revisão desconhecida (padrão
  do upstream).
- `legacy-mcu1` — para `chip_id=7, chip_mcu_id=1`. Com o firmware
  errado, o upload trava de forma determinística em `0x170400`
  (`cmd timed-out / bin upload fail`).

Verificado aqui: as duas branches têm os **mesmos 22 nomes** de
arquivo em `fw/aic8800DC/`, mas o **conteúdo de 13 deles difere**
(sha256 comparados entre `main` @ `12ee411` e `legacy-mcu1` @
`04a6ee9` — ver relatório final). Não dá para instalar as duas ao
mesmo tempo (mesmos caminhos em `/lib/firmware/aic8800DC/`).

**Decisão:** a ISO usa `main` por padrão. Como a revisão do MCU só
é conhecida com o hardware em mãos (log do driver), o diagnóstico
(`polvo-wifi-diagnose`, §9) aponta o sintoma e a correção é
refazer o build com:

```sh
AIC8800_BRANCH=legacy-mcu1 ./scripts/build-local.sh
# (o hook lê a variável; o commit/sha da legacy estão pinados nele)
```

Pin da legacy: commit `04a6ee95ef799ffaa74d9f1513ffffc1e942f327`
(2026-11-30), tarball sha256
`f83b2c038b9407b0619338992cebf8389c0b9074866c1b61534063a38a5bbf1d`.

## 6. O que o hook faz (passo a passo)

Arquivo: `config/hooks/live/0200-install-aic8800.hook.chroot`
(nome canônico do live-build: `config/hooks/live/*.hook.chroot`,
executado dentro do chroot).

1. Fixa branch/commit/sha256 (falha se `AIC8800_BRANCH` for inválido).
2. Descobre o kernel alvo em `/lib/modules/*-amd64` — exige
   exatamente um; aborta se zero ou mais de um.
3. Exige série 6.12.x (ou `AIC8800_ALLOW_UNTESTED_KERNEL=1`).
4. Instala dependências temporárias (`ca-certificates`, `curl`,
   `xz-utils`, `build-essential`, `bc`, `kmod`) e os headers exatos
   (`linux-headers-$KVER`), conferindo `/lib/modules/$KVER/build`.
5. Baixa o tarball do commit pinado, verifica o sha256 e extrai.
6. Compila com `KVER`/`KDIR`/`MODDESTDIR` explícitos.
7. Instala `aic8800_fdrv.ko` e `aic_load_fw.ko` em
   `/lib/modules/$KVER/kernel/drivers/net/wireless/aic8800/`.
8. Remove qualquer `/lib/firmware/aic8800*` antigo e instala só
   `fw/aic8800DC/` (22 arquivos — falha se o número diferir).
9. Instala `aic.rules` em `/usr/lib/udev/rules.d/` e, se presente,
   a config `usb_modeswitch` `1111:1111`.
10. Roda `depmod -a $KVER` e verifica `modules.dep`.
11. Verifica: vermagic == `$KVER`; `modinfo` lista firmware
    `aic8800DC/` e os aliases `vA69Cp88DC` e `v3625p0110`;
    `/etc/modprobe.d/aic8800.conf` existe e cita `aic_load_fw`.
12. Remove as dependências de compilação e os headers
    (`apt-get purge` + `autoremove` + `clean`) — NUNCA
    `ca-certificates` (Fase 26: sem ele a loja volta a ficar
    vazia) nem `kmod` (runtime) — e re-confere que módulos,
    firmware e o trust store sobreviveram e que não ficou
    `gcc`/`dkms`; roda `depmod` final.

Log do hook (dentro do sistema): `/var/log/aic8800-install.log`.

## 7. Por que não DKMS na imagem Live

DKMS foi avaliado e **rejeitado como mecanismo principal**:

- Exigiria `dkms`, `gcc`, `make` e os headers do kernel **na imagem
  final**, por toda a vida do sistema Live — centenas de MB e uma
  toolchain completa num sistema cuja regra é ser leve.
- No Live, o kernel é fixo (o da ISO): recompilar a cada boot não
  faz sentido; o módulo pré-compilado contra o kernel exato é
  determinístico e mais rápido.
- O `dkms.conf` do upstream existe (`PACKAGE_NAME=aic8800`,
  `PACKAGE_VERSION=1.0.0`, módulos `aic8800_fdrv`, `aic_load_fw` e
  `aic_zlp_quirk`), e **não** foi apagado do fonte — mas não é
  instalado na imagem.

**Ressalva honesta:** no sistema *instalado*, se o usuário atualizar
o kernel via `apt` (ex.: 6.12.117 → 6.12.118), o módulo pré-compilado
deixa de carregar (vermagic). Sem DKMS, a correção é reinstalar o
driver para o novo kernel (o script de diagnóstico aponta isso).
Se o projeto aceitar o custo, o passo seguinte é empacotar o driver
como DKMS **opcional pós-instalação** (fonte em `/usr/src/`, pacote
`dkms` instalado só no sistema instalado, não no Live) — isso não
foi implementado aqui para não inflar a ISO sem decisão sua.

## 8. Persistência: Live e sistema instalado

Tudo que o hook instala vai para dentro do chroot, que vira o
squashfs da ISO **e** a raiz copiada pelo instalador:

- Live: funciona ao boot, sem nada manual (módulo + firmware +
  udev + modprobe já estão na imagem).
- Instalado (`debian-installer live`, via `debian-installer-launcher`): os mesmos
  arquivos são copiados para o disco, porque o instalador copia
  o sistema live. Nenhum arquivo temporário de build é necessário
  em runtime — o fonte é apagado pelo hook (`trap` + `rm -rf`).
- `config/package-lists/polvo.list.chroot` inclui
  `network-manager`, `wpasupplicant`, `wireless-regdb`, `iw`,
  `rfkill`, `usb-modeswitch` e `usbutils` — todos persistem.
- Os headers NÃO estão na lista de pacotes: o hook instala
  `linux-headers-$KVER` (exato do kernel da ISO) e o purga ao
  final. Se o hook falhar, o build aborta — não há risco de a
  ISO sair com headers por acidente sem o módulo.

## 9. NetworkManager

Nenhum gerenciador de rede próprio foi implementado — o
NetworkManager já resolve:

- A interface Wi-Fi é criada pelo `aic8800_fdrv` (cfg80211) e
  aparece como `wlan*`/`wl*`; o NM a detecta automaticamente.
- Scan/conexão/reconexão: `nmcli device wifi list`,
  `nmcli device wifi connect <SSID> password <senha>`, ou a
  interface gráfica (o NM salva as redes e reconecta sozinho).
- Nenhuma configuração de NM foi sobrescrita: não há
  `unmanaged-devices` nem MAC randomization forçado — o driver
  é out-of-tree e qualquer override de NM seria uma hipótese
  não validada. Se um adaptador específico apresentar falha de
  scan, o primeiro teste é o diagnóstico (§10), não um override.

## 10. Diagnóstico no sistema

```sh
sudo polvo-wifi-diagnose
```

O script (em `config/includes.chroot/usr/local/sbin/`,
só leitura) verifica: adaptador no `lsusb`, módulos carregados,
firmware (22 arquivos), interface (`iw dev`), NM vendo wifi,
linhas `aic*` no `dmesg` (inclui `chip_mcu_id` e `0x170400`) e
regras udev/modprobe. Saída 0 = ok, 1 = há falhas.

Para logs detalhados do driver (antes de reproduzir a falha):

```sh
sudo tee /etc/modprobe.d/aic8800-debug.conf >/dev/null <<'EOF'
options aic8800_fdrv aicwf_dbg_level=527
options aic_load_fw aicwf_dbg_level=15
EOF
# recarregar os módulos (ou reboot) e reproduzir; depois remover o arquivo
```

## 11. Testes

Verificação automatizada: `scripts/verify-aic8800.sh`
(arquivos, vermagic, depmod, firmware contra o manifesto, udev,
modprobe, NM presente, ausência de gcc/dkms na imagem). Uso:

```sh
./scripts/verify-aic8800.sh --root /caminho/do/chroot --kver 6.12.117+deb13-amd64
```

Resultados obtidos neste ambiente — ver o relatório final entregue
junto com esta implementação (não repetir números aqui sem conferir
o relatório). Em particular:

- **O `modprobe --dry-run` do hook e do `verify-aic8800.sh` verifica
  apenas a resolução de dependências** (o `modules.dep` resolve
  `aic8800_fdrv` e o seu `softdep aic_load_fw`). Ele **não** comprova
  o carregamento real do módulo, **não** resolve os símbolos contra
  o kernel (símbolos desconhecidos só falham no `insmod`, contra o
  kernel rodando) e **não** verifica a presença do firmware. A prova
  real continua sendo boot + `lsmod` + `dmesg` com o adaptador.
- **NÃO foi feito teste físico de conexão Wi-Fi.** Não havia
  adaptador AIC8800DC neste ambiente nem hardware real para
  plugar. O que foi validado é compilação/instalação/artefatos;
  scan e associação numa rede real dependem de validação física
  com o adaptador (roteiro no §12).
- **NÃO foi feito boot da ISO em QEMU aqui** (a menos que o
  relatório final diga o contrário com evidência).

## 12. Roteiro de validação física (para fazer com o adaptador)

1. Gravar a ISO, bootar o Live, plugar o adaptador.
2. `lsusb` deve mostrar `a69c:88dc` (ou `88de` / `3625:0110`).
3. `sudo polvo-wifi-diagnose` — tudo OK.
4. `nmcli device wifi list` — redes visíveis.
5. Conectar numa rede 2,4 GHz e numa 5 GHz; `ping` / navegar.
6. Rebootar o Live, repetir 2–5 (persistência do Live).
7. Instalar no disco, rebootar sem o Live USB, repetir 2–5.
8. Se `dmesg` mostrar `chip_mcu_id=1` e erro `0x170400`:
   rebuild com `AIC8800_BRANCH=legacy-mcu1` e repetir.

## 13. Limitações conhecidas

- **Bluetooth:** o driver unificado usa o `btusb` padrão do kernel
  para o BT dos adaptadores combo; não há módulo `aic_btusb`
  (aposentado). BT não foi validado aqui e não é o escopo desta
  tarefa (Wi-Fi). Para `368b:8d81`/`a69c:8d81` existe ainda o
  `aic_zlp_quirk`, **não instalado** — ele só se aplica ao D80,
  não ao DC.
- **Atualização de kernel no sistema instalado:** ver §7 — o módulo
  é amarrado ao kernel da ISO; atualizar o kernel sem reinstalar
  o driver quebra o Wi-Fi até a reinstalação.
- **Secure Boot:** módulo out-of-tree não assinado. Com Secure Boot
  ativado, o kernel pode recusar o carregamento. A ISO não assina
  o módulo; documentar/desativar Secure Boot ou assinar com MOK
  é trabalho futuro (o instalador do upstream checa Secure Boot
  e avisa).
- **Revisão de hardware desconhecida:** sem o adaptador em mãos,
  não é possível saber se o hardware-alvo é `chip_mcu_id=0`
  (main) ou `1` (legacy-mcu1). A ISO padrão usa `main`; ver §5.
- **Firmware é binário proprietário** (blobs da AICSemi, sem
  código-fonte). Licença do driver: GPL-2.0-only (ver `LICENSE`
  no `aic8800d80`); os blobs de firmware seguem os termos do
  fabricante.
