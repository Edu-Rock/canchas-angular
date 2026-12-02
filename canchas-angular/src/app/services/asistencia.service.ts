import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable } from 'rxjs';
import { API_URL } from '../api.config';
import { Reserva } from '../models/reserva';
import { Inasistencias } from '../models/asistencia';

/** Check-in en el recinto con el código de la reserva y reporte de inasistencias (solo ADMIN). */
@Injectable({
  providedIn: 'root'
})
export class AsistenciaService {
  private readonly http = inject(HttpClient);

  /** GET /api/check-in/{codigo} → la reserva de ese código (404 si no existe). */
  buscar(codigo: string): Observable<Reserva> {
    return this.http.get<Reserva>(`${API_URL}/check-in/${encodeURIComponent(codigo.trim())}`);
  }

  /** POST /api/check-in/{codigo} → registra la llegada. 409 si está pendiente de pago, cancelada, es de otro día o ya llegó. */
  registrar(codigo: string): Observable<Reserva> {
    return this.http.post<Reserva>(`${API_URL}/check-in/${encodeURIComponent(codigo.trim())}`, {});
  }

  /** GET /api/reportes/inasistencias?desde=&hasta= */
  inasistencias(desde: string, hasta: string): Observable<Inasistencias> {
    const params = new HttpParams().set('desde', desde).set('hasta', hasta);
    return this.http.get<Inasistencias>(`${API_URL}/reportes/inasistencias`, { params });
  }
}
