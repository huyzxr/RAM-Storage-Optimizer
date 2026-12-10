<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer Banner" width="100%" />

  <br/><br/>

  [![Release](https://img.shields.io/github/v/release/huyzxr/RAM-Storage-Optimizer?style=for-the-badge&color=2563eb&label=Релиз)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/latest)
  [![Downloads](https://img.shields.io/github/downloads/huyzxr/RAM-Storage-Optimizer/total?style=for-the-badge&color=10b981&label=Загрузки)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases)
  [![Android](https://img.shields.io/badge/Android-14%20%E2%80%93%2016-3ddc84?style=for-the-badge&logo=android&logoColor=white)](#совместимость-и-установка)
  [![Kernel](https://img.shields.io/badge/Linux%20GKI-6.1%2B-7c3aed?style=for-the-badge&logo=linux&logoColor=white)](#основные-возможности)
  [![License](https://img.shields.io/badge/License-MIT-475569?style=for-the-badge)](LICENSE)

  <br/>

  **[🇻🇳 Tiếng Việt](README.md)** · **[🇺🇸 English](README_EN.md)** · **[🇨🇳 简体中文](README_ZH.md)** · **🇷🇺 Русский**

  <br/>

  **[🌐 Сайт проекта и живое демо WebUI](https://huyzxr.github.io/RAM-Storage-Optimizer/)** ·
  **[⬇️ Скачать v2.1.1 (.zip)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.1.1/RAM_Storage_Optimizer_v2.1.1_huyzxr.zip)** ·
  **[📜 Список изменений](CHANGELOG.md)**

</div>

---

## Описание

**RAM & Storage Optimizer v2.1.1** — мультиязычный (**VI · EN · 中文 · Русский**) root-модуль для **KernelSU / KernelSU Next / APatch / Magisk**, обеспечивающий реальную оптимизацию ядра Linux (`GKI 6.1+`) для **ОЗУ (RAM / ZRAM)**, **накопителя (UFS 4.0 / F2FS)** и **общей плавности системы** (**CPU WALT Touch Boost, uclamp, GPU Adreno, компиляция ART, анимации интерфейса и низкий пинг TCP**) — **без плацебо, без фиксации максимальных частот и без фоновых демонов**.

Настроен и протестирован на **Snapdragon 8s Gen 3 (SM8635 / PD2352)** с динамическим определением узлов `sysfs` и таблиц частот — стабильно работает на **OriginOS 5 (Android 15)**, **OriginOS 6 (Android 16)** и других устройствах Android 14–16.

---

## Основные возможности

### 1. Оптимизация RAM и ZRAM на уровне ядра
- **Активация MGLRU (Multi-Gen LRU)**: включает `/sys/kernel/mm/lru_gen/enabled` (`0x0007`) с `min_ttl_ms` под каждый профиль, уменьшая статтеры от `direct reclaim` и повышая эффективность `kswapd`.
- **Отключение Swap VMA Readahead (`vma_ra_enabled=false`)**: устраняет лишнюю распаковку соседних страниц ZRAM.
- **Мгновенная очистка и сжатие без простоя**: `drop_caches=3` → `compact_memory=1` → `zram0/recompress` (`lz4m`/`zstd`) → `zram0/compact=1` без `swapoff`.
- **Безопасная настройка ZRAM (опционально)**: по умолчанию сохраняет штатный ZRAM и ZHP / Расширение ОЗУ OriginOS; при ручной настройке (`4–16 ГБ`, `lz4`/`zstd`/`lzo-rle`) проверяет запас `MemAvailable > SwapUsed + 1 ГБ` и корректно приостанавливает `zhpd`.

### 2. Комплексное повышение плавности
- **CPU WALT Touch Boost и uclamp**: автоматически читает таблицу частот SoC, добавляет буст на кластер больших ядер (`Cortex-A720`), задаёт `down_rate_limit_us` (`15–25 мс`) для плавных 120 Гц, отключает `sched_schedstats=0` и повышает приоритет `top-app`.
- **Оптимизация GPU Adreno (KGSL)**: увеличивает `idle_timer` (`100–200 мс`) против раннего сна GPU при прокрутке и синхронизирует шину памяти (`bus_split=0`) в игровом режиме.
- **Компилятор приложений ART с живым прогрессом**: фоновая компиляция пользовательских приложений (`speed-profile` / `speed`) в нативный код ARM64 с прогресс-баром и кнопкой Стоп в WebUI — запуск приложений быстрее на 20–40%.
- **Скорость анимаций и низкий пинг TCP**: выбор `Сток / 0.5x / 0.75x / 0.85x / 1.0x`; отключение `tcp_slow_start_after_idle=0`, Fast Open (`3`), снижение bufferbloat (`notsent_lowat` и `fq_codel`).

### 3. UFS 4.0 / F2FS и 100% безопасная очистка
- Снижает `read_ahead_kb` (`256 / 128 КБ`) против избыточного чтения, отключает `iostats`, сохраняет **UFS WriteBooster**.
- **FSTRIM + 6-секундный F2FS GC** с гарантированным сбросом `gc_urgent=0` через `trap`.
- **100% безопасная очистка кэша и краш-логов**: `pm trim-caches`, содержимое `Android/data/*/cache/`, `tombstones`/`anr`/`dropbox` и `pm art cleanup`. Фото, видео, чаты, аккаунты, `code_cache` и `Android/obb` не затрагиваются.

### 4. Мультиязычный WebUI (VI / EN / 中文 / RU) и Zero Daemon
- Автоопределение языка системы и мгновенное переключение `VI | EN | 中文 | RU` в шапке WebUI.
- Автоматический снимок заводских настроек `stock_snapshot.conf` при первом запуске — режим **Сток** и удаление модуля полностью возвращают исходные параметры.
- **0 КБ фонового демона**: `service.sh` применяет настройки после загрузки и завершается.

---

## Совместимость и установка

| Среда | Статус | Примечание |
| :--- | :---: | :--- |
| **OriginOS 6 (Android 16)** | ✅ Проверено | Протестировано напрямую на PD2352 (Snapdragon 8s Gen 3) |
| **OriginOS 5 (Android 15)** | ✅ Стабильно | Оставьте *Переопределить ZRAM* выкл., если активно Расширение ОЗУ |
| **Android 14 – 16 (GKI 6.1+)** | ✅ Поддержка | Автоопределение `f2fs`, `sd*`, `ufshc`, `policy*`, `walt`, `kgsl`, `lru_gen` |
| **KernelSU / KSU Next / APatch** | ✅ Полная | Встроенный WebUI + кнопка Action + автообновления `updateJson` |
| **Magisk 27+** | ✅ Полная | Action + `updateJson` (для WebUI используйте **WebUI-X**) |

1. Скачайте `RAM_Storage_Optimizer_v2.1.1_huyzxr.zip` со страницы **[Releases](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/latest)**.
2. Установите модуль в **KernelSU / APatch / Magisk Manager** и **перезагрузите устройство**.
3. Откройте **WebUI** для мониторинга, выбора профиля и оптимизации в 1 клик.

---

## Автор и лицензия

- Разработчик: **[@huyzxr](https://github.com/huyzxr)** · Лицензия: **[MIT](LICENSE)**
