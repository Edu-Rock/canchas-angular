# =====================================================================
# Carrusel de canchas en la portada (inspirado en "Timed Cards Opening", MIT)
# Escribe 4 archivos nuevos y actualiza home.html, home.ts y styles.css
# Ejecutar desde cualquier carpeta:  powershell -ExecutionPolicy Bypass -File .\carrusel-canchas.ps1
# =====================================================================
$ErrorActionPreference = 'Stop'
$base = 'C:\Angular\canchas-angular'
if (-not (Test-Path "$base\angular.json")) { throw "No encuentro $base\angular.json. Revisa la ruta del proyecto." }
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Escribir($ruta, $contenido) {
  $destino = Join-Path $base $ruta
  New-Item -ItemType Directory -Force -Path (Split-Path $destino) | Out-Null
  [System.IO.File]::WriteAllText($destino, $contenido.Replace("`r`n", "`n"), $utf8)
  Write-Host "  escrito: $ruta" -ForegroundColor Green
}

Escribir 'src\app\components\carrusel-canchas\carrusel-canchas.ts' @'
import {
  Component, DestroyRef, ElementRef, OnInit, computed, effect, inject, signal, viewChild
} from '@angular/core';
import { RouterLink } from '@angular/router';
import { CanchaService } from '../../services/cancha.service';
import { DisponibilidadDia, nombreModalidad } from '../../models/cancha';
import { hhmm } from '../../models/reserva';
import { IlustracionCancha } from '../ilustracion-cancha/ilustracion-cancha';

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
    const top = alto - ch - 110;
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

'@

Escribir 'src\app\components\carrusel-canchas\carrusel-canchas.html' @'
@if (diapositivas().length > 0) {
  <section class="carrusel" [class.compacto]="compacto()" aria-roledescription="carrusel" aria-label="Canchas del recinto">
    <!-- Barra de tiempo: se reinicia en cada cambio de cancha -->
    @for (p of [paso()]; track p) {
      <div class="indicador" [class.detenido]="pausado()" [style.animation-duration.ms]="INTERVALO_MS"></div>
    }

    <div class="escenario" #escenario>
      @for (d of diapositivas(); track d.id; let i = $index) {
        <div class="tarjeta" [style]="estilo(i)"
             [class.activa]="i === activa()" [class.saliendo]="i === saliendo()" [class.sin-transicion]="i === sinTransicion()"
             [attr.aria-hidden]="i !== activa()">
          <app-ilustracion-cancha class="fondo" [tipoGrass]="d.tipoGrass" [nombre]="d.nombre" [imagenUrl]="d.imagenUrl" />
          <div class="miniatura">
            <span class="linea"></span>
            <span class="lugar">{{ d.lugar }}</span>
            <strong>{{ d.titulo1 }}</strong>
            <strong>{{ d.titulo2 }}</strong>
          </div>
        </div>
      }
      <div class="sombra"></div>

      <!-- Textos de la cancha activa: se vuelven a crear (y animar) en cada cambio -->
      @for (d of [actual()]; track paso()) {
        <div class="detalles" aria-live="polite">
          <div class="caja-lugar"><div class="lugar">{{ d.lugar }}</div></div>
          <div class="caja-titulo"><h2 class="titulo-1">{{ d.titulo1 }}</h2></div>
          @if (d.titulo2) {
            <div class="caja-titulo"><div class="titulo-2">{{ d.titulo2 }}</div></div>
          }
          <p class="descripcion">{{ d.descripcion }}</p>
          <div class="acciones">
            @if (d.disponible) {
              <a class="reservar" routerLink="/reservar" [queryParams]="{ cancha: d.id }">Reservar esta cancha</a>
            }
            <a class="ver" routerLink="/canchas">Ver todas las canchas</a>
          </div>
        </div>
      }

      @if (total() > 1) {
        @if (paginacion(); as pos) {
          <div class="paginacion" [style.transform]="'translate(' + pos.x + 'px, ' + pos.y + 'px)'">
            <button type="button" class="flecha" (click)="anterior()" aria-label="Cancha anterior">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path stroke-linecap="round" stroke-linejoin="round" d="M15.75 19.5 8.25 12l7.5-7.5" /></svg>
            </button>
            <button type="button" class="flecha" (click)="siguiente()" aria-label="Cancha siguiente">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path stroke-linecap="round" stroke-linejoin="round" d="m8.25 4.5 7.5 7.5-7.5 7.5" /></svg>
            </button>
            <div class="progreso"><div class="avance" [style.width.%]="progreso()"></div></div>
            <div class="numero">
              @for (n of [numero()]; track n) {
                <span>{{ n }}</span>
              }
            </div>
          </div>
        } @else {
          <div class="puntos">
            @for (d of diapositivas(); track d.id; let i = $index) {
              <button type="button" [class.actual]="i === activa()" (click)="irA(i)"
                      [attr.aria-label]="'Ver ' + d.nombre"></button>
            }
          </div>
        }
      }
    </div>
  </section>
} @else if (cargando()) {
  <section class="carrusel cargando" aria-busy="true">
    <div class="escenario"><p class="espera">Cargando canchas…</p></div>
  </section>
}

