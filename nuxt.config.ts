// https://nuxt.com/docs/api/configuration/nuxt-config
export default defineNuxtConfig({
  compatibilityDate: '2026-12-01',
  devtools: { enabled: true },

  // Режим SSG: страницы создаёт команда nuxt generate при сборке образа.
  // Она находит страницы без параметров и всё, на что есть ссылки.
  // Сюда добавьте остальные адреса, например '/blog/hidden'
  prerender: {
    routes: [],
  },

  runtimeConfig: {
    // Видны в браузере: секреты сюда не кладите
    public: {
      appTitle: '', // NUXT_PUBLIC_APP_TITLE
      apiBase: '', // NUXT_PUBLIC_API_BASE
    },
  },

  vite: {
    server: {
      // Docker на Mac не всегда передаёт событие об изменении файла, поэтому опрос
      watch: { usePolling: true, interval: 500 },
    },
  },
});
