# config/aic8800 — pin do driver

Fonte canônica: `shenmintao/aic8800d80`, branch `main`.

| Item | Valor |
| --- | --- |
| Repositório | https://github.com/shenmintao/aic8800d80 |
| Branch | `main` |
| Commit | `12ee411369f36330c57db7bb77e55a3a31792208` (2026-12-03) |
| Tarball sha256 | `fc33a4a7b513b94e4d5cabb16eb01f841de30209568f597c0d274a73a1f66d0d` |
| Branch alternativa | `legacy-mcu1` @ `04a6ee95ef799ffaa74d9f1513ffffc1e942f327` (2026-11-30), sha256 `f83b2c038b9407b0619338992cebf8389c0b9074866c1b61534063a38a5bbf1d` |

Estes valores estão duplicados no hook
(`config/hooks/live/0100-install-aic8800.hook.chroot`) — o hook é a
fonte executável; este arquivo é a referência legível. Ao atualizar o
commit, atualize os DOIS lugares e o `docs/wifi-aic8800dc.md`.

`aic8800dc-firmware.txt` lista os 22 arquivos de firmware instalados.
