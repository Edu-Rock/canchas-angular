import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable, map } from 'rxjs';
import { CambioEstadoCancha, Cancha, CanchaRequest, DisponibilidadDia, EstadoCancha } from '../models/cancha';
import { PageResponse } from '../models/page-response';
import { API_URL } from '../api.config';

@Injectable({
  providedIn: 'root'
})
export class CanchaService {
  private readonly http = inject(HttpClient);
  private readonly apiUrl = `${API_URL}/canchas`;

  /**
   * GET /api/canchas?page=0&size=20 → página completa (contenido + datos de paginación). Público.
   * Spring usa page (empieza en 0) y size (máximo 100).
   */
  listar(page = 0, size = 20): Observable<PageResponse<Cancha>> {
    const params = new HttpParams().set('page', page).set('size', size);
    return this.http.get<PageResponse<Cancha>>(this.apiUrl, { params });
  }

  /** Atajo para el listado actual: devuelve solo el arreglo de canchas. */
  getCanchas(): Observable<Cancha[]> {
    return this.listar(0, 100).pipe(map((respuesta) => respuesta.contenido));
  }

  /** GET /api/canchas/disponibilidad?fecha=yyyy-MM-dd → resumen del día de todas las canchas. Público. */
  disponibilidadDia(fecha: string): Observable<DisponibilidadDia[]> {
    return this.http.get<DisponibilidadDia[]>(`${this.apiUrl}/disponibilidad`, { params: new HttpParams().set('fecha', fecha) });
  }

  /** GET /api/canchas/{id}. Público. */
  obtener(id: number): Observable<Cancha> {
    return this.http.get<Cancha>(`${this.apiUrl}/${id}`);
  }

  /** POST /api/canchas → 201 con la cancha creada. Requiere JWT. */
  crear(cancha: CanchaRequest): Observable<Cancha> {
    return this.http.post<Cancha>(this.apiUrl, cancha);
  }

  /** PUT /api/canchas/{id} → 200 con la cancha actualizada. Requiere JWT. */
  actualizar(id: number, cancha: CanchaRequest): Observable<Cancha> {
    return this.http.put<Cancha>(`${this.apiUrl}/${id}`, cancha);
  }

  /** PATCH /api/canchas/{id}/estado → cambia solo el estado. Requiere JWT. */
  cambiarEstado(id: number, estado: EstadoCancha): Observable<CambioEstadoCancha> {
    return this.http.patch<CambioEstadoCancha>(`${this.apiUrl}/${id}/estado`, { estado });
  }

  /** DELETE /api/canchas/{id} → 204. Requiere JWT. */
  eliminar(id: number): Observable<void> {
    return this.http.delete<void>(`${this.apiUrl}/${id}`);
  }
}