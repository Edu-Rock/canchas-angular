import {
  Component, DestroyRef, ElementRef, OnInit, computed, effect, inject, signal, viewChild
} from '@angular/core';
import { RouterLink } from '@angular/router';
import { CanchaService } from '../../services/cancha.service';
import { DisponibilidadDia, nombreModalidad } from '../../models/cancha';
import { hhmm } from '../../models/reserva';
import { IlustracionCancha } from '../ilustracion-cancha/ilustracion-cancha';
import { enlaceWhatsapp, whatsappConfigurado } from '../../recinto.config';

/** Una diapositiva del carrusel, armada a partir de la disponibilidad del día. */
export interface Diapositiva {
  id: number;
  lugar: string;
  titulo1: string;
  titulo2: string;
  descripcion: string;
  tipoGrass: string;
  nombre: string;
  imagenUrl: string | null;
  disponible: boolean;
}

/** Posición y tamaño de una tarjeta dentro del carrusel (en píxeles). */
interface Caja {
  x: number;
  y: number;
  w: number;
  h: number;
  radio: number;
  z: number;
  escala: number;
  retraso: number;
}

/** Tiempo que cada cancha queda en pantalla antes de pasar a la siguiente. */
export const INTERVALO_MS = 6000;
/** Duración de la animación de las tarjetas (debe coincidir con --duracion en el CSS). */
const DURACION_MS = 800;
/** Debajo de este ancho se ocultan las miniaturas (celulares y tablets). */
const ANCHO_COMPACTO = 900;

function iso(d: Date): string {
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
}

/** "Cancha 1 - Monumental" → ["CANCHA 1", "MONUMENTAL"]; "Los Pinos" → ["LOS", "PINOS"]. */
export function partirNombre(nombre: string): [string, string] {
  const limpio = nombre.trim();
  const guion = limpio.split(/\s+[-–—]\s+/);
  if (guion.length > 1) {
    return [guion[0].toUpperCase(), guion.slice(1).join(' ').toUpperCase()];
  }
  const palabras = limpio.split(/\s+/);
  if (palabras.length === 1) {
    return [palabras[0].toUpperCase(), ''];
  }
  const mitad = Math.ceil(palabras.length / 2);
  return [palabras.slice(0, mitad).join(' ').toUpperCase(), palabras.slice(mitad).join(' ').toUpperCase()];
}

export function aDiapositiva(d: DisponibilidadDia): Diapositiva {
  const [titulo1, titulo2] = partirNombre(d.nombre);
  const modalidad = nombreModalidad(d.modalidad);
  const lugar = [modalidad, d.tipoGrass].filter((x) => !!x).join(' · ');
  const disponible = d.estado === 'DISPONIBLE';
  const capacidad = d.capacidadJugadores ? ` para ${d.capacidadJugadores} jugadores` : '';
  let descripcion: string;
  if (!disponible) {
    descripcion = d.estado === 'MANTENIMIENTO'
      ? `Cancha${capacidad} en mantenimiento: por ahora no acepta reservas. Revisa las demás canchas del recinto.`
      : `Cancha${capacidad} fuera de servicio por el momento.`;
  } else if (d.horasLibres > 0 && d.proximoLibre) {
    descripcion = `Cancha${capacidad} a S/ ${d.precioHora} por hora. Hoy quedan ${d.horasLibres} `
      + `${d.horasLibres === 1 ? 'hora libre' : 'horas libres'}; el próximo horario es a las ${hhmm(d.proximoLibre)}.`;
  } else {
    descripcion = `Cancha${capacidad} a S/ ${d.precioHora} por hora. Hoy ya no quedan horarios libres: reserva para otro día.`;
  }
  return {
    id: d.idCancha, lugar, titulo1, titulo2, descripcion, tipoGrass: d.tipoGrass, nombre: d.nombre,
    imagenUrl: d.imagenUrl, disponible
  };
}

/**
 * Carrusel de la portada con las canchas del recinto.
 * La cancha activa ocupa todo el fondo; las demás esperan como miniaturas a la derecha
 * y cada INTERVALO_MS la primera miniatura crece hasta ocupar el fondo.
 *
 * Animación inspirada en "Timed Cards Opening" de Dilum Sanjaya (CodePen, licencia MIT),
 * reescrita con signals y transiciones CSS de Angular (sin GSAP).
 * Datos: GET /api/canchas/disponibilidad?fecha=hoy (público, una sola petición).
 */
