<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer v2.7.0 iOS Liquid Glass Banner" width="100%" />

  <br/><br/>

  [![Release](https://img.shields.io/github/v/release/huyzxr/RAM-Storage-Optimizer?style=for-the-badge&color=007aff&label=Версия)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/latest)
  [![Downloads](https://img.shields.io/github/downloads/huyzxr/RAM-Storage-Optimizer/total?style=for-the-badge&color=34c759&label=Загрузки)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases)
  [![UI](https://img.shields.io/badge/WebUI-iOS%20Liquid%20Glass-5856d6?style=for-the-badge)](https://huyzxr.github.io/RAM-Storage-Optimizer/)
  [![Kernel](https://img.shields.io/badge/Linux%20GKI-6.1%2B-af52de?style=for-the-badge&logo=linux&logoColor=white)](#основные-возможности)
  [![License](https://img.shields.io/badge/License-MIT-636366?style=for-the-badge)](LICENSE)

  <br/>

  **[🇻🇳 Tiếng Việt](README.md)** · **[🇺🇸 English](README_EN.md)** · **[🇨🇳 简体中文](README_ZH.md)** · **🇷🇺 Русский**

  <br/>

  **[🌐 Страница проекта и демо iOS WebUI](https://huyzxr.github.io/RAM-Storage-Optimizer/)** ·
  **[⬇️ Скачать v2.7.0 (.zip)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.7.0/RAM_Storage_Optimizer_v2.7.0_huyzxr.zip)** ·
  **[📜 История изменений](CHANGELOG.md)**

</div>

---

## Описание

**RAM & Storage Optimizer v2.7.0** — мультиязычный (**VI · EN · 中文 · RU**) root-модуль для **KernelSU / APatch / Magisk** с **WebUI в стиле iOS 18 / 26 Liquid Glass (Авто / Светлая / Тёмная тема)**. Он занимается только **ОЗУ (запас свободной памяти для интерфейса, swappiness там, где действительно находятся приложения, ZRAM, мониторинг UFS WB/ZHP)** и **накопителем (сборка F2FS, TRIM, безопасная очистка)** на уровне ядра Linux `GKI 6.1+`.

- **Меняется только то, для чего есть причина**: MGLRU, THP, планировщик I/O и упреждающее чтение остаются заводскими. Каждое значение после записи читается снова, чтобы убедиться, что система его приняла.
- **Только RAM и память**: Не трогает CPU WALT, GPU KGSL, сеть TCP, скорость анимаций и компиляцию ART.
- **Zero Daemon**: Применяет параметры при старте и завершается — **0 фоновых процессов**.
- **0% конфликтов**: Полностью совместим с парным модулем **[@huyzxr/Snapdragon-Perf-Engine](https://github.com/huyzxr/Snapdragon-Perf-Engine)**.

---

## Новое в v2.7.0 — Исправлена основа модуля, меняется только нужное

- **swappiness теперь действительно действует на приложения**: прежние версии писали `vm.swappiness`, но Android держит приложения в группах `/dev/memcg/apps/*` со своим значением. Профиль «Многозадачность» теперь задаёт его прямо для групп приложений.
- **Больше свободной ОЗУ наготове**: `watermark_scale_factor` равен `150 / 120 / 200` (Баланс / Многозадачность / Игры), чтобы интерфейс реже ждал освобождения памяти. Поэтому «Доступно ОЗУ» на устройстве с 12 ГБ показывает примерно на 0,3–0,4 ГБ меньше: это резерв, а не потеря.
- **Возвращены заводские значения**: MGLRU, THP, упреждающее чтение и очередь I/O. MGLRU можно включить в WebUI.
- **Больше нет ложного «OK»**: WebUI называет каждое значение, которое система не приняла.
- **Точнее восстановление**: заводские значения сохраняются заново при каждом запуске ядра, а при удалении возвращается ровно то, что изменил модуль.
- **Безопаснее свой ZRAM, сборка F2FS и очистка кэша**: если новый ZRAM не создан, возвращается прежний; сборка F2FS длится до 45 с и останавливается раньше, когда собирать нечего; удаляется только кэш старше 1 дня.
- **Счётчик ожиданий памяти интерфейсом** (≥16 мс, ≥33 мс) под выбором профиля: профили можно сравнить самому *(нужно ядро с таким счётчиком, например vivo / iQOO)*.
- Убраны два переключателя без эффекта: `CacheOomRanker` и Swap VMA Readahead.

> Проверено в симуляции для устройств с 6–24 ГБ ОЗУ и пробным прогоном без записи на V2352A. Насколько меньше стало задержек по сравнению с v2.6.3, пока не измерено.

## Новое в v2.6.3 — Лёгкий WebUI и отдельное применение каждой функции

- **Переключатель меняет только свою функцию** и сообщает именно о ней, не применяя заново весь профиль.
- **Лёгкий WebUI**: чтение данных примерно в 3 раза быстрее (`517 → 173 мс`, `409 → 111` процессов за раз, Snapdragon 8s Gen 3), автообновление раз в 10 с и пауза во время прокрутки, убрано размытие, которое перерисовывалось при прокрутке.
- **Повтор команд и видимые ошибки**: SukiSU Nova молча отбрасывает слишком ранние команды при открытии страницы; WebUI повторяет их примерно через 1 с.
- **KernelSU / APatch**: переход на `ksu.spawn`, если `ksu.exec` блокирует страницу *(проверено только в симуляции, не на реальном устройстве)*.

Более ранние версии: см. [историю изменений](CHANGELOG.md).

---

## Основные возможности

- **Память ядра**: запас свободной ОЗУ не ниже заводского, swappiness для групп приложений (лаунчер, SystemUI, `system_server` и камера сохраняют заводское значение), MGLRU по желанию, пересжатие и уплотнение ZRAM в 1 клик, опциональная безопасная настройка ZRAM (`4–16 ГБ`, `lz4 / zstd / lzo-rle`).
- **UFS и F2FS**: сборка F2FS до 45 с с ранней остановкой, TRIM, выбор планировщика I/O, WriteBooster и упреждающее чтение без изменений, очистка кэша приложений и краш-логов старше 1 дня, `pm art cleanup` для лишних ODEX.
- **Мониторинг и откат в 1 клик**: температура и лимиты частот (только чтение), счётчик ожиданий памяти *(ядра vivo / iQOO)*, опция Phantom Process Killer для Termux/chroot, заводские значения сохраняются при каждом запуске ядра.

---

## Сравнение 4 профилей

| Параметр ядра / системы | Баланс *(по умолчанию)* | Макс. многозадачность | Игры | Сток |
| :--- | :---: | :---: | :---: | :---: |
| **`watermark_scale_factor`** ¹ | `150` | `120` | `200` | Сток |
| **`min_free_kbytes`** ¹ | `24 МБ` | Сток | `32 МБ` | Сток |
| **swappiness групп приложений** | Сток | `130` | Сток | Сток |
| **`max_cached_processes` *(≥10Г / 8Г / <8Г)*** ¹ | `128 / 96 / 64` | `160 / 128 / 96` | Сток | Сток |
| **`vfs_cache_pressure`** | `50` | `50` | `50` | Сток |
| **`dirty_ratio` / `dirty_bg`** | `15% / 3%` | `15% / 3%` | `20% / 5%` | Сток |
| **`dirty_expire` / `writeback`** | `3 с / 5 с` | `3 с / 5 с` | `5 с / 10 с` | Сток |
| **MGLRU, планировщик I/O** | Сток *(можно выбрать)* | Сток *(можно выбрать)* | Сток *(можно выбрать)* | Сток |
| **THP, упреждающее чтение, очередь I/O** | Не меняется | Не меняется | Не меняется | Не меняется |

¹ *Только повышается, никогда не ниже заводского. На устройствах с большим объёмом ОЗУ `watermark_scale_factor` уменьшается, чтобы резерв не превышал примерно 560 МБ.*

---

## Установка и контрольная сумма

1. Скачайте **[RAM_Storage_Optimizer_v2.7.0_huyzxr.zip](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.7.0/RAM_Storage_Optimizer_v2.7.0_huyzxr.zip)**.
2. Установите через **KernelSU / APatch / Magisk** и перезагрузите смартфон.
3. Откройте **WebUI** (в Magisk используйте **WebUI-X**) и оцените чистый интерфейс iOS Liquid Glass.

```text
SHA-256: 5964c3e3034050a1b4ccf82ee358e816996a0891d28be6cd747a7680472c5975
```

---

## Автор и исходный код

<table>
  <tr>
    <td align="center" width="110">
      <a href="https://github.com/huyzxr">
        <img src="https://github.com/huyzxr.png?size=160" width="84" height="84" alt="Avatar @huyzxr" />
      </a>
    </td>
    <td>
      <strong>Автор:</strong> <a href="https://github.com/huyzxr"><strong>@huyzxr</strong></a> <em>(аватар обновляется в реальном времени с GitHub)</em><br/>
      <strong>Исходный код:</strong> <a href="https://github.com/huyzxr/RAM-Storage-Optimizer">github.com/huyzxr/RAM-Storage-Optimizer</a><br/>
      <strong>Лицензия:</strong> <a href="LICENSE">MIT License</a> · <strong>OTA:</strong> <a href="update.json"><code>update.json</code></a>
    </td>
  </tr>
</table>
