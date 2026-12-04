import { Component, DestroyRef, OnInit, computed, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { HttpErrorResponse } from '@angular/common/http';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { CanchaService } from '../../services/cancha.service';
import { ReservaService } from '../../services/reserva.service';
import { MisReservasService } from '../../services/mis-reservas.service';
import { AuthService } from '../../services/auth.service';
import { Cancha, textoPrecio } from '../../models/cancha';
import { Disponibilidad, Reserva, ReservaClienteRequest, ReservaRequest, bloqueDeTorneo, esHoraPunta, hhmm, hoyISO, precioDeLaHora } from '../../models/reserva';
import { Observable } from 'rxjs';
import { mensajeDeError } from '../../models/api-error';
import { ToastService } from '../../services/toast.service';
import { PagoYape } from '../pago-yape/pago-yape';
import { ComprobantePago } from '../comprobante-pago/comprobante-pago';

/** Un bloque de 1 hora de la grilla ("18:00" → "19:00") y si se puede reservar. */
interface Slot {
  inicio: string;
  fin: string;
  estado: 'libre' | 'ocupado' | 'pasado' | 'torneo';
  /** En los de torneo: "Copa Verano: Halcones vs Real Barrio" (mejora 4). */
  detalle?: string;
  /** Precio de esa hora según la franja (mejora 2). */
  precio: number;
  /** true = hora punta (desde las 18:00 o fin de semana) en una cancha con precio de hora punta. */
  punta: boolean;
}

/**
 * Página de reservas.
 * - Pública: elegir cancha y fecha → ver horarios libres/ocupados (GET /disponibilidad).
 * - Administrador: seleccionar horario + datos del cliente → POST /api/reservas (CONFIRMADA).
 * - Cliente con Google: seleccionar horario → POST /api/mis-reservas (PENDIENTE, a su nombre).
 *   Si otro usuario reservó ese horario antes, el backend responde 409 y se muestra el mensaje.
 */
@Component({
  selector: 'app-reservar',
  standalone: true,
  imports: [ReactiveFormsModule, RouterLink, PagoYape, ComprobantePago],
  templateUrl: './reservar.html',
  styleUrl: './reservar.css'
})
export class Reservar implements OnInit {
  private readonly fb = inject(FormBuilder);
  private readonly canchaService = inject(CanchaService);
  private readonly reservaService = inject(ReservaService);
  private readonly misReservasService = inject(MisReservasService);
  private readonly route = inject(ActivatedRoute);
  private readonly destroyRef = inject(DestroyRef);
  protected readonly auth = inject(AuthService);
  private readonly toast = inject(ToastService);

  readonly hoy = hoyISO();
  readonly duraciones = [1, 2, 3, 4];

  readonly busqueda = this.fb.nonNullable.group({
    idCancha: [0, [Validators.min(1)]],
    fecha: [this.hoy, [Validators.required]]
  });

  readonly cliente = this.fb.nonNullable.group({
    clienteNombre: ['', [Validators.required, Validators.maxLength(100)]],
    clienteTelefono: ['', [Validators.maxLength(20), Validators.pattern(/^[0-9+ ]*$/)]],
    duracion: [1, [Validators.required]]
  });

  readonly canchas = signal<Cancha[]>([]);
  readonly disponibilidad = signal<Disponibilidad | null>(null);
  readonly cargando = signal(false);
  readonly guardando = signal(false);
  readonly errorMessage = signal('');
  readonly reservaCreada = signal<Reserva | null>(null);
  /** Formulario de Yape visible debajo de la reserva recién creada por un cliente. */
  readonly pagoAbierto = signal(false);
  /** Comprobante de pago (recibo) de la reserva recién pagada, abierto en una ventana. */
  readonly comprobanteAbierto = signal(false);

  /** Hora de inicio elegida en la grilla ("18:00"), o null. */
  readonly inicioSeleccionado = signal<string | null>(null);
  readonly duracion = signal(1);

  /** Grilla de 1 hora entre apertura y cierre, marcando ocupados y horas ya pasadas. */
  readonly slots = computed<Slot[]>(() => {
    const d = this.disponibilidad();
    if (!d) return [];
    const libres = new Set(d.libres.map((b) => hhmm(b.horaInicio)));
    const apertura = Number(hhmm(d.horaApertura).slice(0, 2));
    const cierre = Number(hhmm(d.horaCierre).slice(0, 2));
    const horaActual = new Date().getHours();
    const esHoy = d.fecha === this.hoy;

    const lista: Slot[] = [];
    for (let h = apertura; h < cierre; h++) {
      const inicio = `${String(h).padStart(2, '0')}:00`;
      const fin = `${String(h + 1).padStart(2, '0')}:00`;
      let estado: Slot['estado'] = libres.has(inicio) ? 'libre' : 'ocupado';
      if (estado === 'libre' && esHoy && h <= horaActual) estado = 'pasado';
      const torneo = estado === 'ocupado' ? bloqueDeTorneo(d, inicio) : undefined;
      if (torneo) estado = 'torneo';
      lista.push({ inicio, fin, estado, precio: precioDeLaHora(d, inicio), punta: esHoraPunta(d, inicio),
        detalle: torneo?.detalle ?? undefined });
    }
    return lista;
  });

  /** Hora de fin según inicio + duración, o null si algún bloque del rango no está libre. */
  readonly finSeleccionado = computed<string | null>(() => {
    const inicio = this.inicioSeleccionado();
    if (!inicio) return null;
    const slots = this.slots();
    const desde = slots.findIndex((s) => s.inicio === inicio);
    const rango = slots.slice(desde, desde + this.duracion());
    if (rango.length < this.duracion() || rango.some((s) => s.estado !== 'libre')) return null;
    return rango[rango.length - 1].fin;
  });

  /** Horas elegidas (inicio + duración), con su precio. */
  readonly rangoSeleccionado = computed<Slot[]>(() => {
    const inicio = this.inicioSeleccionado();
    if (!inicio) return [];
    const slots = this.slots();
    const desde = slots.findIndex((s) => s.inicio === inicio);
    return desde < 0 ? [] : slots.slice(desde, desde + this.duracion());
  });

  /** Total sumando hora por hora (normal o punta). El backend lo vuelve a calcular al guardar. */
  readonly total = computed(() => {
    const rango = this.rangoSeleccionado();
    if (rango.length > 0) return rango.reduce((suma, s) => suma + s.precio, 0);
    return (this.disponibilidad()?.precioHora ?? 0) * this.duracion();
  });

  /** Detalle por tramo cuando el rango mezcla tarifa normal y hora punta: "1 h × S/ 80 + 1 h × S/ 100". */
  readonly detalleTotal = computed(() => {
    const rango = this.rangoSeleccionado();
    if (rango.length === 0 || rango.every((s) => s.punta === rango[0].punta)) return '';
    const normales = rango.filter((s) => !s.punta);
    const puntas = rango.filter((s) => s.punta);
    return `${normales.length} h × S/ ${normales[0].precio} + ${puntas.length} h × S/ ${puntas[0].precio} (hora punta)`;
  });

  protected readonly textoPrecio = textoPrecio;
  readonly hayTorneo = computed(() => this.slots().some((s) => s.estado === 'torneo'));

  /** Hora que llegó en la URL (?hora=20:00) para seleccionarla cuando cargue la grilla. */
  private horaPendiente: string | null = null;

  ngOnInit(): void {
    this.ponerNombreDelCliente();

    // Preselección desde las tarjetas de inicio: /reservar?cancha=1&fecha=2026-12-05&hora=20:00
    const params = this.route.snapshot.queryParamMap;
    const fechaUrl = params.get('fecha');
    if (fechaUrl && /^\d{4}-\d{2}-\d{2}$/.test(fechaUrl) && fechaUrl >= this.hoy) {
      this.busqueda.controls.fecha.setValue(fechaUrl, { emitEvent: false });
    }
    const horaUrl = params.get('hora');
    this.horaPendiente = horaUrl && /^\d{2}:00$/.test(horaUrl) ? horaUrl : null;

    this.canchaService.getCanchas().subscribe({
      next: (lista) => {
        this.canchas.set(lista);
        const desdeUrl = Number(this.route.snapshot.queryParamMap.get('cancha'));
        const inicial = lista.find((c) => c.id === desdeUrl) ?? lista.find((c) => c.estado === 'DISPONIBLE') ?? lista[0];
        if (inicial) {
          this.busqueda.controls.idCancha.setValue(inicial.id);
        }
      },
      error: (err: HttpErrorResponse) =>
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar las canchas.'))
    });

    this.busqueda.valueChanges
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe(() => this.consultar());

    this.cliente.controls.duracion.valueChanges
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe((valor) => this.duracion.set(Number(valor)));
  }

  consultar(): void {
    const { idCancha, fecha } = this.busqueda.getRawValue();
    if (!idCancha || !fecha) return;

    this.cargando.set(true);
    this.errorMessage.set('');
    this.inicioSeleccionado.set(null);
    this.reservaService.disponibilidad(Number(idCancha), fecha).subscribe({
      next: (d) => {
        this.disponibilidad.set(d);
        this.cargando.set(false);
        if (this.horaPendiente) {
          const slot = this.slots().find((s) => s.inicio === this.horaPendiente && s.estado === 'libre');
          this.horaPendiente = null;
          if (slot) {
            this.seleccionar(slot);
          }
        }
      },
      error: (err: HttpErrorResponse) => {
        this.disponibilidad.set(null);
        this.errorMessage.set(mensajeDeError(err, 'No fue posible consultar la disponibilidad.'));
        this.cargando.set(false);
      }
    });
  }

  /** Pago con Yape aprobado justo después de reservar. */
  alPagar(pagada: Reserva): void {
    this.reservaCreada.set(pagada);
    this.pagoAbierto.set(false);
  }

  seleccionar(slot: Slot): void {
    if (slot.estado !== 'libre') return;
    this.reservaCreada.set(null);
    this.pagoAbierto.set(false);
    this.comprobanteAbierto.set(false);
    this.errorMessage.set('');
    this.inicioSeleccionado.set(slot.inicio);
  }

  /** true si el slot está dentro del rango elegido (para pintarlo). */
  enSeleccion(slot: Slot): boolean {
    const inicio = this.inicioSeleccionado();
    const fin = this.finSeleccionado() ?? (inicio ? this.sumarHoras(inicio, 1) : null);
    return !!inicio && !!fin && slot.inicio >= inicio && slot.fin <= fin;
  }

  reservar(): void {
    const inicio = this.inicioSeleccionado();
    const fin = this.finSeleccionado();
    if (this.cliente.invalid || !inicio || !fin) {
      this.cliente.markAllAsTouched();
      return;
    }

    const { idCancha, fecha } = this.busqueda.getRawValue();
    const datos = this.cliente.getRawValue();
    const telefono = datos.clienteTelefono.trim() || null;
    const esCliente = this.auth.esCliente();

    let peticion: Observable<Reserva>;
    if (esCliente) {
      // El nombre y el estado los pone el backend a partir de la cuenta de Google
      const pedido: ReservaClienteRequest = {
        idCancha: Number(idCancha),
        clienteTelefono: telefono,
        fechaReserva: fecha,
        horaInicio: inicio,
        horaFin: fin
      };
      peticion = this.misReservasService.crear(pedido);
    } else {
      const solicitud: ReservaRequest = {
        idCancha: Number(idCancha),
        clienteNombre: datos.clienteNombre.trim(),
        clienteTelefono: telefono,
        fechaReserva: fecha,
        horaInicio: inicio,
        horaFin: fin,
        estadoReserva: 'CONFIRMADA'
      };
      peticion = this.reservaService.crear(solicitud);
    }

    this.guardando.set(true);
    this.errorMessage.set('');
    peticion.subscribe({
      next: (reserva) => {
        this.guardando.set(false);
        this.reservaCreada.set(reserva);
        this.pagoAbierto.set(esCliente);
        const detalle = `${reserva.canchaNombre}, ${reserva.fechaReserva} ${hhmm(reserva.horaInicio)}–${hhmm(reserva.horaFin)} · S/ ${reserva.totalPago}`;
        if (esCliente) {
          this.toast.exito(`Reserva #${reserva.id} registrada`, `${detalle}. Págala ahora con Yape o en el recinto.`);
        } else {
          this.toast.exito(`Reserva #${reserva.id} confirmada`, detalle);
        }
        this.cliente.reset({ clienteNombre: '', clienteTelefono: '', duracion: 1 });
        this.ponerNombreDelCliente();
        this.consultar(); // refresca la grilla: el horario ya aparece ocupado
      },
      error: (err: HttpErrorResponse) => {
        this.guardando.set(false);
        // 409: alguien reservó ese horario antes (doble reserva evitada por el backend).
        if (err.status === 409) {
          this.consultar(); // la grilla se actualiza y muestra el horario ocupado
          this.toast.error('Horario no disponible', mensajeDeError(err, 'Ese horario ya fue reservado.'));
        } else if (err.status !== 0) {
          this.toast.error('No se pudo registrar la reserva', mensajeDeError(err, 'Intenta nuevamente.'));
        }
      }
    });
  }

  /** El cliente con Google no escribe su nombre: se usa el de su cuenta (y el backend lo vuelve a poner). */
  private ponerNombreDelCliente(): void {
    const usuario = this.auth.usuario();
    if (this.auth.esCliente() && usuario) {
      this.cliente.controls.clienteNombre.setValue(usuario.nombre.slice(0, 100));
    }
  }

  invalido(campo: 'clienteNombre' | 'clienteTelefono'): boolean {
    const control = this.cliente.controls[campo];
    return control.invalid && control.touched;
  }

  protected readonly hhmm = hhmm;

  private sumarHoras(hora: string, horas: number): string {
    return `${String(Number(hora.slice(0, 2)) + horas).padStart(2, '0')}:00`;
  }
}