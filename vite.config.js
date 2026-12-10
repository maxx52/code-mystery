import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'

export default defineConfig({
  plugins: [vue()],
  worker: { format: 'es' },
  // QuickJS ships its own .wasm next to the ES module. Pre-bundling rewrites that
  // URL and the browser receives HTML instead of WebAssembly, so serve it directly.
  optimizeDeps: { exclude: ['quickjs-emscripten'] },
  assetsInclude: ['**/*.wasm'],
})
