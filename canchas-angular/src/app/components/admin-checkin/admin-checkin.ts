import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { AsistenciaService } from '../../services/asistencia.service';
import { ToastService } from '../../services/toast.service';
import { Reserva, hhmm, hoyISO } from '../../models/reserva';
import { Inasistencias } from '../../models/asistencia';
import { mensajeDeError } from '../../models/api-error';

/**
 * Check-in en el recinto (solo ADMIN):
 * 1. Se escribe el código (CG-7KX9M2) o se llega escaneando el QR del recibo (?codigo=... en la URL).
 * 2. Se ve la reserva y se registra la llegada. El backend responde 409 si está pendiente de pago,
 *    cancelada, es de otro día o ya tenía check-in.
 * Abajo, el reporte de inasistencias del período (por defecto, los últimos 30 días).
 */
@Component({
  selector: 'app-admin-checkin',
  standalone: true,
  imports: [RouterLink],
  templateUrl: './admin-checkin.html',
  styleUrl: './admin-checkin.css'
})
export class AdminCheckin implements OnInit {
  private readonly servicio = inject(AsistenciaService);
  private readonly toast = inject(ToastService);
  private readonly ruta = inject(ActivatedRoute);

  readonly codigo = signal('');
  readonly reserva = signal<Reserva | null>(null);
  readonly buscando = signal(false);
  readonly registrando = signal(false);
  readonly errorMessage = signal('');

  readonly desde = signal(haceDias(30));
  readonly hasta = signal(hoyISO());
  readonly reporte = signal<Inasistencias | null>(null);
  readonly errorReporte = signal('');

  protected readonly hhmm = hhmm;

  ngOnInit(): void {
    const delQr = this.ruta.snapshot.queryParamMap.get('codigo');
    if (delQr) {
      this.codigo.set(delQr);
      this.buscar();
    }
    this.cargarReporte();
  }

  escribir(evento: Event): void {
    this.codigo.set((evento.target as HTMLInputElement).value);
    this.errorMessage.set('');
  }

  buscar(): void {
    const codigo = this.codigo().trim();
    if (!codigo) {
      this.errorMessage.set('Escribe el código de la reserva (ej. CG-7KX9M2).');
      return;
    }
    this.buscando.set(true);
    this.errorMessage.set('');
    this.reserva.set(null);
    this.servicio.buscar(codigo).subscribe({
      next: (r) => {
        this.reserva.set(r);
        this.buscando.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No se encontró la reserva.'));
        this.buscando.set(false);
      }
    });
  }

  registrar(): void {
    const actual = this.reserva();
    if (!actual?.codigo) return;
    this.registrando.set(true);
    this.errorMessage.set('');
    this.servicio.registrar(actual.codigo).subscribe({
      next: (r) => {
        this.reserva.set(r);
        this.registrando.set(false);
        this.toast.exito(`Asistencia registrada · ${r.codigo}`, `${r.clienteNombre} · ${r.canchaNombre} ${hhmm(r.horaInicio)}–${hhmm(r.horaFin)}`);
        this.cargarReporte();
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No se pudo registrar la asistencia.'));
        this.registrando.set(false);
      }
    });
  }

  cambiarFecha(campo: 'desde' | 'hasta', evento: Event): void {
    const valor = (evento.target as HTMLInputElement).value;
    if (!valor) return;
    (campo === 'desde' ? this.desde : this.hasta).set(valor);
    this.cargarReporte();
  }

  cargarReporte(): void {
    this.errorReporte.set('');
    this.servicio.inasistencias(this.desde(), this.hasta()).subscribe({
      next: (r) => this.reporte.set(r),
      error: (err: HttpErrorResponse) =>
        this.errorReporte.set(mensajeDeError(err, 'No se pudo cargar el reporte de inasistencias.'))
    });
  }

  /** "2026-12-05" → "05/12/2026" */
  fecha(iso: string): string {
    const [a, m, d] = iso.substring(0, 10).split('-');
    return `${d}/${m}/${a}`;
  }
}

/** Fecha local de hace N días, "yyyy-MM-dd". */
function haceDias(dias: number): string {
  const d = new Date();
  d.setDate(d.getDate() - dias);
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
}
