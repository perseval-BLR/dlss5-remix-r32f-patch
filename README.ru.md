# dlss5-bridge — фикс глубины R32_SFLOAT для RTX Remix

[![На кофе](https://img.shields.io/badge/%D0%9D%D0%B0_%D0%BA%D0%BE%D1%84%D0%B5-Boosty-F15F2C?logo=boosty&logoColor=white)](https://boosty.to/perseval/donate) [![Поддержать проект](https://img.shields.io/badge/%D0%9F%D0%BE%D0%B4%D0%B4%D0%B5%D1%80%D0%B6%D0%B0%D1%82%D1%8C_%D0%BF%D1%80%D0%BE%D0%B5%D0%BA%D1%82-Boosty-F15F2C?logo=boosty&logoColor=white)](https://boosty.to/perseval)

Минимальный патч для [NIGos/dlss5-bridge](https://github.com/NIGos/dlss5-bridge) v1.3.0,
который чинит Vulkan-зеркало в играх на **RTX Remix**. Тот же фикс отправлен
в апстрим как [PR #21](https://github.com/NIGos/dlss5-bridge/pull/21)
(против актуального main, где exposure-текстура уже миррорится нативно).

## Проблема

RTX Remix отдаёт NGX глубину как **color-изображение в `R32_SFLOAT`**
(`VkFormat 100`, aspect `COLOR`). Стоковый мост принимал только настоящие
depth-форматы (`D32_SFLOAT` 126, `D24_UNORM_S8_UINT` 129, `D32_SFLOAT_S8_UINT` 130)
и выходил с `the mirror does nothing` — аддон DLSS 5 Neural Rendering не получал
текстуру глубины, и NR-пасс не запускался.

## Фикс

15 строк в `src/vkmirror.inc`:

- принять `VkFormat 100` (`R32_SFLOAT`) как валидный слот глубины;
- копировать его через `CmdCopyImageToBuffer` и барьерить с aspect **COLOR**
  вместо DEPTH (барьер DEPTH на color-изображении невалиден);
- байты уже `R32_FLOAT` — тот же путь shared-texture, что и у `D32_SFLOAT`:
  без распаковки и конвертации.

Собранный аддон лежит в `build/dlss5-bridge.addon64` (сборка MSVC,
`/O2 /MT /std:c++17`). Полный исходник — в `src/`, пересобирается одной
командой `cl` — см. `src/BUILD.txt` (только MSVC, Vulkan SDK не нужен).

Для Remix-игр также обязательно в `dlss5-bridge.cfg`:

```
flags=67
```

(`3` флаги игры | `0x40` AutoExposure — без этого зеркало дохнет на
exposure-текстуре, которую сборка не миррорит).

## Шпаргалка — какой игре что нужно

| | **Half-Life 2 RTX** | **Painkiller RTX** |
| --- | --- | --- |
| Версия Remix | 0.13 | 0.15 |
| RenoDX | v4.7 (работает) | **v4.5 (обязательно — v4.7 виснет)** |
| Ray Reconstruction | **обязательно ВЫКЛ** | можно оставить ВКЛ |
| Frame Generation | держать ВЫКЛ | **держать ВЫКЛ** (ломает оверлей + NR) |
| Opacity Micromap | — | **ВЫКЛ** (освобождает ~5 ГБ VRAM) |
| Vulkan-слой | `VK_LAYER_reshade_hl2` | `VK_LAYER_reshade_pk` |
| Лаунчер | `scripts\hl2rtx_dlss5.bat` | `scripts\painkiller_dlss5.bat` |

Обеим играм: патченый `dlss5-bridge.addon64` из `build\` + `flags=67`
в `dlss5-bridge.cfg` + запуск **только** через bat (обычный `.exe` = нет env =
нет слоя ReShade).

## Проверено на

| Игра | Remix | RenoDX | Результат |
| --- | --- | --- | --- |
| Half-Life 2 RTX | 0.13 | v4.7 | полный NR, `feature 18 evaluation succeeded (count=60+)` |
| Painkiller RTX | 0.15 | v4.5 | NR работает (`count=60`, `workset pool exhausted: 0`) |

## Установка

> **Требуется:** GPU RTX 50-серии, драйвер NVIDIA 616.56+, утёкший
> `nvngx_dlssnr.dll` 310.8.0 и аддон DLSS 5 Neural Rendering
> (например, RenoDX `renodx-dlss5.addon64`). В этом репозитории только патч
> моста — DLL от NVIDIA не прикладываются.

### Half-Life 2 RTX (Remix 0.13)

1. В `bin\.trex` (рядом с `bin` у `hl2.exe`) замените `dlss5-bridge.addon64`
   на файл из `build\`.
2. Убедитесь, что в `dlss5-bridge.cfg` есть `flags=67` (и `vk_mirror=1`).
3. **Ray Reconstruction должен быть ВЫКЛЮЧЕН** (`rtx.enableRayReconstruction = False`
   в меню Remix) — иначе SR-фича не создаётся.
4. ReShade должен грузиться изолированным Vulkan-слоем (env-гейт, например
   `VK_LAYER_reshade_hl2`), запуск строго через `scripts\hl2rtx_dlss5.bat` —
   обычный запуск `.exe` не ставит env → нет слоя → нет меню ReShade.
5. Запуск через bat. В игре: **Home** — меню ReShade, **F6** — NR вкл/выкл,
   **Alt+X** — меню Remix. Frame Generation в Remix **не включать**.

### Painkiller RTX (Remix 0.15)

1. В `Bin\.trex` замените `dlss5-bridge.addon64` на файл из `build\`.
2. `dlss5-bridge.cfg`: `flags=67`, `vk_mirror=1`.
3. **Обязательно RenoDX v4.5** — v4.7 виснет с `workset pool exhausted`
   после 1 кадра (его GPU-fence рециклинг не сливается под Remix 0.15).
4. **Frame Generation держать ВЫКЛЮЧЕННЫМ** (`rtx.dlfg.enable = False`) —
   ломает оверлей ReShade и NR.
5. **Opacity Micromap выключить** (`rtx.opacityMicromap.enable = False`) —
   освобождает ~5 ГБ VRAM.
6. Ray Reconstruction можно оставить включённым (в отличие от HL2 RTX,
   SR-фича создаётся и так).
7. Запуск через `scripts\painkiller_dlss5.bat` (env-гейтед слой
   `VK_LAYER_reshade_pk`).

## Что мешало, по порядку («слои луковицы»)

1. Ray Reconstruction глушил SR-фичу → выключить RR (только HL2 RTX).
2. Exposure-текстура → `flags=67`.
3. Глубина `R32_SFLOAT` не миррорилась → **этот патч** (главная работа).
4. synth-путь (`vk_mirror=0`) под Remix не армится — тупик, не использовать.
5. Painkiller: VRAM (OMM off), RenoDX v4.7 виснет → v4.5, запуск мимо bat,
   случайный Frame Gen.

## Файлы

```
patch/vkmirror-r32sfloat-remix.patch   diff (применяется к src/vkmirror.inc)
patch/vkmirror.inc.patched             пропатченный файл, готов к замене
build/dlss5-bridge.addon64             собранный пропатченный аддон
src/                                   полный пересобираемый исходник + BUILD.txt
scripts/hl2rtx_dlss5.bat               лаунчер HL2 RTX (env-гейтед слой)
scripts/painkiller_dlss5.bat            лаунчер Painkiller RTX
```

## Лицензия

MIT — как у оригинального моста (см. `LICENSE`). Апстрим:
[NIGos/dlss5-bridge](https://github.com/NIGos/dlss5-bridge) (MIT, заброшен).

## Автор

**Perseval** — https://youtube.com/@perseval_BLR
