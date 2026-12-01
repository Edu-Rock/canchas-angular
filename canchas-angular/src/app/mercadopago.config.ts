/**
 * Public Key de Mercado Pago (Tus integraciones → la aplicación → Pruebas → Credenciales de prueba).
 * Es PÚBLICA: el SDK la usa en el navegador para generar el token de Yape.
 * El Access Token (secreto) NUNCA va aquí: está solo en el .env del backend (MP_ACCESS_TOKEN).
 *
 * Al pasar a producción se reemplaza por la Public Key de producción.
 */
export const MP_PUBLIC_KEY = 'TEST-b2a39e98-7b83-4d2e-8d85-f16e06eb0348';

/** true mientras se usen credenciales de prueba: muestra la ayuda con los celulares de prueba. */
export const MP_MODO_PRUEBA = MP_PUBLIC_KEY.startsWith('TEST-');