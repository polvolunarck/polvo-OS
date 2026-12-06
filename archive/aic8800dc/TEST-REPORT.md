# TEST-REPORT — teste de compilação do driver AIC8800DC em chroot Trixie

## Status

**Pendente.** O teste de compilação do driver num chroot Debian 13
Trixie 6.12.x estava em andamento quando o driver foi suspenso da
Polvo OS 0.1 (2026-12-06, ~19:23 -03). Por decisão do usuário, o
teste pode terminar normalmente e o relatório dele fica aqui,
separado da 0.1 — o resultado valida (ou não) o trabalho arquivado,
não a ISO 0.1.

## Quando o resultado chegar

Preencher abaixo com os valores reais, no formato pedido:

```text
BUILD STATUS:
KERNEL VERSION:
DRIVER SOURCE:
DRIVER VERSION:
MODULE BUILD:
MODULE VERMAGIC:
KERNEL VERMAGIC:
FIRMWARE:
MODPROBE:
VERIFY-AIC8800:
ISO SIZE:
```

Observações:

- O teste roda o hook da versão **pré-isolamento** ou **pós-Fase 1**,
  conforme o momento em que ele copiou os arquivos do projeto.
  A versão do hook fica registrada no log do teste: a versão
  pós-Fase 1 registra a linha `modprobe --dry-run ok`.
- `ISO SIZE` não se aplica a este teste (é um teste de chroot,
  não um build de ISO).
- A interface Wi-Fi criada e o teste físico com o adaptador
  continuam dependendo de hardware real e não fazem parte
  deste relatório.

## Status provisório — 2026-12-06 22:30 UTC (19:30 -03)

**Não conclusivo: a compilação do driver nunca foi alcançada.**
O teste travou na criação do chroot, antes de compilar qualquer
módulo. Log: `/tmp/aic-test-result.log` (última escrita
2026-12-06T22:29:10Z; nenhum processo do teste visível e nenhuma
nova linha no log na checagem das 22:30 UTC).

Tentativas registradas no log:

- Tentativa 1 (22:06–22:08 UTC): `debootstrap` falhou (exit 1) —
  `base-files` postinst sem permissão (`chown /var/mail`,
  `mknod /dev/null`, `mount /sys` negados). Host com apenas
  `cap_net_admin, cap_net_raw, cap_sys_ptrace, cap_sys_boot`,
  seccomp ativo e `NoNewPrivs:1`; `mknod` continua EPERM mesmo
  em user namespace.
- Tentativa 2 (22:20 UTC): `--variant=fakechroot` sem ambiente
  fakechroot iniciado (exit 1).
- Tentativa 2b (22:20–22:21 UTC): `fakechroot fakeroot
  debootstrap` falhou (exit 1) — `dpkg-deb -f Version` sob
  fakechroot; `tar: .: Cannot mkdir`.
- Tentativa 3 (22:22–22:26 UTC): fakechroot em caminho real
  `/home/hatch/polvo-test-chroot` falhou (exit 1) na segunda
  fase do `dpkg` (`cron-daemon-common`).
- Tentativa 3b (22:28 UTC): segunda fase em chroot simples
  falhou (exit 1) — `/dev/null`: "Too many levels of symbolic
  links".
- Tentativa 3c (22:29 UTC): bind de `/dev`, `/proc`, `/sys`
  falhou; segunda fase interna exit 1. Atenção: a linha final
  registra `SECOND_STAGE3C_EXIT=0` — o exit 0 externo mascara
  a falha interna (`SECOND_STAGE_INNER_EXIT=1`).

O que **não** foi testado (sem evidência no log):

- `BUILD STATUS`, `KERNEL VERSION`, `MODULE BUILD`,
  `MODULE VERMAGIC`, `KERNEL VERMAGIC`, `FIRMWARE`, `MODPROBE`,
  `VERIFY-AIC8800`: nenhum valor — o hook nunca rodou.
  O log contém 0 ocorrências de `modprobe --dry-run ok`, e
  `/home/hatch/polvo-test-chroot/lib/modules/` não existe.
- Nada aqui prova que o driver não compila; prova apenas que
  este ambiente (sandbox sem privilégios para `mknod`/`mount`)
  não consegue montar o chroot Trixie.

Decisão pendente com o usuário: encerrar o teste local como
inconclusivo e arquivar este relatório como está, ou retomar a
validação do driver arquivado num ambiente adequado (host Debian
com `live-build`/root real, ou GitHub Actions) — o mesmo tipo de
limitação de privilégios que o item P7 da auditoria aponta para
o `--privileged` no workflow.
