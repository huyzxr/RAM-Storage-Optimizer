<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer v2.3.3 iOS Liquid Glass Banner" width="100%" />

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
  **[⬇️ Скачать v2.3.3 (.zip)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.3.3/RAM_Storage_Optimizer_v2.3.3_huyzxr.zip)** ·
  **[📜 История изменений](CHANGELOG.md)**

</div>

---

## Описание

**RAM & Storage Optimizer v2.3.3** — мультиязычный (**VI · EN · 中文 · RU**) root-модуль для **KernelSU / APatch / Magisk** с **WebUI в стиле iOS 18 / 26 Liquid Glass (Авто / Светлая / Тёмная тема)** и тонкой оптимизацией ядра Linux `GKI 6.1+`: **RAM (MGLRU, ZRAM, мониторинг UFS WB/ZHP)**, **UFS 4.0 / F2FS**, **TCP (`fq_codel`)** и **игрового режима Perf-per-Watt**.

- **Умные настройки по умолчанию**: Включены только оптимизации без компромиссов по нагреву и батарее.
- **Zero Daemon**: Применяет параметры при старте и завершается — **0 фоновых процессов**.
- **0% конфликтов**: Полностью совместим с парным модулем **[@huyzxr/Snapdragon-Perf-Engine](https://github.com/huyzxr/Snapdragon-Perf-Engine)**.

---

## Новое в v2.3.3 — Подробное объяснение ART (`speed-profile` vs `speed`) и мониторинг ОЗУ

- **Встроенный гид по режимам ART в WebUI (4 языка)**: Чётко объясняет разницу между **`speed-profile`** (стандарт Google AOSP, ~0,3–1 ГБ, рекомендуется большинству) и **`speed`** (100% кода, занимает 10–20 ГБ, только при > 40 ГБ свободно) — с возможностью отката в 1 клик.
- **Живые показатели Расширения ОЗУ на карточке ZRAM**: Автоматически читает `backing_dev`, `bd_stat`/`zram_wb/stat`, `ZHP` и `zram_mcomp`, отображая **`UFS WB`** (объём записи на UFS или `ВЫКЛ (ОЗУ)`), **`ZHP`** и **`Сжат. фона`**.
- **Подсказки совместимости (4 языка) и приоритет `lz4m`**: Добавлены рекомендации для 12 ГБ+ ОЗУ и совместимости с *Расширением ОЗУ (Memory Fusion)*; при ручном ZRAM сначала используется быстрый `lz4m` вместо `zstd`.
- **Удаление компиляции ART (`pm delete-dexopt + cleanup`)**: Безопасно освобождает гигабайты памяти от AOT-файлов пользовательских приложений в фоне с прогресс-баром, кнопкой Стоп и отчётом об освобождённом месте — **100% безопасно для данных**.

- **Адаптивные темы (Авто / Светлая / Тёмная)**: Подстраивается под систему и мгновенно переключается кнопкой на парящей стеклянной панели.
- **3 круговых виджета в стиле Apple**: Наглядный мониторинг **RAM**, **ZRAM** и **`/data` F2FS** в реальном времени.
- **Аутентичные компоненты iOS**: Списки **Inset Grouped**, иконки-сквирклы в стиле SF Symbols, зелёные пружинные тумблеры (`51×31px`), сегментные переключатели и плитки профилей в стиле Control Center.
- **Мониторинг температуры и троттлинга GPU**: Отображение нагрева батареи/CPU/корпуса и лимитов GPU/CPU X4.

---

## Основные возможности

- **Память ядра 6.1**: MGLRU (`0x0007`), отключение Swap VMA Readahead, сжатие ОЗУ и ZRAM Recompress в 1 клик, опциональная безопасная настройка ZRAM.
- **UFS 4.0 и F2FS**: Оптимальный `read_ahead_kb` (`256 / 128 КБ`), отключение `iostats`, сохранение WriteBooster, FSTRIM + безопасный 6с цикл F2FS GC и 100% безопасная очистка кэша/краш-логов.
- **Сеть TCP и ART-компилятор**: `tcp_slow_start_after_idle=0`, `TFO=3`, `fq_codel`, плюс фоновая компиляция ARM64 ART:
  - **`speed-profile` *(Рекомендуется)*:** Стандарт Google AOSP (~1–3 мин, ~0,3–1 ГБ) — компилирует часто используемый код для плавности без лишнего расхода памяти.
  - **`speed` *(Полная / Много памяти)*:** 100% кода всех приложений (~5–15 мин, **10–20 ГБ**) — только при **> 40 ГБ свободно**, всегда можно очистить кнопкой **Удалить компиляцию ART**.

---

## Установка и контрольная сумма

1. Скачайте **[RAM_Storage_Optimizer_v2.3.3_huyzxr.zip](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.3.3/RAM_Storage_Optimizer_v2.3.3_huyzxr.zip)**.
2. Установите через **KernelSU / APatch / Magisk** и перезагрузите смартфон.
3. Откройте **WebUI** (в Magisk используйте **WebUI-X**) и оцените интерфейс iOS Liquid Glass.

```text
SHA-256: 0e87673ad2d35e95e6858f19e54ce4b2c495eeee44f8f74a6edf6647fff395fb
```

---

## Автор и лицензия

- Разработано **[@huyzxr](https://github.com/huyzxr)** · Лицензия **[MIT License](LICENSE)**.
