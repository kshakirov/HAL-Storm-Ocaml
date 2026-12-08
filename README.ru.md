# HAL-Storm — OCaml

[English](README.md) · [Русская Wiki](https://github.com/kshakirov/HAL-Storm-Ocaml/wiki/Home-RU) · [Дорожная карта](https://github.com/kshakirov/HAL-Storm-Ocaml/wiki/Roadmap-RU)

HAL-Storm — универсальный вычислительный и коммуникационный движок на OCaml в разработке. Главный инженерный приоритет — высокопроизводительный бинарный RPC. HTTP, Protobuf, dynamic RPC, структурные вычисления и композиция автоматов — связанные направления. JSON — один из входных форматов, не центр архитектуры.

Это позиционирование проекта, а не заявление о готовности всех возможностей. Внутренняя Structural Tape и будущий динамический wire-формат без предварительной схемы — отдельные вопросы проектирования. Tape — кандидат на основу функционального аналога Protobuf без статической схемы, но не готовый wire-протокол.

## Текущая точка

Parser Infrastructure & Structural Tape Prototype закрыт с осознанным техническим долгом. Код демонстрирует Eio/HTTP-контур, callback полей Protobuf, позиционные подстановки/восстановление Маркова и JSON Tape со связями и отдельными проверками. Полных протоколов и доказанного zero-allocation пока нет.

## Новый этап

[Structural Tape Engine & Dynamic Binary RPC](https://github.com/kshakirov/HAL-Storm-Ocaml/milestone/3):

- Track A: навигация, структурный поиск/сопоставление, пути/JSONPath, Mini-Refal и преобразования.
- Track B: исследование динамического бинарного формата без предварительной схемы; отдельно определить внутреннее представление и wire.
- Track C: static RPC на Protobuf, dynamic RPC, маршрутизация/диспетчеризация и транспорт.

Первый опыт — [#11: a.b.c по Tape](https://github.com/kshakirov/HAL-Storm-Ocaml/issues/11). Отложенные парсеры возвращаем в работу только под нужды конкретного эксперимента.

## Доказательства и документация

- [Архитектура](https://github.com/kshakirov/HAL-Storm-Ocaml/wiki/Architecture-RU)
- [Реестр долга](https://github.com/kshakirov/HAL-Storm-Ocaml/wiki/Technical-Debt-RU)
- [Отчёт перехода](https://github.com/kshakirov/HAL-Storm-Ocaml/wiki/Milestone-Transition-RU)
- [Реестр решений](https://github.com/kshakirov/HAL-Storm-Ocaml/wiki/Engineering-Decisions-RU)
- [Самостоятельная исследовательская программа](https://github.com/kshakirov/HAL-Storm-Ocaml/wiki/Research-RU)
- [Исходники Wiki](doc/wiki/README.md)

В настроенном OCaml 5 / opam окружении: `dune build @all` и `dune runtest`. На 2026-12-08 проходят; воспроизводимость пакета на чистом хосте остаётся долгом. HTTP-эксперимент запускается `dune exec ./bin/main.exe`, TCP 8081.

Исторические ADR сохраняем. [Старый README](doc/history/README-before-transition-2026-12-08.md) архивирован, его обещания не выдаём за измерения.
