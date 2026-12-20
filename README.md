# Nuxt Boilerplate — SSG (Nuxt 3 + Node.js dev-server + Nginx production)

Этот репозиторий — **boilerplate** для развёртывания Nuxt 3 в режиме **SSG (Static Site Generation)** в Docker. Проект рассчитан на скаффолдер `npx nuxi@latest init`. Сделан по образу и подобию `vue-starter-vite`: та же структура `docker/`, те же имена compose-файлов и единый «язык команд» через `Makefile`.

> **Что такое SSG?** Весь HTML генерируется **один раз во время сборки** (`npm run generate`): Nuxt обходит все маршруты и кладёт для каждого готовый `.html`-файл в `.output/public/`. В проде раздаётся **только статика** — Node-рантайм не нужен.

## 👨‍👩‍👧‍👦 Семейство Nuxt-стартеров

| Стартер | Режим | Что в проде | Когда брать |
|---|---|---|---|
| **`nuxt-starter-ssg` (этот)** | SSG (`nuxt generate`) | **Nginx + статика** | Блоги, документация, лендинги, маркетинговые сайты, портфолио |
| `nuxt-starter-spa` | SPA (`ssr: false`) | Nginx + статика | Приложения «за логином» без SEO (админки, дашборды) |
| `nuxt-starter-ssr` | SSR (по умолчанию) | Node-контейнер (+ Nginx proxy) | Динамика + SEO (e-commerce, новости) |
| `nuxt-starter-hybrid` | Hybrid (`routeRules`) | Node-контейнер (+ Nginx proxy) | Сложные сайты: часть SSG, часть SSR/SPA |

**Инфраструктурно SSG и SPA — один мир (Nginx + статика).** Разница между ними — буквально в `nuxt.config.ts` (`ssr: true` vs `ssr: false`) и в семантике вывода. Этот стартер собирается с **`ssr: true`** (значение по умолчанию), поэтому генерируются полноценные prerendered HTML-страницы с контентом.

## 🚀 Основные возможности

*   **Современный стек:**
    *   **Node.js 24 (Alpine)** — dev-сервер Nuxt с поддержкой **Hot Module Replacement (HMR)** на порту `3000`.
    *   **Nginx 1.29 (Alpine)** — отдача сгенерированной статики (`.output/public/`) в production.
*   **Разделение окружений:** готовые конфигурации для **Development** (монтирование кода + HMR) и **Production** (multi-stage сборка, иммутабельный образ со статикой внутри).
*   **SSG-ready:** конфиг Nginx с учётом prerendered HTML (`try_files $uri $uri.html $uri/ /200.html`), gzip и кешированием хешированных ассетов `/_nuxt/`.
*   **Makefile** — автоматизация всех рутинных операций (установка, запуск, логи, npm-команды).

## 🤔 Нужен ли Nginx? (Node vs Nginx)

Короткий ответ: **в development — нет, в production — да.**

*   **Development:** используется встроенный dev-сервер **Nuxt** (на Node, Nitro). Он даёт HMR и удобную отладку. Заменять его на Nginx в dev бессмысленно.
*   **Production:** dev-сервер Nuxt использовать **нельзя**. При SSG команда `npm run generate` создаёт готовую статику в `.output/public/`, которую отдаёт **Nginx** — самый эффективный способ раздачи статических файлов. Node-рантайм в проде **не запускается**.

## 📂 Структура проекта

*   `docker/` — Dockerfiles и конфигурационные файлы для Node и Nginx.
*   `docker-compose.yml` — Базовая конфигурация и разработка (Nuxt HMR).
*   `docker-compose.prod.yml` — Прод-конфигурация (для деплоя, без проброса портов).
*   `docker-compose.prod.local.yml` — Локальный запуск production-сборки.
*   `Makefile` — Главный пульт управления проектом.

## 🛠 Быстрый старт (Development)

1.  Создайте Nuxt-проект (или используйте существующий):
    ```bash
    npx nuxi@latest init my-nuxt-app
    cd my-nuxt-app
    ```
2.  Скопируйте в корень проекта содержимое boilerplate (папку `docker/`, compose-файлы, `Makefile`, `.dockerignore`, `.env.docker`, `.env.production.example`).
3.  Создайте `.env`:
    ```bash
    cp .env.docker .env
    ```
4.  Запустите полную инициализацию:
    ```bash
    make setup
    ```
    Эта команда соберёт образ, запустит контейнер, установит зависимости и поднимет Nuxt dev-server.

## ⚙️ Нюанс конфигурации SSG (`nuxt.config.ts`)

Для SSG специальных правок обычно не требуется (SSR включён по умолчанию). При желании можно явно перечислить маршруты для пре-рендера:

```typescript
// nuxt.config.ts
export default defineNuxtConfig({
  ssr: true, // значение по умолчанию
  nitro: {
    prerender: {
      crawlLinks: true, // обойти все ссылки автоматически
      routes: ['/'],    // стартовые точки обхода
    },
  },
})
```

Production-статика собирается командой `npm run generate` (см. `make npm-generate`).

## 💻 Основные команды (Makefile)

*   `make up` — Запустить проект в dev-режиме (Nuxt HMR на порту `3000`).
*   `make up-prod` — Запустить production-сборку локально (Nginx на порту `8060`).
*   `make down` — Остановить контейнеры.
*   `make setup` — Полная инициализация проекта.
*   `make npm-add PACKAGE=@pinia/nuxt` — Установить npm-пакет в контейнере.
*   `make npm-generate` — Сгенерировать SSG-статику (`.output/public/`).
*   `make shell-node` — Войти в консоль Node-контейнера.
*   `make info` — Показать информацию о портах и сервисах.
*   `make logs` — Просмотр логов всех сервисов.

## 🔗 Доступы (Default)

*   **Nuxt dev-server (HMR):** [http://localhost:3000](http://localhost:3000)
*   **Nginx (prod local):** [http://localhost:8060](http://localhost:8060)

---
*Подробная инструкция по установке и настройке находится в [SETUP.md](SETUP.md).*
