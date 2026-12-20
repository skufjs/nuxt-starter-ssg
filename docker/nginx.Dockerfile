# ==============================================================================
# Многоэтапный образ Nginx — Alpine (Nuxt 3, режим SSG, production)
# ==============================================================================
# Назначение:
# - Production: генерирует статику через Nuxt (npm run generate) и отдаёт
#   содержимое .output/public/ через Nginx как самодостаточный immutable-образ.
#
# Context: корень проекта (.)
# Stages:
#   frontend-build — генерация статики Nuxt (npm run generate → /app/.output/public)
#   nginx-base     — общая база Nginx + конфиг для статики
#   production     — финальный immutable-образ со статикой внутри
#
# ВАЖНО: при SSG Nuxt на этапе сборки ОБХОДИТ ВСЕ маршруты и создаёт для каждого
# готовый .html-файл. Node-рантайм в проде НЕ нужен — раздаётся только статика.
# ==============================================================================

# ==============================================================================
# Генерация статики через Nuxt (nuxt generate)
# ==============================================================================
FROM node:24-alpine AS frontend-build

WORKDIR /app

# Устанавливаем зависимости отдельным слоем для лучшего кеширования
COPY package*.json ./
RUN if [ -f package-lock.json ]; then npm ci; else npm install; fi

# Копируем проект и генерируем статику в /app/.output/public
COPY . ./
RUN npm run generate


# ==============================================================================
# Базовый образ Nginx
# ==============================================================================
FROM nginx:1.29-alpine AS nginx-base

WORKDIR /usr/share/nginx/html

# Удаляем дефолтный конфиг и подставляем конфиг для Nuxt-статики
RUN rm -f /etc/nginx/conf.d/default.conf
COPY docker/nginx/conf.d/nuxt.conf /etc/nginx/conf.d/default.conf


# ==============================================================================
# Production образ: статика .output/public внутри контейнера
# ==============================================================================
FROM nginx-base AS production

# Очищаем дефолтную статику Nginx
RUN rm -rf /usr/share/nginx/html/*

# Подкладываем сгенерированную статику Nuxt
COPY --from=frontend-build /app/.output/public /usr/share/nginx/html

# Финальные безопасные права на чтение публичных файлов
RUN set -eux; \
    find /usr/share/nginx/html -type d -exec chmod 755 {} \;; \
    find /usr/share/nginx/html -type f -exec chmod 644 {} \;

CMD ["nginx", "-g", "daemon off;"]
