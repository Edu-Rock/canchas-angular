/**
 * Datos del recinto que se muestran en la página de inicio y en los botones de contacto.
 * ✏️ Reemplázalos por los datos reales del recinto.
 */
export const RECINTO = {
  nombre: 'Complejo Deportivo',
  direccion: 'Puente Piedra 123',
  distrito: 'Puente Piedra',
  horario: '08:00 a 23:00',
  /** Celular de WhatsApp: código de país + número, solo dígitos (Perú: 51 + 9 dígitos). */
  whatsapp: '51997788190',
  /** Teléfono para llamadas (puede ser el mismo celular). */
  telefono: '997788190',
  correo: 'edu.rock@complejodeportivo.pe',
  /** Redes sociales: déjalas vacías ('') para ocultarlas. */
  facebook: '',
  instagram: '',
  tiktok: ''
};

/** Mensaje que aparece escrito al abrir WhatsApp desde el botón flotante. */
export const MENSAJE_WHATSAPP = 'Hola, quisiera información sobre las canchas y los horarios disponibles.';

/** Solo los dígitos del número de WhatsApp ("+51 987 654 321" → "51987654321"). */
export function numeroWhatsapp(numero: string = RECINTO.whatsapp): string {
  return numero.replace(/\D/g, '');
}

/** true si el número tiene el formato esperado (código de país + al menos 8 dígitos). */
export function whatsappConfigurado(numero: string = RECINTO.whatsapp): boolean {
  return numeroWhatsapp(numero).length >= 10;
}

/** Enlace que abre un chat de WhatsApp con el recinto y el mensaje ya escrito. */
export function enlaceWhatsapp(mensaje: string = MENSAJE_WHATSAPP, numero: string = RECINTO.whatsapp): string {
  return `https://wa.me/${numeroWhatsapp(numero)}?text=${encodeURIComponent(mensaje)}`;
}

/** Enlace de llamada telefónica ("+51 987 654 321" → "tel:+51987654321"). */
export function enlaceTelefono(telefono: string = RECINTO.telefono): string {
  return `tel:${telefono.replace(/[^\d+]/g, '')}`;
}

/** Abre Google Maps con la dirección del recinto. */
export function enlaceMapa(): string {
  const consulta = `${RECINTO.nombre}, ${RECINTO.direccion}, ${RECINTO.distrito}, Perú`;
  return `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(consulta)}`;
}
