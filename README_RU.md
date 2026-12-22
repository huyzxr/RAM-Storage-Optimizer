<div align="center">
  <img src="assets/banner.svg" alt="RAM & Storage Optimizer v2.6.1 iOS Liquid Glass Banner" width="100%" />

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
  **[⬇️ Скачать v2.6.1 (.zip)](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.6.1/RAM_Storage_Optimizer_v2.6.1_huyzxr.zip)** ·
  **[📜 История изменений](CHANGELOG.md)**

</div>

---

## Описание

**RAM & Storage Optimizer v2.6.1** — мультиязычный (**VI · EN · 中文 · RU**) root-модуль для **KernelSU / APatch / Magisk** с **WebUI в стиле iOS 18 / 26 Liquid Glass (Авто / Светлая / Тёмная тема)** и **100% чистой оптимизацией ядра Linux `GKI 6.1+` только для RAM (MGLRU, Zero-Stall VM, CacheOomRanker, ZRAM, мониторинг UFS WB/ZHP) и накопителя (UFS 4.0 256КБ, F2FS GC/TRIM, безопасная очистка)**.

- **Только RAM и память**: Не трогает CPU WALT, GPU KGSL, сеть TCP, скорость анимаций и компиляцию ART — никакого лишнего нагрева, расхода батареи и конфликтов.
- **Zero Daemon**: Применяет параметры при старте и завершается — **0 фоновых процессов**.
- **0% конфликтов**: Полностью совместим с парным модулем **[@huyzxr/Snapdragon-Perf-Engine](https://github.com/huyzxr/Snapdragon-Perf-Engine)**.

---

## Новое в v2.6.1 — Low-Churn: меньше постоянного свопа, безопасный Boost RAM

- **Многозадачность (≥10 / 8 / <8 ГБ)**: `swappiness 90/105/115 → 70/85/100`, `max_cached 256/160 → 160/128` — ZRAM больше не сжимает/распаковывает непрерывно, экономия CPU и батареи.
- **Gaming**: `swappiness 30 → 60` *(≥10 ГБ)* / `50` — кэш текстур игры не вытесняется первым.
- **`dm-*` read-ahead `256 → 128 КБ`** для Баланса и Многозадачности. Gaming сохраняет 256 КБ.
- **Boost RAM**: убраны `drop_caches=3` и `compact_memory=1` (замедляли перезапуск приложений и вызывали фризы). Теперь только пересжатие huge-страниц ZRAM + `zram compact`.
- **Smart Trim**: `pm trim-caches` только при < 10% свободного места на `/data` и лишь до 15%.

## Новое в v2.6.0 — Анти-статтер запуска приложений, адаптация ОЗУ и карточка автора GitHub

- **Устранение фризов запуска и автоадаптация под объём ОЗУ (`6 / 8 / ≥10 ГБ`)**:
  - `vm.compaction_proactiveness=0` во всех профилях исключает фоновые блокировки `kcompactd` при запуске и переключении приложений.
  - В режиме Баланс настроены **`swappiness=55` *(≥10 ГБ)* / `vfs_cache_pressure=50` / `dirty=15/3%`**, а `dm-* read_ahead_kb` повышен до **`256 КБ`** для быстрого холодного старта.
- **Android `CacheOomRanker` и современный `max_cached_processes`**:
  - Расширен лимит кэшированных приложений до **`128`** *(Баланс)* / **`256`** *(Многозадачность, ≥10 ГБ ОЗУ)* + включён `use_oom_re_ranking=true` для мгновенного горячего старта.
- **Карточка автора GitHub и исходного кода в WebUI**:
  - Отображает **живой аватар `@huyzxr` из GitHub в реальном времени**, профиль автора, ссылку на репозиторий и MIT License на всех 4 языках.

---

## Основные возможности

- **Память ядра 6.1**: MGLRU (`0x0007`), отключение Swap VMA Readahead, сжатие ОЗУ и ZRAM Recompress в 1 клик, опциональная безопасная настройка ZRAM (`4–16 ГБ`, приоритет `lz4m`).
- **UFS 4.0 и F2FS**: Оптимальный `read_ahead_kb` (`256 / 128 КБ`), отключение `iostats`, сохранение WriteBooster, FSTRIM + безопасный 6с цикл F2FS GC и 100% безопасная очистка кэша, краш-логов и лишних ODEX (`pm art cleanup`).
- **Мониторинг нагрева и откат в 1 клик**: Контроль троттлинга (только чтение), опция Phantom Process Killer для Termux/chroot и автоматический заводской снимок.

---

## Установка и контрольная сумма

1. Скачайте **[RAM_Storage_Optimizer_v2.6.1_huyzxr.zip](https://github.com/huyzxr/RAM-Storage-Optimizer/releases/download/v2.6.1/RAM_Storage_Optimizer_v2.6.1_huyzxr.zip)**.
2. Установите через **KernelSU / APatch / Magisk** и перезагрузите смартфон.
3. Откройте **WebUI** (в Magisk используйте **WebUI-X**) и оцените чистый интерфейс iOS Liquid Glass.

```text
SHA-256: 6239aa7d6fc9c8a4545a0c0b4cb4a31723e78554158257183a0fe356c76a939d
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
