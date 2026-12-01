import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { API_URL } from '../api.config';
import { Reserva, ReservaClienteRequest } from '../models/reserva';
import { PagoResponse } from '../models/pago';

/**
 * Reservas del cliente que entró con Google. El backend lo identifica por su token:
 * nunca se envía el correo ni el nombre desde aquí.
 */
@Injectable({
  providedIn: 'root'
})
export class MisReservasService {
  private readonly http = inject(HttpClient);
  private readonly apiUrl = `${API_URL}/mis-reservas`;

  /** GET /api/mis-reservas → solo las reservas de la sesión (más recientes primero). */
  listar(): Observable<Reserva[]> {
    return this.http.get<Reserva[]>(this.apiUrl);
  }

  /** POST /api/mis-reservas → 201 con la reserva PENDIENTE. 409 si el horario ya está ocupado. */
  crear(reserva: ReservaClienteRequest): Observable<Reserva> {
    return this.http.post<Reserva>(this.apiUrl, reserva);
  }

  /** PATCH /api/mis-reservas/{id}/cancelar → 409 si ya empezó o ya estaba cancelada. */
  cancelar(id: number): Observable<Reserva> {
    return this.http.patch<Reserva>(`${this.apiUrl}/${id}/cancelar`, {});
  }

  /**
   * POST /api/mis-reservas/{id}/pagar-yape con el token de Yape (no el celular ni el OTP).
   * Responde 200 aunque el pago sea rechazado: revisar `aprobado`. 409 si ya estaba pagada o ya empezó.
   */
  pagarConYape(id: number, token: string): Observable<PagoResponse> {
    return this.http.post<PagoResponse>(`${this.apiUrl}/${id}/pagar-yape`, { token });
  }
}