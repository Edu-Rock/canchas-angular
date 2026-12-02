import { Component } from '@angular/core';
import {
  RECINTO, enlaceMapa, enlaceTelefono, enlaceWhatsapp, whatsappConfigurado
} from '../../recinto.config';

/** Una forma de contactar al recinto (tarjeta de la sección "Contáctanos"). */
interface MedioContacto {
  clase: string;
  titulo: string;
  detalle: string;
  accion: string;
  enlace: string;
  externo: boolean;
}

/** Red social con enlace propio (se muestra solo si está configurada en recinto.config.ts). */
interface Red {
  nombre: string;
  enlace: string;
}

/** Sección "Contáctanos" de la página de inicio: WhatsApp, llamada, correo, ubicación y horario. */
@Component({
  selector: 'app-contacto-recinto',
  standalone: true,
  templateUrl: './contacto-recinto.html',
  styleUrl: './contacto-recinto.css'
})
export class ContactoRecinto {
  protected readonly recinto = RECINTO;

  readonly medios: MedioContacto[] = [
    ...(whatsappConfigurado()
      ? [{
          clase: 'whatsapp', titulo: 'WhatsApp', detalle: 'Respuesta rápida para reservas, precios y campeonatos.',
          accion: 'Escribir por WhatsApp', enlace: enlaceWhatsapp(), externo: true
        }]
      : []),
    {
      clase: 'telefono', titulo: 'Llámanos', detalle: RECINTO.telefono,
      accion: 'Llamar ahora', enlace: enlaceTelefono(), externo: false
    },
    {
      clase: 'correo', titulo: 'Correo', detalle: RECINTO.correo,
      accion: 'Enviar correo', enlace: `mailto:${RECINTO.correo}?subject=${encodeURIComponent('Consulta sobre canchas')}`,
      externo: false
    },
    {
      clase: 'mapa', titulo: 'Ubicación', detalle: `${RECINTO.direccion}, ${RECINTO.distrito}`,
      accion: 'Cómo llegar', enlace: enlaceMapa(), externo: true
    }
  ];

  readonly redes: Red[] = [
    { nombre: 'Facebook', enlace: RECINTO.facebook },
    { nombre: 'Instagram', enlace: RECINTO.instagram },
    { nombre: 'TikTok', enlace: RECINTO.tiktok }
  ].filter((r) => r.enlace.trim().length > 0);
}
