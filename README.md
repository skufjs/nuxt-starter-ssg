# Nuxt Boilerplate — SSG (Nuxt 4 + Nginx + статика)

**Boilerplate** для проектов на Nuxt 4 в режиме **SSG (Static Site Generation, `nuxt generate`)** в Docker.

> **Что такое SSG?** Коротко: все страницы создаются **один раз, при сборке**. Nuxt обходит ссылки и для каждого адреса кладёт готовый `.html`. Node в production не нужен.

## 🎯 Для каких проектов

| Что делаете | Почему | Что брать |
|---|---|---|
| **Лендинг, портфолио, документация, блог компании** | Содержимое одинаково для всех и меняется редко | **`nuxt-starter-ssg` (этот)** |
| Админка, CRM, дашборд, личный кабинет, внутренний инструмент | Всё за логином, поисковики не нужны | `nuxt-starter-spa` |
| Интернет-магазин, новости, объявления, соцсеть, поиск билетов | Данные меняются часто или у каждого свои, а поисковики нужны | `nuxt-starter-ssr` |
| Магазин с блогом и админкой, сервис с лендингом и кабинетом, медиа | В одном проекте есть страницы разных видов | `nuxt-starter-hybrid` |
| Виджет, учебный проект на чистом Vue | Возможности Nuxt не нужны | `vue-starter-vite` |
| Сайт вместе с бэкендом на NestJS | Нужны база, очередь, вход | `nestjs-starter-*-nuxt` |

Не уверены — берите `nuxt-starter-hybrid`: без правил он работает как SSR, а нужный режим включается одной строкой для любого адреса.

| | SPA | **SSG** | SSR | Hybrid |
|---|---|---|---|---|
| Кто создаёт страницу | браузер | сборка | сервер, на каждый запрос | зависит от адреса |
| Поисковики и превью в соцсетях | плохо | отлично | отлично | отлично, кроме `ssr: false` |
| Свои данные у каждого посетителя | да | только в браузере | да | да, без кеша |
| Как обновить содержимое | само, через API | пересобрать сайт | само | само, по сроку кеша |
| Папка `server/` в production | не работает | не работает | работает | работает |
| Что в production | Nginx | Nginx | Node и Nginx | Node и Nginx |

## 🚀 Основные возможности

*   **Nuxt 4** и **Node.js 24 (Alpine)**. Правки кода появляются в браузере сразу (HMR).
*   **Nginx 1.31 (Alpine)** в production: отдаёт готовые файлы. Node там не запускается.
*   **Development** и **Production** разделены: отдельные compose-файлы и образы.
*   **Режим уже настроен** в `nuxt.config.ts`, пример страницы показывает его работу.
*   **Makefile** для всех операций.

## 🛠 Быстрый старт (Development)

1.  Создайте проект:
    ```bash
    npm create nuxt@latest my-nuxt-app -- --template minimal --packageManager npm --no-gitInit --no-modules
    cd my-nuxt-app
    ```
2.  Скопируйте в него файлы boilerplate — шаг 2 в [SETUP.md](SETUP.md).
3.  Запустите:
    ```bash
    cp .env.docker .env
    make setup
    ```

## ⚙️ Подробная настройка SSG

Отдельно включать режим не нужно: страницы создаёт команда `nuxt generate`, её запускает сборка production-образа. `ssr` должен оставаться включённым (так по умолчанию), иначе страницы получатся пустыми.

### Какие страницы создаются

- **Страницы без параметров** (`app/pages/about.vue`) Nuxt создаёт все.
- **Страницы с параметром** (`app/pages/blog/[slug].vue`) — только те, на которые есть ссылка `<NuxtLink>` с другой страницы.

Остальные адреса добавьте в `nuxt.config.ts`, лишние исключите:

```ts
export default defineNuxtConfig({
  prerender: {
    routes: ['/blog/hidden', '/sitemap.xml'],
    ignore: ['/draft'],
  },
});
```

Если адреса хранятся в API, получите список при сборке:

