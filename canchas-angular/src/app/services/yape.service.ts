import { Injectable } from '@angular/core';
import { MP_PUBLIC_KEY } from '../mercadopago.config';

/** Parte del SDK de Mercado Pago (MercadoPago.js v2) que usamos. Tipado propio, sin `any`. */
interface TokenYape {
  id: string;
}

interface InstanciaMercadoPago {
  yape(opciones: { otp: string; phoneNumber: string }): { create(): Promise<TokenYape> };
}

type ConstructorMercadoPago = new (publicKey: string, opciones?: { locale?: string }) => InstanciaMercadoPago;

interface VentanaConMercadoPago {
  MercadoPago?: ConstructorMercadoPago;
}

const URL_SDK = 'https://sdk.mercadopago.com/js/v2';

/**
 * Genera el token de Yape en el navegador con el SDK oficial de Mercado Pago:
 * celular + código de aprobación (OTP) → token de UN SOLO USO.
 * El celular y el OTP no se envían a nuestro backend; solo el token.
 */
@Injectable({
  providedIn: 'root'
})
export class YapeService {
  private sdk: Promise<InstanciaMercadoPago> | null = null;

  async crearToken(celular: string, otp: string): Promise<string> {
    const mp = await this.cargarSdk();
    const resultado = await mp.yape({ otp, phoneNumber: celular }).create();
    if (!resultado?.id) {
      throw new Error('Mercado Pago no devolvió el token de Yape');
    }
    return resultado.id;
  }

  private cargarSdk(): Promise<InstanciaMercadoPago> {
    if (this.sdk) return this.sdk;

    this.sdk = new Promise<InstanciaMercadoPago>((resolver, rechazar) => {
      const crear = (): void => {
        const Constructor = (globalThis as unknown as VentanaConMercadoPago).MercadoPago;
        if (Constructor) {
          resolver(new Constructor(MP_PUBLIC_KEY, { locale: 'es-PE' }));
        } else {
          rechazar(new Error('El SDK de Mercado Pago no está disponible'));
        }
      };
      if ((globalThis as unknown as VentanaConMercadoPago).MercadoPago) {
        crear();
        return;
      }
      const script = document.createElement('script');
      script.src = URL_SDK;
      script.async = true;
      script.onload = crear;
      script.onerror = () => {
        this.sdk = null;
        rechazar(new Error('No se pudo cargar Mercado Pago (¿sin Internet?)'));
      };
      document.head.appendChild(script);
    });
    return this.sdk;
  }
}