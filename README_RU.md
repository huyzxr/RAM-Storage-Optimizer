<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer v2.5.0 iOS Liquid Glass Banner" width="100%" />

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
  **[⬇️ Скачать v2.5.0 (.zip)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.5.0/RAM_Storage_Optimizer_v2.5.0_huyzxr.zip)** ·
  **[📜 История изменений](CHANGELOG.md)**

</div>

---

## Описание

**RAM & Storage Optimizer v2.5.0** — мультиязычный (**VI · EN · 中文 · RU**) root-модуль для **KernelSU / APatch / Magisk** с **WebUI в стиле iOS 18 / 26 Liquid Glass (Авто / Светлая / Тёмная тема)** и **100% чистой оптимизацией ядра Linux `GKI 6.1+` только для RAM (MGLRU, ZRAM, мониторинг UFS WB/ZHP) и накопителя (UFS 4.0, F2FS GC/TRIM, безопасная очистка)**.

- **Только RAM и память**: Не трогает CPU WALT, GPU KGSL, сеть TCP, скорость анимаций и компиляцию ART — никакого лишнего нагрева, расхода батареи и конфликтов.
- **Zero Daemon**: Применяет параметры при старте и завершается — **0 фоновых процессов**.
- **0% конфликтов**: Полностью совместим с парным модулем **[@huyzxr/Snapdragon-Perf-Engine](https://github.com/huyzxr/Snapdragon-Perf-Engine)**.

---

## Новое в v2.5.0 — Чистая редакция RAM и памяти

- **Полностью удалён блок «Плавность системы»**: Удалены CPU WALT Touch Boost и uclamp, `sched_schedstats`, тюнинг GPU Adreno KGSL, TCP `fq_codel`, Animation Scale и компилятор/менеджер ART из ядра и WebUI (размер ZIP уменьшился с ~67 КБ до **47 КБ**).
- **Безопасная миграция при обновлении**: При обновлении с `< 2.5.0` автоматически очищаются старые ключи (`CPU_OPT`, `GPU_OPT`, `NET_OPT`, `ANIM_SCALE`), возвращается стоковая скорость анимаций и сохраняются выбранный профиль, ZRAM и язык.
- **Сохранены все ключевые функции и мониторинг**:
  - **Адаптивные темы (Авто / Светлая / Тёмная)** и **3 круговых виджета Apple** для **RAM**, **ZRAM** и **`/data` F2FS**.
  - **Мониторинг Расширения ОЗУ на карточке ZRAM**: Отображение **`UFS WB`**, **`ZHP`** и **`Сжат. фона`** (`zram_mcomp`) + приоритет `lz4m` при ручном ZRAM.
  - **Мониторинг температуры и частот (только чтение)**: Отображение температуры батареи / CPU / корпуса и лимитов GPU Max / CPU X4 без вмешательства в частоты.

---

## Основные возможности

- **Память ядра 6.1**: MGLRU (`0x0007`), отключение Swap VMA Readahead, сжатие ОЗУ и ZRAM Recompress в 1 клик, опциональная безопасная настройка ZRAM (`4–16 ГБ`, приоритет `lz4m`).
- **UFS 4.0 и F2FS**: Оптимальный `read_ahead_kb` (`256 / 128 КБ`), отключение `iostats`, сохранение WriteBooster, FSTRIM + безопасный 6с цикл F2FS GC и 100% безопасная очистка кэша, краш-логов и лишних ODEX (`pm art cleanup`).
- **Мониторинг нагрева и откат в 1 клик**: Контроль троттлинга (только чтение), опция Phantom Process Killer для Termux/chroot и автоматический заводской снимок.

---

## Установка и контрольная сумма

1. Скачайте **[RAM_Storage_Optimizer_v2.5.0_huyzxr.zip](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.5.0/RAM_Storage_Optimizer_v2.5.0_huyzxr.zip)**.
2. Установите через **KernelSU / APatch / Magisk** и перезагрузите смартфон.
3. Откройте **WebUI** (в Magisk используйте **WebUI-X**) и оцените чистый интерфейс iOS Liquid Glass.

```text
SHA-256: 0ab09818902930931b64de43132ad0fa943d78406622b9efd15d789e8c6833af
```

---

## Автор и лицензия

- Разработано **[@huyzxr](https://github.com/huyzxr)** · Лицензия **[MIT License](LICENSE)**.
