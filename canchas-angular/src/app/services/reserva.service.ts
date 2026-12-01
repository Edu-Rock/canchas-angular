import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable } from 'rxjs';
import { API_URL } from '../api.config';
import { PageResponse } from '../models/page-response';
import { Disponibilidad, EstadoReserva, Reserva, ReservaRequest } from '../models/reserva';

@Injectable({
  providedIn: 'root'
})
export class ReservaService {
  private readonly http = inject(HttpClient);
  private readonly apiUrl = `${API_URL}/reservas`;

  /** GET /api/reservas/disponibilidad?idCancha=&fecha= → horarios ocupados y libres. Público. */
  disponibilidad(idCancha: number, fecha: string): Observable<Disponibilidad> {
    const params = new HttpParams().set('idCancha', idCancha).set('fecha', fecha);
    return this.http.get<Disponibilidad>(`${this.apiUrl}/disponibilidad`, { params });
  }

  /** GET /api/reservas (más recientes primero). Requiere JWT: tiene datos de clientes. */
  listar(page = 0, size = 100): Observable<PageResponse<Reserva>> {
    const params = new HttpParams()
      .set('page', page)
      .set('size', size)
      .append('sort', 'fechaReserva,desc')
      .append('sort', 'horaInicio,desc');
    return this.http.get<PageResponse<Reserva>>(this.apiUrl, { params });
  }

  /** POST /api/reservas → 201. 409 si el horario ya está ocupado. Requiere JWT. */
  crear(reserva: ReservaRequest): Observable<Reserva> {
    return this.http.post<Reserva>(this.apiUrl, reserva);
  }

  /** PUT /api/reservas/{id}. Requiere JWT. */
  actualizar(id: number, reserva: ReservaRequest): Observable<Reserva> {
    return this.http.put<Reserva>(`${this.apiUrl}/${id}`, reserva);
  }

  /** PATCH /api/reservas/{id}/estado → cancelar o reactivar (reactivar puede dar 409). Requiere JWT. */
  cambiarEstado(id: number, estado: EstadoReserva): Observable<Reserva> {
    return this.http.patch<Reserva>(`${this.apiUrl}/${id}/estado`, { estado });
  }

  /** POST /api/reservas/{id}/pago-efectivo → la reserva queda CONFIRMADA con metodoPago EFECTIVO. Solo ADMIN. */
  registrarPagoEfectivo(id: number): Observable<Reserva> {
    return this.http.post<Reserva>(`${this.apiUrl}/${id}/pago-efectivo`, {});
  }

  /** DELETE /api/reservas/{id} → 204. Requiere JWT. */
  eliminar(id: number): Observable<void> {
    return this.http.delete<void>(`${this.apiUrl}/${id}`);
  }
}