'@

Escribir 'src\app\components\carrusel-canchas\carrusel-canchas.css' @'
/* Carrusel de canchas de la portada.
   Inspirado en "Timed Cards Opening" de Dilum Sanjaya (CodePen, licencia MIT). */

:host {
  display: block;
  --acento: #ecad29;
  --duracion: 0.8s;
  --curva: cubic-bezier(0.37, 0, 0.63, 1); /* equivalente a sine.inOut de GSAP */
  --texto: rgba(255, 255, 255, 0.92);
}

.carrusel {
  position: relative;
  overflow: hidden;
  background: #0f172a;
  color: var(--texto);
  font-family: 'Inter', system-ui, sans-serif;
}

.escenario {
  position: relative;
  height: clamp(540px, calc(100vh - 64px), 760px);
  overflow: hidden;
}

/* ---------- Barra de tiempo ---------- */
.indicador {
  position: absolute;
  inset: 0 0 auto 0;
  height: 4px;
  z-index: 60;
  background: var(--acento);
  transform-origin: left center;
  animation-name: llenar;
  animation-timing-function: linear;
  animation-fill-mode: forwards;
}

.indicador.detenido {
  animation-play-state: paused;
}

@keyframes llenar {
  from { transform: scaleX(0); }
  to { transform: scaleX(1); }
}

/* ---------- Tarjetas (fondo activo + miniaturas) ---------- */
.tarjeta {
  position: absolute;
  left: 0;
  top: 0;
  overflow: hidden;
  box-shadow: 6px 6px 18px 2px rgba(0, 0, 0, 0.55);
  transform-origin: center center;
  transition-property: transform, width, height, border-radius;
  transition-duration: var(--duracion);
  transition-timing-function: var(--curva);
  will-change: transform, width, height;
}

.tarjeta.activa {
  box-shadow: none;
}

.tarjeta.sin-transicion {
  transition: none !important;
}

.fondo {
  position: absolute;
  inset: 0;
}

.fondo ::ng-deep .imagen {
  min-height: 0;
}

/* Texto sobre cada miniatura */
.miniatura {
  position: absolute;
  inset: auto 0 0 0;
  z-index: 2;
  display: flex;
  flex-direction: column;
  gap: 2px;
  padding: 40px 16px 18px;
  background: linear-gradient(to top, rgba(0, 0, 0, 0.75), transparent);
  transition: opacity 0.3s var(--curva) 0.3s;
}

.tarjeta.activa .miniatura,
.tarjeta.saliendo .miniatura {
  opacity: 0;
  transition: none;
}

.miniatura .linea {
  width: 30px;
  height: 4px;
  margin-bottom: 6px;
  border-radius: 99px;
  background: var(--texto);
}

.miniatura .lugar {
  font-size: 12px;
  font-weight: 500;
}

.miniatura strong {
  font-family: 'Oswald', 'Inter', sans-serif;
  font-size: 19px;
  font-weight: 600;
  line-height: 1.15;
  letter-spacing: 0.5px;
}

/* Oscurece el lado izquierdo para que los textos se lean sobre cualquier foto */
.sombra {
  position: absolute;
  inset: 0;
  z-index: 21;
  pointer-events: none;
  background: linear-gradient(90deg, rgba(2, 6, 23, 0.82) 0%, rgba(2, 6, 23, 0.55) 40%, rgba(2, 6, 23, 0.1) 75%);
}