```ts
export default defineNuxtConfig({
  hooks: {
    async 'prerender:routes'(ctx) {
      const posts = await fetch('https://api.example.com/posts').then((r) => r.json());
      for (const post of posts) ctx.routes.add(`/blog/${post.slug}`);
    },
  },
});
```

### Данные

`useFetch` выполняется **при сборке**, ответ остаётся в файлах страницы. API в этот момент должно быть доступно по сети.

```ts
const { data: post, error } = await useFetch(`/posts/${slug}`, { baseURL: apiBase });
if (error.value) {
  throw createError({ statusCode: error.value.statusCode ?? 500, fatal: true });
}
```

**Проверка `error` обязательна.** Без неё при сбое API сборка пройдёт успешно, а на сайт попадёт страница без данных. С ней сборка остановится, и на сервере останется прежняя версия.

### Обновление содержимого

Изменились данные — пересоберите сайт: `make up-prod`, а на сервере новый деплой. Обычно CMS запускает его сама, через webhook. Если пересобирать приходится чаще раза в день, берите `nuxt-starter-hybrid` и `swr`.

### То, что у каждого своё

Корзину, имя пользователя, остаток на складе загружайте в браузере:

```vue
<script setup lang="ts">
const { data } = useFetch('/stock', { baseURL: apiBase, server: false });
</script>

<template>
  <ClientOnly>
    <p>В наличии: {{ data }}</p>
    <template #fallback>Загрузка…</template>
  </ClientOnly>
</template>
```

Формы отправляйте в API: папка `server/` в production не работает.

### Несуществующие адреса

Nginx отвечает кодом 404 и файлом `404.html`. В нём запускается Nuxt, поэтому адрес вида `/item/5`, которого не было при сборке, у посетителя всё равно откроется. Но для поисковика это 404: такие адреса добавьте в `prerender.routes`.

### Переменные

`NUXT_PUBLIC_*` вписываются в файлы сайта **при сборке**. После правки `.env.production` выполните `make up-prod`: одного перезапуска мало. Новую переменную добавьте в четыре места:

1. `runtimeConfig.public` в `nuxt.config.ts`;
2. `.env.docker` и `.env.production.example` (и в свои `.env`, `.env.production`);
3. `args` в `docker-compose.prod.yml`;
4. `ARG` в `docker/nginx.Dockerfile`.

Секретов в этом режиме быть не может: всё, что есть в файлах сайта, видно любому.

## 📂 Структура проекта

*   `nuxt.config.ts` — режим и настройки Nuxt.
*   `app/app.vue`, `app/pages/` — страницы.
*   `docker/node.Dockerfile` — разработка.
*   `docker/nginx.Dockerfile` — сборка сайта и Nginx с готовыми файлами.
*   `docker/nginx/conf.d/nuxt.conf` — настройки Nginx.
*   `docker-compose.yml` — разработка.
*   `docker-compose.prod.yml` — production на сервере.
*   `docker-compose.prod.local.yml` — добавка для запуска production на своей машине.
*   `Makefile` — главный пульт управления проектом.

Production устроен так:

```text
Browser → Nginx (:80) → готовые файлы внутри образа
```

## 💻 Основные команды (Makefile)

*   `make up` — Запустить проект в dev-режиме (Nuxt HMR на порту `3000`).
*   `make up-prod` — Запустить production-сборку локально (Nginx на порту `8060`).
*   `make down` — Остановить контейнеры.
*   `make setup` — Полная инициализация проекта.
*   `make npm-require PACKAGE=@pinia/nuxt` — Установить npm-пакет в контейнере.
*   `make npm-generate` — Сгенерировать SSG-статику (`.output/public/`).
*   `make shell-node` — Войти в консоль Node-контейнера.
*   `make info` — Показать информацию о портах и сервисах.
*   `make logs` — Просмотр логов всех сервисов.

## 🔗 Доступы (Default)

*   **Nuxt dev-server (HMR):** [http://localhost:3000](http://localhost:3000)
*   **Nginx (prod local):** [http://localhost:8060](http://localhost:8060)

---
*Подробная инструкция по установке и настройке находится в [SETUP.md](SETUP.md).*
