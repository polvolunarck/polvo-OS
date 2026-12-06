# archive/aic8800dc — driver Wi-Fi USB AIC8800DC (suspenso na 0.1)

## Status

**Suspenso na Polvo OS 0.1** por decisão de escopo em 2026-12-06:
a 0.1 será uma ISO funcional sem este driver, com rede convencional
do Debian (NetworkManager + drivers já incluídos no kernel).

Nada aqui foi apagado. Todo o trabalho de integração do driver está
preservado neste diretório, com as correções da Fase 1 já aplicadas
(`modprobe --dry-run` no hook e no verify, correção do falso OK no
`polvo-wifi-diagnose`, documentação corrigida).

## Conteúdo

| Arquivo | Origem no projeto |
| --- | --- |
| `hooks/live/0100-install-aic8800.hook.chroot` | `config/hooks/live/` |
| `includes.chroot/etc/modprobe.d/aic8800.conf` | `config/includes.chroot/etc/modprobe.d/` |
| `includes.chroot/usr/local/sbin/polvo-wifi-diagnose` | `config/includes.chroot/usr/local/sbin/` |
| `config-aic8800/README.md` | `config/aic8800/README.md` |
| `config-aic8800/aic8800dc-firmware.txt` | `config/aic8800/aic8800dc-firmware.txt` |
| `scripts/verify-aic8800.sh` | `scripts/verify-aic8800.sh` |
| `docs/wifi-aic8800dc.md` | `docs/wifi-aic8800dc.md` |
| `TEST-REPORT.md` | relatório do teste de compilação em chroot |

## Pin do driver (na data da suspensão)

- Fonte: `shenmintao/aic8800d80` (unificado), branch `main`
- Commit: `12ee411369f36330c57db7bb77e55a3a31792208` (2026-12-03)
- Tarball sha256: `fc33a4a7b513b94e4d5cabb16eb01f841de30209568f597c0d274a73a1f66d0d`
- Alternativa: branch `legacy-mcu1` @ `04a6ee95ef799ffaa74d9f1513ffffc1e942f327`
  (hardware `chip_mcu_id=1`)
- Módulos: `aic8800_fdrv` + `aic_load_fw`
- Firmware: só `fw/aic8800DC/` — 22 arquivos
- Kernel alvo: série 6.12.x do Debian Trixie
- Detalhes completos em `docs/wifi-aic8800dc.md` (neste arquivo)

## Por que este diretório não entra na ISO

O `live-build` só lê `config/`, `auto/` e `.github/`. Tudo aqui está
fora de `config/`, então nenhum arquivo deste arquivo é copiado para
o chroot nem para a ISO. A verificação é um `grep -ri aic8800`
em `config/`, `scripts/`, `.github/` e `auto/` — tem que dar zero.

## Reativação (versão futura)

1. Copiar cada arquivo de volta ao caminho de origem da tabela acima.
2. Recolocar `linux-headers-amd64` em
   `config/package-lists/polvo.list.chroot`, na seção de rede.
3. Recolocar no workflow (`.github/workflows/build-iso.yml`) o
   `env: AIC8800_BRANCH: main` e o passo de verificação do driver
   no chroot.
4. Recolocar em `scripts/verify-iso.sh` o bloco de verificação do
   driver contra o chroot.
5. Atualizar `README.md` e `docs/installation.md` (o adaptador
   passa a ser suportado) e revisar o pin: confirmar se o commit
   acima ainda é o HEAD recomendado do `aic8800d80` e se a série
   do kernel da ISO continua sendo a 6.12.x.
6. Revalidar a compilação num chroot com o kernel exato da ISO
   antes de qualquer release com o driver.
