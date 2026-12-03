import inertia from '@inertiajs/vite';
import tailwindcss from '@tailwindcss/vite';
import { wgslVitePlugin } from '@vgpu/wgsl/loader-vite';
import react from '@vitejs/plugin-react';
import laravel from 'laravel-vite-plugin';
import { defineConfig, lazyPlugins } from 'vite-plus';

export default defineConfig({
    lint: {
        ignorePatterns: ['public/**', 'bootstrap/ssr/**', 'storage/**'],
        options: { denyWarnings: true, typeAware: true, typeCheck: true },
    },
    fmt: {
        printWidth: 120,
        tabWidth: 4,
        singleQuote: true,
        ignorePatterns: ['**/*.md', 'resources/views/**'],
    },
    plugins: lazyPlugins(() => [
        laravel({
            input: ['resources/css/app.css', 'resources/js/app.tsx'],
            refresh: false,
            detectTls: false,
        }),
        inertia(),
        react(),
        tailwindcss(),
        wgslVitePlugin(),
    ]),
    server: {
        // Em Docker: VITE_SERVER_HOST=0.0.0.0 (compose) para escutar fora do container;
        // o navegador fala com localhost:5183 (porta publicada). Sem `origin`: ele restringe o CORS.
        host: process.env.VITE_SERVER_HOST ?? 'localhost',
        port: 5183,
        strictPort: true,
        hmr: { host: 'localhost' },
        watch: { ignored: ['**/storage/**'] },
    },
});