/* ---------- Textos de la cancha activa ---------- */
.detalles {
  position: absolute;
  z-index: 22;
  left: clamp(20px, 5vw, 64px);
  top: 50%;
  width: min(620px, 48vw);
  transform: translateY(-58%);
}

.caja-lugar,
.caja-titulo {
  /* Recorta solo arriba y abajo (para el efecto de subir), nunca a los lados */
  clip-path: inset(0 -100vw 0 -100vw);
}

.lugar,
.titulo-1,
.titulo-2,
.descripcion,
.acciones {
  animation: subir 0.7s var(--curva) both;
}

.lugar {
  position: relative;
  padding-top: 16px;
  font-size: 18px;
  font-weight: 500;
}

.lugar::before {
  content: '';
  position: absolute;
  left: 0;
  top: 0;
  width: 30px;
  height: 4px;
  border-radius: 99px;
  background: #ffffff;
}

.titulo-1,
.titulo-2 {
  margin: 0;
  font-family: 'Oswald', 'Inter', sans-serif;
  font-size: clamp(38px, 5.2vw, 72px);
  font-weight: 600;
  line-height: 1.12;
  overflow-wrap: anywhere;
  letter-spacing: 1px;
  color: #ffffff;
  animation-delay: 0.12s;
}

.titulo-2 {
  animation-delay: 0.18s;
}

.descripcion {
  margin: 16px 0 0;
  font-size: 15px;
  line-height: 1.6;
  color: rgba(255, 255, 255, 0.85);
  animation-delay: 0.3s;
  animation-duration: 0.5s;
}

.acciones {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 14px;
  margin-top: 26px;
  animation-delay: 0.36s;
  animation-duration: 0.5s;
}

.acciones a {
  display: inline-flex;
  align-items: center;
  height: 40px;
  padding: 0 24px;
  border-radius: 99px;
  font-size: 12px;
  font-weight: 600;
  letter-spacing: 0.6px;
  text-transform: uppercase;
  text-decoration: none;
  transition: background-color 0.2s, color 0.2s, transform 0.2s;
}

.reservar {
  color: #1a1a1a;
  background: var(--acento);
}

.reservar:hover {
  background: #f5c04a;
  transform: translateY(-1px);
}

.ver {
  color: #ffffff;
  border: 1px solid rgba(255, 255, 255, 0.85);
}

.ver:hover {
  color: #1a1a1a;
  background: #ffffff;
}

@keyframes subir {
  from { transform: translateY(105%); opacity: 0; }
  to { transform: translateY(0); opacity: 1; }
}

/* ---------- Paginación (escritorio) ---------- */
.paginacion {
  position: absolute;
  left: 0;
  top: 0;
  z-index: 60;
  display: flex;
  align-items: center;
  gap: 18px;
  transition: transform var(--duracion) var(--curva);
}

.flecha {
  display: grid;
  place-items: center;
  width: 50px;
  height: 50px;
  padding: 0;
  color: rgba(255, 255, 255, 0.7);
  background: transparent;
  border: 2px solid rgba(255, 255, 255, 0.35);
  border-radius: 999px;
  cursor: pointer;
  transition: color 0.2s, border-color 0.2s, background-color 0.2s;
}

.flecha:hover,
.flecha:focus-visible {
  color: #ffffff;
  border-color: #ffffff;
  background: rgba(255, 255, 255, 0.08);
  outline: none;
}

.flecha svg {
  width: 22px;
  height: 22px;
}

.progreso {
  width: clamp(160px, 26vw, 420px);
  height: 3px;
  margin-left: 6px;
  background: rgba(255, 255, 255, 0.2);
}

.avance {
  height: 100%;
  background: var(--acento);
  transition: width var(--duracion) var(--curva);
}

.numero {
  position: relative;
  width: 56px;
  height: 50px;
  overflow: hidden;
  font-size: 32px;
  font-weight: 700;
  color: #ffffff;
}

.numero span {
  position: absolute;
  inset: 0;
  display: grid;
  place-items: center;
  animation: subir 0.6s var(--curva) both;
}

/* ---------- Puntos (celular) ---------- */
.puntos {
  position: absolute;
  left: 50%;
  bottom: 22px;
  z-index: 60;
  display: flex;
  gap: 10px;
  transform: translateX(-50%);
}

.puntos button {
  width: 10px;
  height: 10px;
  padding: 0;
  border: 0;
  border-radius: 99px;
  background: rgba(255, 255, 255, 0.45);
  cursor: pointer;
  transition: width 0.3s var(--curva), background-color 0.3s;
}

