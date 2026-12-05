import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'

export default defineConfig({
  plugins: [vue()],
  // The host document must explicitly delegate pointer lock to the embedded Godot game.
  server: { headers: { 'Permissions-Policy': 'pointer-lock=(self)' } },
  preview: { headers: { 'Permissions-Policy': 'pointer-lock=(self)' } }
})
