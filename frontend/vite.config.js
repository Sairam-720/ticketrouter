import { defineConfig } from 'vite'

export default defineConfig({
  // keep your existing plugins here (e.g., plugins: [react()])
  server: {
    host: 'localhost',
    port: 5173,
    allowedHosts: true,
    proxy: {
      '/api': 'http://127.0.0.1:8000',
      '/health': 'http://127.0.0.1:8000'
    }
  }
})