.puntos button.actual {
  width: 28px;
  background: var(--acento);
}

/* ---------- Pantallas pequeñas ---------- */
.compacto .escenario {
  height: clamp(460px, 78vh, 620px);
}

.compacto .detalles {
  width: auto;
  right: 20px;
  transform: translateY(-50%);
}

.compacto .sombra {
  background: linear-gradient(180deg, rgba(2, 6, 23, 0.35) 0%, rgba(2, 6, 23, 0.8) 100%);
}

.compacto .descripcion {
  font-size: 14px;
}

/* ---------- Mientras carga ---------- */
.cargando .escenario {
  display: grid;
  place-items: center;
  background: linear-gradient(110deg, #0f172a 30%, #1e293b 50%, #0f172a 70%);
  background-size: 200% 100%;
  animation: brillo 1.4s linear infinite;
}

.espera {
  margin: 0;
  color: rgba(255, 255, 255, 0.6);
  font-size: 15px;
}

@keyframes brillo {
  to { background-position: -200% 0; }
}

/* Respeta la preferencia del sistema de reducir animaciones */
@media (prefers-reduced-motion: reduce) {
  .tarjeta,
  .avance,
  .paginacion {
    transition-duration: 0.01s;
  }
  .lugar,
  .titulo-1,
  .titulo-2,
  .descripcion,
  .acciones,
  .numero span,
  .indicador {
    animation: none;
  }
}

'@

Escribir 'src\app\components\carrusel-canchas\carrusel-canchas.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { of, throwError } from 'rxjs';
import { CanchaService } from '../../services/cancha.service';
import { DisponibilidadDia } from '../../models/cancha';
import { CarruselCanchas, aDiapositiva, partirNombre } from './carrusel-canchas';

function dia(parcial: Partial<DisponibilidadDia>): DisponibilidadDia {
  return {
    idCancha: 1, nombre: 'Cancha 1 - Monumental', tipoGrass: 'Sintético', precioHora: 90, estado: 'DISPONIBLE',
    imagenUrl: null, modalidad: 'FUTBOL_7', capacidadJugadores: 14, fecha: '2026-12-01',
    horasTotales: 15, horasReservadas: 3, horasLibres: 8, proximoLibre: '18:00:00', ...parcial
  };
}

describe('partirNombre', () => {
  it('separa el nombre en dos líneas por el guion o por la mitad de las palabras', () => {
    expect(partirNombre('Cancha 1 - Monumental')).toEqual(['CANCHA 1', 'MONUMENTAL']);
    expect(partirNombre('Los Pinos')).toEqual(['LOS', 'PINOS']);
    expect(partirNombre('Principal')).toEqual(['PRINCIPAL', '']);
  });
});

describe('aDiapositiva', () => {
  it('describe precio, horas libres y próximo horario de una cancha disponible', () => {
    const d = aDiapositiva(dia({}));
    expect(d.lugar).toBe('Fútbol 7 · Sintético');
    expect(d.descripcion).toContain('S/ 90 por hora');
    expect(d.descripcion).toContain('8 horas libres');
    expect(d.descripcion).toContain('18:00');
    expect(d.disponible).toBe(true);
  });

  it('avisa cuando la cancha está en mantenimiento y no permite reservarla', () => {
    const d = aDiapositiva(dia({ estado: 'MANTENIMIENTO', horasLibres: 0, proximoLibre: null }));
    expect(d.descripcion).toContain('mantenimiento');
    expect(d.disponible).toBe(false);
  });
});

describe('CarruselCanchas', () => {
  let fixture: ComponentFixture<CarruselCanchas>;
  let component: CarruselCanchas;

  async function crear(datos: DisponibilidadDia[] | 'error') {
    const servicio = {
      disponibilidadDia: () => (datos === 'error' ? throwError(() => new Error('sin conexión')) : of(datos))
    };
    await TestBed.configureTestingModule({
      imports: [CarruselCanchas],
      providers: [provideRouter([]), { provide: CanchaService, useValue: servicio }]
    }).compileComponents();
    fixture = TestBed.createComponent(CarruselCanchas);
    component = fixture.componentInstance;
    fixture.detectChanges();
    await fixture.whenStable();
  }

  afterEach(() => fixture?.destroy());

  it('muestra una tarjeta por cancha, con las disponibles primero y sin las inactivas', async () => {
    await crear([
      dia({ idCancha: 1, nombre: 'Cancha A', estado: 'MANTENIMIENTO' }),
      dia({ idCancha: 2, nombre: 'Cancha B' }),
      dia({ idCancha: 3, nombre: 'Cancha C', estado: 'INACTIVA' })
    ]);
    const el: HTMLElement = fixture.nativeElement;
    expect(el.querySelectorAll('.tarjeta').length).toBe(2);
    expect(component.actual().nombre).toBe('Cancha B');
    expect(el.querySelector('.titulo-1')?.textContent).toContain('CANCHA');
    expect(el.querySelector('a.reservar')?.getAttribute('href')).toContain('cancha=2');
  });

  it('las flechas avanzan y retroceden entre canchas', async () => {
    await crear([dia({ idCancha: 1, nombre: 'Uno' }), dia({ idCancha: 2, nombre: 'Dos' }), dia({ idCancha: 3, nombre: 'Tres' })]);
    expect(component.actual().nombre).toBe('Uno');
    component.siguiente();
    expect(component.actual().nombre).toBe('Dos');
    component.siguiente();
    expect(component.actual().nombre).toBe('Tres');
    component.anterior();
    expect(component.actual().nombre).toBe('Dos');
    component.irA(0);
    expect(component.actual().nombre).toBe('Uno');
  });

  it('la cancha activa ocupa todo el escenario y las demás quedan como miniaturas', async () => {
    await crear([dia({ idCancha: 1 }), dia({ idCancha: 2 })]);
    component.ancho.set(1200);
    component.alto.set(620);
    const [activa, miniatura] = component.cajas();
    expect(activa).toMatchObject({ x: 0, y: 0, w: 1200, h: 620, z: 20 });
    expect(miniatura.w).toBeLessThan(300);
    expect(miniatura.x).toBeGreaterThan(600);
  });

  it('si la API falla no muestra el carrusel', async () => {
    await crear('error');
    expect(fixture.nativeElement.querySelector('.carrusel')).toBeNull();
  });
});

'@

Escribir 'src\app\components\home\home.html' @'
<app-carrusel-canchas />

<main class="home">
  <h1>Sistema de Gestión de Canchas</h1>
  <p class="recinto">📍 {{ recinto.nombre }} · {{ recinto.direccion }}, {{ recinto.distrito }} · {{ recinto.horario }}</p>
  <p>Consulta las canchas, reserva un horario libre y sigue los campeonatos del recinto.</p>
  <div class="accesos">
    <a class="link-button" routerLink="/canchas">Ver canchas →</a>
    <a class="link-button verde" routerLink="/reservar">Reservar un horario →</a>
    <a class="link-button ambar" routerLink="/campeonatos">Campeonatos →</a>
  </div>

  <app-comunicados-inicio />

  <app-disponibilidad-hoy />
</main>
'@

Escribir 'src\app\components\home\home.ts' @'
import { Component } from '@angular/core';
import { RouterLink } from '@angular/router';
import { DisponibilidadHoy } from '../disponibilidad-hoy/disponibilidad-hoy';
import { ComunicadosInicio } from '../comunicados-inicio/comunicados-inicio';
import { CarruselCanchas } from '../carrusel-canchas/carrusel-canchas';
import { RECINTO } from '../../recinto.config';

@Component({
  selector: 'app-home',
  standalone: true,
  imports: [RouterLink, CarruselCanchas, DisponibilidadHoy, ComunicadosInicio],
  templateUrl: './home.html',
  styleUrl: './home.css'
})
export class Home {
  protected readonly recinto = RECINTO;
}
'@

Escribir 'src\styles.css' @'
/* Fuentes de la portada (carrusel de canchas): Inter para textos y Oswald para títulos */
@import url('https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Oswald:wght@500;600&display=swap');

/* You can add global styles to this file, and also import other style files */

'@

Write-Host ''
Write-Host 'Listo. Ahora ejecuta:' -ForegroundColor Cyan
Write-Host '  cd C:\Angular\canchas-angular'
Write-Host '  npx ng test --watch=false     (esperado: 34 archivos, 115 pruebas)'
Write-Host '  ng serve                      (abre http://localhost:4200)'
