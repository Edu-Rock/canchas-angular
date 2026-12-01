import { Injectable } from '@angular/core';
import { GOOGLE_CLIENT_ID } from '../google.config';

/** Respuesta que entrega Google al elegir la cuenta: "credential" es el ID token (un JWT firmado por Google). */
export interface RespuestaGoogle {
  credential: string;
}

/** Parte de la librería Google Identity Services que usamos (tipado propio, sin `any`). */
interface GoogleAccountsId {
  initialize(config: {
    client_id: string;
    callback: (respuesta: RespuestaGoogle) => void;
    auto_select?: boolean;
    cancel_on_tap_outside?: boolean;
  }): void;
  renderButton(
    elemento: HTMLElement,
    opciones: {
      type?: 'standard' | 'icon';
      theme?: 'outline' | 'filled_blue' | 'filled_black';
      size?: 'large' | 'medium' | 'small';
      text?: 'signin_with' | 'signup_with' | 'continue_with' | 'signin';
      shape?: 'rectangular' | 'pill';
      width?: number;
      locale?: string;
    }
  ): void;
  disableAutoSelect(): void;
}

interface VentanaConGoogle {
  google?: { accounts?: { id?: GoogleAccountsId } };
}

const URL_SCRIPT = 'https://accounts.google.com/gsi/client';

/**
 * Carga (una sola vez) el script oficial de Google y dibuja el botón "Continuar con Google".
 * No usamos el "secreto del cliente": el navegador solo recibe un ID token que el backend verifica.
 */
@Injectable({
  providedIn: 'root'
})
export class GoogleIdentityService {
  private carga: Promise<GoogleAccountsId> | null = null;

  /** Dibuja el botón dentro de `elemento`. `alElegirCuenta` recibe el ID token. */
  async mostrarBoton(elemento: HTMLElement, alElegirCuenta: (idToken: string) => void): Promise<void> {
    const api = await this.cargar();
    api.initialize({
      client_id: GOOGLE_CLIENT_ID,
      callback: (respuesta) => alElegirCuenta(respuesta.credential),
      auto_select: false,
      cancel_on_tap_outside: true
    });
    api.renderButton(elemento, {
      type: 'standard',
      theme: 'outline',
      size: 'large',
      text: 'continue_with',
      shape: 'pill',
      width: 300,
      locale: 'es'
    });
  }

  /** Al cerrar sesión: que Google no vuelva a entrar solo con la misma cuenta. */
  olvidarCuenta(): void {
    this.api()?.disableAutoSelect();
  }

  private api(): GoogleAccountsId | undefined {
    return (globalThis as unknown as VentanaConGoogle).google?.accounts?.id;
  }

  private cargar(): Promise<GoogleAccountsId> {
    const yaCargado = this.api();
    if (yaCargado) return Promise.resolve(yaCargado);
    if (this.carga) return this.carga;

    this.carga = new Promise<GoogleAccountsId>((resolver, rechazar) => {
      const script = document.createElement('script');
      script.src = URL_SCRIPT;
      script.async = true;
      script.defer = true;
      script.onload = () => {
        const api = this.api();
        if (api) {
          resolver(api);
        } else {
          rechazar(new Error('Google Identity Services no está disponible'));
        }
      };
      script.onerror = () => {
        this.carga = null;
        rechazar(new Error('No se pudo cargar el botón de Google (¿sin Internet?)'));
      };
      document.head.appendChild(script);
    });
    return this.carga;
  }
}