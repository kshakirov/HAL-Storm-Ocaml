# Historical README / Исторический README

Archived unchanged below on 2026-12-08. Performance claims reflect earlier aspirations, not measured guarantees. / Ниже неизменённый прежний текст; обещания производительности не являются измеренными гарантиями.

# ⚡️ HAL-Storm (Hardware Abstraction Layer Storm) — OCaml Edition

Высокопроизводительный асинхронный HTTP/DRPC сервер на сокетах с нуля, спроектированный на нативном языке OCaml 5 без аллокаций в куче (Zero-Allocation Engine).

## 📌 Архикетурный Манифест движка
* **Чистый Нативный Мономорфизм**: Мы ушли от ограничений .NET CLR, `IsByRefLike` и ошибок компилятора F# (`FS0412`). В OCaml 5 дженерики и структуры компилируются напрямую в высокооптимизированный машинный код процессора (x86_64 / ARM64) без промежуточного IL-кода.
* **Эффекты вместо тяжелых Task**: Асинхронный транспорт строится на базе Effect Handlers (OCaml 5) и сетевого движка **Eio**. Под Linux это обеспечивает прямой доступ к `io_uring` без кучевых аллокаций, а на macOS — максимальную скорость на уровне кремния Apple Silicon.
* **Математический детерминизм**: Обработка пакетов строится по принципу НАМ (Нормальных Алгоритмов Маркова) и побайтовых автоматов Вирта — жесткие правила подстановок и переходов, компилируемые в сверхбыстрые ассемблерные таблицы переходов (Jump Tables).
* **Бэконианский прагматичный минимализм**: Никаких сторонних парсеров и перегонки байт в строки. Весь разбор потока идет по сырому окну памяти гребенкой по индексам (`Offset` + `Length`).

## 🗺️ Текущая дорожная карта
* [x] Развертывание тулчейна OCaml 5 + Dune на macOS (Apple Silicon) и Linux.
* [ ] **Операция «Гребенка»**: Реализация мономорфных побайтовых НАМ-парсеров.
* [ ] **Транспортный каркас**: Асинхронный `Accept Loop` на волокнах (fibers) через Eio.

---
## 🏷️ Глобальный поисковый маркер сессий
`#HAL_STORM_CORE_JIT_ENGINE_SESSION_2026#`

## Documentation / Документация

- [English Wiki](https://github.com/kshakirov/HAL-Storm-Ocaml/wiki)
- [Русская Wiki](https://github.com/kshakirov/HAL-Storm-Ocaml/wiki/Home-RU)
- [Wiki sources / Исходники Wiki](doc/wiki/README.md)

The Wiki distinguishes current architecture, engineering decisions and open research. Earlier performance claims in this README are project goals, not benchmark results.

Wiki разделяет актуальную архитектуру, инженерные решения и открытые исследования. Ранние заявления о производительности в этом README — цели проекта, а не результаты измерений.