@Component({
  selector: 'app-carrusel-canchas',
  standalone: true,
  imports: [RouterLink, IlustracionCancha],
  templateUrl: './carrusel-canchas.html',
  styleUrl: './carrusel-canchas.css',
  host: {
    '(mouseenter)': 'pausado.set(true)',
    '(mouseleave)': 'pausado.set(false)',
    '(focusin)': 'pausado.set(true)',
    '(focusout)': 'pausado.set(false)'
  }
})
export class CarruselCanchas implements OnInit {
  private readonly canchaService = inject(CanchaService);
  private readonly destroyRef = inject(DestroyRef);
  private readonly escenario = viewChild<ElementRef<HTMLElement>>('escenario');

  readonly diapositivas = signal<Diapositiva[]>([]);
  readonly cargando = signal(true);
  /** Orden de las tarjetas: la primera es la activa. Guarda índices de `diapositivas`. */
  readonly orden = signal<number[]>([]);
  /** Tarjeta que acaba de dejar de ser la activa: se queda detrás, agrandándose, mientras la nueva crece. */
  readonly saliendo = signal<number | null>(null);
  /** Tarjeta que se reubica al final sin animación (para que no cruce la pantalla). */
  readonly sinTransicion = signal<number | null>(null);
  /** Cuenta los cambios de diapositiva; reinicia la barra de tiempo. */
  readonly paso = signal(0);
  readonly pausado = signal(false);
  readonly ancho = signal(1200);
  readonly alto = signal(620);

  readonly activa = computed(() => this.orden()[0] ?? 0);
  readonly actual = computed(() => this.diapositivas()[this.activa()]);
  readonly total = computed(() => this.diapositivas().length);
  readonly compacto = computed(() => this.ancho() < ANCHO_COMPACTO);
  readonly progreso = computed(() => this.total() ? ((this.activa() + 1) / this.total()) * 100 : 0);
  readonly numero = computed(() => String(this.activa() + 1).padStart(2, '0'));
  readonly totalTexto = computed(() => String(this.total()).padStart(2, '0'));

  /** Medidas de las miniaturas según el alto del carrusel (el original asume pantalla completa). */
  private readonly medidas = computed(() => {
    const alto = this.alto();
    const ch = Math.round(Math.min(300, Math.max(200, alto * 0.45)));
    const cw = Math.round(ch * 2 / 3);
    const gap = Math.round(cw * 0.2);
    const top = alto - ch - 150;
    const left = Math.max(this.ancho() * 0.52, this.ancho() - 830);
    return { cw, ch, gap, top, left };
  });

  /** Posición de la barra de paginación (debajo de las miniaturas). */
  readonly paginacion = computed(() => {
    const m = this.medidas();
    return this.compacto() ? null : { x: m.left, y: m.top + m.ch + 34 };
  });

  /** Caja de cada tarjeta, en el mismo orden que `diapositivas`. */
  readonly cajas = computed<Caja[]>(() => {
    const orden = this.orden();
    const m = this.medidas();
    const cajas: Caja[] = new Array(orden.length);
    orden.forEach((indice, posicion) => {
      if (posicion === 0) {
        cajas[indice] = { x: 0, y: 0, w: this.ancho(), h: this.alto(), radio: 0, z: 20, escala: 1, retraso: 0 };
      } else if (indice === this.saliendo()) {
        cajas[indice] = { x: 0, y: 0, w: this.ancho(), h: this.alto(), radio: 0, z: 10, escala: 1.25, retraso: 0 };
      } else {
        const x = this.compacto() ? this.ancho() + 40 : m.left + (posicion - 1) * (m.cw + m.gap);
        cajas[indice] = { x, y: m.top, w: m.cw, h: m.ch, radio: 12, z: 30, escala: 1, retraso: 0.08 * posicion };
      }
    });
    return cajas;
  });

  private temporizador: ReturnType<typeof setTimeout> | null = null;
  private limpieza: ReturnType<typeof setTimeout> | null = null;
  private readonly sinMovimiento =
    typeof matchMedia === 'function' && matchMedia('(prefers-reduced-motion: reduce)').matches;

  protected readonly INTERVALO_MS = INTERVALO_MS;
  protected readonly conWhatsapp = whatsappConfigurado();

  /** Chat de WhatsApp con la consulta sobre la cancha que se está viendo. */
  whatsappDe(d: Diapositiva): string {
    return enlaceWhatsapp(`Hola, quisiera consultar por la ${d.nombre}: horarios libres y precio.`);
  }

