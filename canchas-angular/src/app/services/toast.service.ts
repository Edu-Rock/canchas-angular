import { Injectable, signal } from '@angular/core';

export type TipoToast = 'exito' | 'error' | 'advertencia' | 'info';

export interface Toast {
  id: number;
  tipo: TipoToast;
  titulo: string;
  detalle?: string;
}

/** Duración en pantalla (ms). Los errores no se cierran solos: el usuario debe leerlos. */
const DURACION: Record<TipoToast, number | null> = {
  exito: 4000,
  info: 4000,
  advertencia: 6000,
  error: null
};

const MAXIMO_VISIBLES = 3;

/**
 * Notificaciones flotantes ("toasts") de todo el sistema.
 * Uso: inject(ToastService).exito('Cancha creada', 'Cancha Norte · S/ 80');
 */
@Injectable({
  providedIn: 'root'
})
export class ToastService {
  private siguienteId = 1;
  private readonly temporizadores = new Map<number, { timer: ReturnType<typeof setTimeout>; fin: number; restante: number }>();

  /** Toasts visibles (el contenedor los dibuja). */
  readonly toasts = signal<Toast[]>([]);

  exito(titulo: string, detalle?: string): void {
    this.mostrar('exito', titulo, detalle);
  }

  error(titulo: string, detalle?: string): void {
    this.mostrar('error', titulo, detalle);
  }

  advertencia(titulo: string, detalle?: string): void {
    this.mostrar('advertencia', titulo, detalle);
  }

  info(titulo: string, detalle?: string): void {
    this.mostrar('info', titulo, detalle);
  }

  cerrar(id: number): void {
    const t = this.temporizadores.get(id);
    if (t) {
      clearTimeout(t.timer);
      this.temporizadores.delete(id);
    }
    this.toasts.update((lista) => lista.filter((x) => x.id !== id));
  }

  /** Al pasar el mouse encima, el toast deja de contar el tiempo. */
  pausar(id: number): void {
    const t = this.temporizadores.get(id);
    if (t) {
      clearTimeout(t.timer);
      t.restante = Math.max(0, t.fin - Date.now());
    }
  }

  reanudar(id: number): void {
    const t = this.temporizadores.get(id);
    if (t) {
      this.programarCierre(id, t.restante);
    }
  }

  private mostrar(tipo: TipoToast, titulo: string, detalle?: string): void {
    // Evita duplicados (por ejemplo, varias peticiones fallando a la vez sin conexión)
    if (this.toasts().some((t) => t.tipo === tipo && t.titulo === titulo && t.detalle === detalle)) {
      return;
    }
    const toast: Toast = { id: this.siguienteId++, tipo, titulo, detalle };
    const lista = [...this.toasts(), toast];
    while (lista.length > MAXIMO_VISIBLES) {
      const viejo = lista.shift();
      if (viejo) {
        const t = this.temporizadores.get(viejo.id);
        if (t) clearTimeout(t.timer);
        this.temporizadores.delete(viejo.id);
      }
    }
    this.toasts.set(lista);

    const duracion = DURACION[tipo];
    if (duracion !== null) {
      this.programarCierre(toast.id, duracion);
    }
  }

  private programarCierre(id: number, ms: number): void {
    const timer = setTimeout(() => this.cerrar(id), ms);
    this.temporizadores.set(id, { timer, fin: Date.now() + ms, restante: ms });
  }
}