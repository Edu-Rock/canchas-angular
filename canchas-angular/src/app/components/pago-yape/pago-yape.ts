import { Component, inject, input, output, signal } from '@angular/core';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { HttpErrorResponse } from '@angular/common/http';
import { YapeService } from '../../services/yape.service';
import { MisReservasService } from '../../services/mis-reservas.service';
import { ToastService } from '../../services/toast.service';
import { Reserva, hhmm } from '../../models/reserva';
import { mensajeDeError } from '../../models/api-error';
import { MP_MODO_PRUEBA } from '../../mercadopago.config';

/**
 * Formulario "Pagar con Yape" de una reserva PENDIENTE del cliente.
 * 1) Celular + código de aprobación (OTP de la app Yape) → token con el SDK de Mercado Pago.
 * 2) POST /api/mis-reservas/{id}/pagar-yape con el token → el backend cobra el monto de la reserva.
 */
@Component({
  selector: 'app-pago-yape',
  standalone: true,
  imports: [ReactiveFormsModule],
  templateUrl: './pago-yape.html',
  styleUrl: './pago-yape.css'
})
export class PagoYape {
  private readonly fb = inject(FormBuilder);
  private readonly yape = inject(YapeService);
  private readonly misReservas = inject(MisReservasService);
  private readonly toast = inject(ToastService);

  readonly reserva = input.required<Reserva>();
  /** Se emite con la reserva CONFIRMADA cuando el pago es aprobado. */
  readonly pagada = output<Reserva>();
  readonly cerrar = output<void>();

  readonly modoPrueba = MP_MODO_PRUEBA;
  readonly procesando = signal(false);
  readonly paso = signal<'' | 'token' | 'cobro'>('');
  readonly rechazo = signal('');

  readonly form = this.fb.nonNullable.group({
    celular: ['', [Validators.required, Validators.pattern(/^9\d{8}$|^1{8}\d$/)]],
    otp: ['', [Validators.required, Validators.pattern(/^\d{6}$/)]]
  });

  protected readonly hhmm = hhmm;

  async pagar(): Promise<void> {
    if (this.form.invalid || this.procesando()) {
      this.form.markAllAsTouched();
      return;
    }
    const { celular, otp } = this.form.getRawValue();
    this.procesando.set(true);
    this.rechazo.set('');

    let token: string;
    try {
      this.paso.set('token');
      token = await this.yape.crearToken(celular, otp);
    } catch {
      this.terminar('No se pudo validar tu Yape. Revisa el celular y genera un código de aprobación nuevo.');
      return;
    }

    this.paso.set('cobro');
    this.misReservas.pagarConYape(this.reserva().id, token).subscribe({
      next: (respuesta) => {
        if (respuesta.aprobado) {
          this.procesando.set(false);
          this.paso.set('');
          this.toast.exito(`Reserva #${respuesta.reserva.id} pagada con Yape`, respuesta.mensaje);
          this.pagada.emit(respuesta.reserva);
        } else {
          // El OTP es de un solo uso: para reintentar hay que generar otro en la app
          this.form.controls.otp.reset('');
          this.terminar(respuesta.mensaje);
        }
      },
      error: (err: HttpErrorResponse) => this.terminar(mensajeDeError(err, 'No se pudo procesar el pago.'))
    });
  }

  invalido(campo: 'celular' | 'otp'): boolean {
    const control = this.form.controls[campo];
    return control.invalid && control.touched;
  }

  private terminar(mensaje: string): void {
    this.procesando.set(false);
    this.paso.set('');
    this.rechazo.set(mensaje);
  }
}