  ngOnInit(): void {
    const suscripcion = this.canchaService.disponibilidadDia(iso(new Date())).subscribe({
      next: (datos) => {
        // Las canchas disponibles primero; INACTIVA no se muestra en la portada.
        const visibles = datos
          .filter((d) => d.estado !== 'INACTIVA')
          .sort((a, b) => Number(b.estado === 'DISPONIBLE') - Number(a.estado === 'DISPONIBLE'));
        this.diapositivas.set(visibles.map(aDiapositiva));
        this.orden.set(visibles.map((_, i) => i));
        this.cargando.set(false);
        this.programar();
      },
      error: () => this.cargando.set(false)
    });
    this.destroyRef.onDestroy(() => {
      suscripcion.unsubscribe();
      this.detener();
    });
  }

  /** Mide el escenario cada vez que aparece o cambia de tamaño (las posiciones dependen de él). */
  private readonly medicion = effect((alLimpiar) => {
    const el = this.escenario()?.nativeElement;
    if (!el || typeof ResizeObserver === 'undefined') {
      return;
    }
    const medir = () => {
      const r = el.getBoundingClientRect();
      if (r.width > 0) {
        this.ancho.set(Math.round(r.width));
        this.alto.set(Math.round(r.height));
      }
    };
    const observador = new ResizeObserver(medir);
    observador.observe(el);
    medir();
    alLimpiar(() => observador.disconnect());
  });

  /** Avanza a la siguiente cancha (la primera miniatura crece hasta ocupar el fondo). */
  siguiente(): void {
    if (this.total() < 2) {
      return;
    }
    const anterior = this.orden()[0];
    this.terminarLimpieza();
    this.orden.update((o) => [...o.slice(1), o[0]]);
    this.saliendo.set(anterior);
    this.paso.update((p) => p + 1);
    // Cuando la nueva activa ya cubre el fondo, la anterior pasa al final de la fila sin animarse.
    this.limpieza = setTimeout(() => this.reubicar(anterior), DURACION_MS + 50);
    this.programar();
  }

  /** Vuelve a la cancha anterior (la última miniatura pasa al fondo y la activa vuelve a la fila). */
  anterior(): void {
    if (this.total() < 2) {
      return;
    }
    this.terminarLimpieza();
    this.orden.update((o) => [o[o.length - 1], ...o.slice(0, -1)]);
    this.paso.update((p) => p + 1);
    this.programar();
  }

  /** Salta directamente a una cancha (puntos de navegación en celular). */
  irA(indice: number): void {
    while (this.activa() !== indice && this.total() > 1) {
      this.terminarLimpieza();
      this.orden.update((o) => [...o.slice(1), o[0]]);
    }
    this.paso.update((p) => p + 1);
    this.programar();
  }

  estilo(indice: number): Record<string, string> {
    const c = this.cajas()[indice];
    if (!c) {
      return {};
    }
    return {
      width: `${c.w}px`,
      height: `${c.h}px`,
      transform: `translate(${c.x}px, ${c.y}px) scale(${c.escala})`,
      'border-radius': `${c.radio}px`,
      'z-index': String(c.z),
      'transition-delay': `${c.retraso}s`
    };
  }

  private reubicar(indice: number): void {
    this.sinTransicion.set(indice);
    this.saliendo.set(null);
    // Dos cuadros después se reactivan las transiciones para esa tarjeta.
    requestAnimationFrame(() => requestAnimationFrame(() => this.sinTransicion.set(null)));
    this.limpieza = null;
  }

  private terminarLimpieza(): void {
    if (this.limpieza !== null) {
      clearTimeout(this.limpieza);
      this.limpieza = null;
      this.saliendo.set(null);
    }
  }

  private programar(): void {
    if (this.temporizador !== null) {
      clearTimeout(this.temporizador);
    }
    if (this.total() < 2 || this.sinMovimiento) {
      this.temporizador = null;
      return;
    }
    this.temporizador = setTimeout(() => {
      // Si el usuario tiene el cursor encima o la pestaña está oculta, se espera otra vuelta.
      const oculta = typeof document !== 'undefined' && document.hidden;
      if (this.pausado() || oculta) {
        this.programar();
      } else {
        this.siguiente();
      }
    }, INTERVALO_MS);
  }

  private detener(): void {
    if (this.temporizador !== null) {
      clearTimeout(this.temporizador);
    }
    if (this.limpieza !== null) {
      clearTimeout(this.limpieza);
    }
  }
}
