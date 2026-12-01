/**
 * ID de cliente OAuth de Google (Google Cloud → Google Auth Platform → Clientes → canchas-angular).
 * NO es un secreto: Google lo exige en el navegador para mostrar el botón "Continuar con Google".
 * El "secreto del cliente" NUNCA va en el frontend (y este proyecto no lo usa).
 *
 * Orígenes autorizados configurados en Google: http://localhost y http://localhost:4200.
 * Al desplegar en Render hay que agregar también la URL del frontend (https://...onrender.com).
 */
export const GOOGLE_CLIENT_ID = '385753730469-2olgoq86lmc3o1jeh40bap9np34cr78a.apps.googleusercontent.com';