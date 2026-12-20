# Инструкция по работе с Nuxt Boilerplate — SSG

Этот boilerplate предназначен для быстрого развёртывания Nuxt 3 в режиме **SSG (Static Site Generation)** в Docker с архитектурой **Nuxt dev-server (Node.js 24) для разработки + Nginx 1.29 для production**.

---

## Содержание

1. [Режим SSG: суть и для каких приложений подходит](#режим-ssg-суть-и-для-каких-приложений-подходит)
2. [Node vs Nginx: зачем нужен Nginx](#node-vs-nginx-зачем-нужен-nginx)
3. [Структура проекта](#структура-проекта)
4. [Быстрый старт (Development)](#быстрый-старт-development)
5. [Работа с окружениями](#работа-с-окружениями)
6. [Команды Makefile](#команды-makefile)
7. [Production-деплой](#production-деплой)
8. [Архитектура Docker](#архитектура-docker)
9. [Переменные окружения Nuxt](#переменные-окружения-nuxt)
10. [SSL/TLS (HTTPS)](#ssltls-https)
11. [Troubleshooting](#troubleshooting)

---

## Режим SSG: суть и для каких приложений подходит

**SSG (Static Site Generation)** — HTML генерируется **один раз во время сборки** (`npm run generate`). Nuxt обходит все маршруты, рендерит каждую страницу в готовый `.html` и складывает результат в `.output/public/`. В проде раздаётся только статика.

### ✅ Когда брать SSG
- Блоги, документация, маркетинговые лендинги, портфолио.
- Контент меняется редко (раз в день/неделю) — после изменения нужен передеплой.
- Нужны идеальное SEO и максимальная скорость отдачи через CDN/Nginx.

### ❌ Когда SSG не подходит
- User-specific контент (личный кабинет, корзина) — берите SSR (`nuxt-starter-ssr`).
- Очень частые изменения данных — берите SSR или Hybrid (`isr`/`swr`).
- Тысячи страниц с долгой сборкой — оцените Hybrid (`nuxt-starter-hybrid`).

> **Нужен динамический рендер на сервере?** Берите `nuxt-starter-ssr` (Node-контейнер) или `nuxt-starter-hybrid`. **Нужно приложение «за логином» без SEO?** Берите `nuxt-starter-spa`.

---

## Node vs Nginx: зачем нужен Nginx

| Окружение      | Сервер                 | Почему                                                                                |
|----------------|------------------------|----------------------------------------------------------------------------------------|
| Development    | Nuxt dev-server (Node) | HMR, мгновенная пересборка, source maps. Nginx тут не нужен.                            |
| Production     | Nginx                  | Раздаёт сгенерированную статику (`.output/public/`). Node-рантайм в проде не нужен.     |

В production мы **генерируем** проект (`npm run generate` → `.output/public/`) и отдаём готовую статику через Nginx. Это самый эффективный подход для SSG.

---

## Структура проекта

```text
├── docker/
│   ├── node.Dockerfile           # Multi-stage: node-base → development (Nuxt HMR)
│   ├── nginx.Dockerfile          # Multi-stage: frontend-build (generate) → nginx-base → production
│   └── nginx/
│       └── conf.d/
│           └── nuxt.conf         # Конфиг для SSG-статики (try_files c .html-фолбэком, gzip, кеш /_nuxt/)
├── docker-compose.yml            # Базовая конфигурация и разработка (Nuxt HMR)
├── docker-compose.prod.yml       # Прод-конфигурация (деплой, без проброса портов)
├── docker-compose.prod.local.yml # Prod: локальный запуск (сборка из Dockerfile)
├── .dockerignore                 # Исключения из контекста сборки
├── .env.docker                   # Шаблон Docker-переменных для .env
├── .env.production.example       # Пример production-переменных
├── Makefile                      # Автоматизация всех операций
└── README.md / SETUP.md          # Документация по проекту
```

---

## Быстрый старт (Development)

### Предварительные требования

- **Docker** ≥ 24.0 и **Docker Compose** ≥ 2.20
- **Git**
- Node.js на хосте **не требуется** — всё работает через Docker.

### Шаг 1. Создание Nuxt-проекта

```bash
npx nuxi@latest init my-nuxt-app
cd my-nuxt-app
```

> Если Node.js на хост ставить не хочется, проект можно сгенерировать через временный контейнер:
> ```bash
> docker run --rm -it -v "$(pwd)":/app -w /app node:24-alpine \
>   npx nuxi@latest init .
> ```

### Шаг 2. Копирование файлов boilerplate

Скопируйте в корень Nuxt-проекта:
- Папку `docker/` (со всеми подпапками)
- Файлы `docker-compose.yml`, `docker-compose.prod.yml`, `docker-compose.prod.local.yml`
- Файлы `Makefile`, `.dockerignore`, `.env.docker`, `.env.production.example`

### Шаг 3. Настройка .env

```bash
cp .env.docker .env
```

В `.env` при необходимости поменяйте порты и переменные:

```dotenv
NUXT_PORT=3000
NGINX_PORT=8060
NUXT_PUBLIC_APP_TITLE="Nuxt Starter SSG"
# NUXT_PUBLIC_API_BASE=http://localhost:8000/api
```

### Шаг 4. (Рекомендуется) Настройка Vite-watcher для HMR в Docker

Чтобы Hot Module Replacement стабильно работал из контейнера (особенно на Windows/macOS), добавьте в `nuxt.config.ts`:

```typescript
export default defineNuxtConfig({
  vite: {
    server: {
      watch: {
        usePolling: true,
      },
    },
  },
})
```

### Шаг 5. Запуск

```bash
make setup
```

Эта команда автоматически:
1. Создаст `.env` из `.env.docker` (если его ещё нет)
2. Соберёт Docker-образ
3. Запустит контейнер Node + Nuxt
4. Установит зависимости и поднимет dev-сервер

**Готово!** Проект доступен:
- **Nuxt dev-server (HMR):** http://localhost:3000

---

## Работа с окружениями

### Development (по умолчанию)

```bash
make up          # Запустить
make down        # Остановить
make restart     # Перезапустить
make logs        # Логи всех сервисов
```

Особенности dev-режима:
- Код монтируется из хоста (изменения применяются мгновенно через HMR)
- `node_modules` живёт в именованном volume
- `CHOKIDAR_USEPOLLING=true` для стабильного HMR в Docker

### Production (локальная проверка)

```bash
cp .env.production.example .env.production
make up-prod
```

Особенности prod-режима:
- Multi-stage сборка: `npm run generate` → копирование `.output/public/` в образ Nginx
- Иммутабельный образ — код внутрь не монтируется
- Nginx отдаёт статику с gzip и кешированием хешированных ассетов `/_nuxt/`
- Prerendered HTML отдаётся напрямую, для непрегенеренных маршрутов — SPA-фолбэк `/200.html`

---

## Команды Makefile

### Управление контейнерами

| Команда | Описание |
|---------|----------|
| `make up` | Запустить проект (dev) |
| `make up-prod` | Запустить проект (prod, локально) |
| `make down` | Остановить dev-контейнеры |
| `make down-prod` | Остановить prod-контейнеры |
| `make restart` | Перезапустить контейнеры |
| `make build` | Собрать образы (dev) |
| `make rebuild` | Пересобрать dev-образы без кэша |
| `make rebuild-prod` | Пересобрать prod-образы без кэша |
| `make status` | Статус контейнеров |
| `make clean` | Удалить контейнеры и тома (dev) |
| `make clean-all` | Полная очистка dev (+ образы) |
| `make dev-reset` | Сброс среды разработки |
| `make clean-prod` | Удалить prod-контейнеры и тома |
| `make clean-all-prod` | Полная очистка prod (+ образы) |
| `make prod-reset` | Сброс prod-среды |

### Логи и shell

| Команда | Описание |
|---------|----------|
| `make logs` | Все dev-сервисы |
| `make logs-prod` | Все prod-сервисы |
| `make logs-node` | Node (Nuxt HMR) |
| `make logs-nginx-prod` | Nginx (prod) |
| `make shell-node` | Консоль Node-контейнера |
| `make shell-nginx-prod` | Консоль Nginx-контейнера (prod) |

### Зависимости и сборка

| Команда | Описание |
|---------|----------|
| `make setup` | Полная инициализация проекта |
| `make install-deps` | `npm install` в контейнере |
| `make npm CMD="run lint"` | Любая npm-команда |
| `make npm-install` | `npm install` |
| `make npm-add PACKAGE=@pinia/nuxt` | `npm install <pkg>` |
| `make npm-add-dev PACKAGE=eslint` | `npm install -D <pkg>` |
| `make npm-dev` | Запустить Nuxt dev вручную |
| `make npm-generate` | Генерация SSG-статики (`npm run generate`) |
| `make info` | Информация о проекте/портах |
| `make validate` | Проверка HTTP-доступности |

---

## Production-деплой

Минимальная последовательность для локальной проверки production-режима:

```bash
cp .env.production.example .env.production
make up-prod
make logs-prod
```

Для реального деплоя используется `docker-compose.prod.yml` (без проброса портов — порт публикует внешний reverse proxy / ingress).

Что важно проверить перед деплоем:
- Корректные значения `NUXT_PUBLIC_*` (они «запекаются» в статику при генерации!)
- Настройки внешнего reverse proxy / TLS-терминации, если HTTPS завершается вне контейнера
- Политику перезапуска и мониторинг контейнеров

---

## Архитектура Docker

### Development

```text
        ┌─────────────┐
        │   Browser   │
        └──────┬──────┘
               │ :3000 (HMR)
        ┌──────▼───────────┐
        │  Node 24 + Nuxt  │  ← код смонтирован с хоста (.:/app)
        │   dev-server     │
        └──────────────────┘
```

### Production

```text
        ┌─────────────┐
        │   Browser   │
        └──────┬──────┘
               │ :80 / :8060
        ┌──────▼──────┐
        │    Nginx    │  ← статика .output/public/ внутри образа
        │  (Alpine)   │
        └─────────────┘
```

### Ключевая идея

В development работает горячая перезагрузка через Nuxt. В production проект **генерируется** в статику (`.output/public/`) на этапе `frontend-build` и копируется в самодостаточный образ Nginx — Node-рантайм в проде не используется.

---

## Переменные окружения Nuxt

В режиме SSG публичные переменные (`NUXT_PUBLIC_*`) **«запекаются» в статику во время генерации** (`npm run generate`), а не читаются в рантайме.

Последствия:
- Для разных окружений (staging/production) нужны **разные сборки** образа.
- Менять `NUXT_PUBLIC_*` без перегенерации бесполезно — значения уже в статике.
- В коде переменные доступны через `useRuntimeConfig().public`.

Объявите соответствие в `nuxt.config.ts`:

```typescript
export default defineNuxtConfig({
  runtimeConfig: {
    public: {
      appTitle: '',   // ← NUXT_PUBLIC_APP_TITLE
      apiBase: '',    // ← NUXT_PUBLIC_API_BASE
    },
  },
})
```

---

## SSL/TLS (HTTPS)

По умолчанию boilerplate рассчитан на работу по HTTP. Для production HTTPS обычно завершается:
- либо на внешнем reverse proxy / ingress,
- либо на балансировщике перед контейнерами.

Если TLS нужен внутри контейнера, добавьте SSL-серверный блок в `docker/nginx/conf.d/nuxt.conf` и смонтируйте сертификаты.

---

## Troubleshooting

### Сайт не открывается (dev)
- Проверьте `make status`
- Проверьте `make logs-node`
- Убедитесь, что порт `NUXT_PORT` (3000) свободен

### HMR не работает
- Убедитесь, что в `nuxt.config.ts` задан `vite.server.watch.usePolling = true`
- Проверьте, что `CHOKIDAR_USEPOLLING=true` (задаётся в `docker-compose.yml`)
- Проверьте проброс порта `3000:3000`

### Production-сборка не отдаётся / 404 при перезагрузке
- Убедитесь, что `npm run generate` отрабатывает без ошибок (`make npm-generate`)
- Проверьте, что нужные маршруты попадают в пре-рендер (`nitro.prerender`)
- Для непрегенеренных маршрутов работает SPA-фолбэк `/200.html` — проверьте `nuxt.conf`

### Новый пакет не виден в контейнере
- Устанавливайте пакеты через контейнер: `make npm-add PACKAGE=<pkg>`
- Не запускайте `npm install` на хосте под другой ОС — бинарники не запустятся в Alpine
