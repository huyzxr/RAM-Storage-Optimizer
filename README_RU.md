<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer v2.3.1 iOS Liquid Glass Banner" width="100%" />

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
  **[⬇️ Скачать v2.3.1 (.zip)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.3.1/RAM_Storage_Optimizer_v2.3.1_huyzxr.zip)** ·
  **[📜 История изменений](CHANGELOG.md)**

</div>

---

## Описание

**RAM & Storage Optimizer v2.3.1** — мультиязычный (**VI · EN · 中文 · RU**) root-модуль для **KernelSU / APatch / Magisk** с полностью новым **WebUI в стиле iOS 18 / 26 Liquid Glass (Авто / Светлая / Тёмная тема)** и тонкой оптимизацией ядра Linux `GKI 6.1+`: **RAM (MGLRU, ZRAM)**, **UFS 4.0 / F2FS**, **TCP (`fq_codel`)** и **игрового режима Perf-per-Watt**.

- **Умные настройки по умолчанию**: Включены только оптимизации без компромиссов по нагреву и батарее.
- **Zero Daemon**: Применяет параметры при старте и завершается — **0 фоновых процессов**.
- **0% конфликтов**: Полностью совместим с парным модулем **[@huyzxr/Snapdragon-Perf-Engine](https://github.com/huyzxr/Snapdragon-Perf-Engine)**.

---

## Новое в v2.3.1 — Стиль iOS 18/26 Liquid Glass и удаление компиляции ART в 1 клик

- **Удаление компиляции ART (`pm delete-dexopt + cleanup`)**: Безопасно освобождает гигабайты памяти от AOT-файлов пользовательских приложений в фоне с прогресс-баром, кнопкой Стоп и отчётом об освобождённом месте — **100% безопасно для данных**.

- **Адаптивные темы (Авто / Светлая / Тёмная)**: Подстраивается под систему и мгновенно переключается кнопкой на парящей стеклянной панели.
- **3 круговых виджета в стиле Apple**: Наглядный мониторинг **RAM**, **ZRAM** и **`/data` F2FS** в реальном времени.
- **Аутентичные компоненты iOS**: Списки **Inset Grouped**, иконки-сквирклы в стиле SF Symbols, зелёные пружинные тумблеры (`51×31px`), сегментные переключатели и плитки профилей в стиле Control Center.
- **Мониторинг температуры и троттлинга GPU**: Отображение нагрева батареи/CPU/корпуса и лимитов GPU/CPU X4.

---

## Основные возможности

- **Память ядра 6.1**: MGLRU (`0x0007`), отключение Swap VMA Readahead, сжатие ОЗУ и ZRAM Recompress в 1 клик, опциональная безопасная настройка ZRAM.
- **UFS 4.0 и F2FS**: Оптимальный `read_ahead_kb` (`256 / 128 КБ`), отключение `iostats`, сохранение WriteBooster, FSTRIM + безопасный 6с цикл F2FS GC и 100% безопасная очистка кэша/краш-логов.
- **Сеть TCP и ART-компилятор**: `tcp_slow_start_after_idle=0`, `TFO=3`, `fq_codel`, плюс фоновая компиляция ARM64 ART (`speed-profile` / `speed`) с прогресс-баром.

---

## Установка и контрольная сумма

1. Скачайте **[RAM_Storage_Optimizer_v2.3.1_huyzxr.zip](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.3.1/RAM_Storage_Optimizer_v2.3.1_huyzxr.zip)**.
2. Установите через **KernelSU / APatch / Magisk** и перезагрузите смартфон.
3. Откройте **WebUI** (в Magisk используйте **WebUI-X**) и оцените интерфейс iOS Liquid Glass.

```text
SHA-256: 012e3791e5059e4c09595dac4c75092bdcd11ef35a3bcb8e450891c62f9da8af
```

---

## Автор и лицензия

- Разработано **[@huyzxr](https://github.com/huyzxr)** · Лицензия **[MIT License](LICENSE)**.
