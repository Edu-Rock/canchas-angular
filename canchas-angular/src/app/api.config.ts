/**
 * URL base de la API de Spring Boot (demospring).
 * - En tu PC (localhost) → backend local en el puerto 8080.
 * - Publicado en Render → backend desplegado en Render.
 *
 * ⚠️ Después de crear el backend en Render, reemplaza URL_BACKEND_RENDER
 *    por la URL que te asigne Render (sin "/" al final).
 */
const URL_BACKEND_RENDER = 'https://demospring-api.onrender.com';

const enLocal = ['localhost', '127.0.0.1'].includes(globalThis.location?.hostname ?? 'localhost');

export const API_URL = enLocal ? 'http://localhost:8080/api' : `${URL_BACKEND_RENDER}/api`;