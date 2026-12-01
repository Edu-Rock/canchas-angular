import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable } from 'rxjs';
import { API_URL } from '../api.config';
import { PageResponse } from '../models/page-response';
import { Comunicado, ComunicadoRequest } from '../models/comunicado';

@Injectable({
  providedIn: 'root'
})
export class ComunicadoService {
  private readonly http = inject(HttpClient);
  private readonly apiUrl = `${API_URL}/comunicados`;

  /** GET /api/comunicados → vigentes, fijados primero. Público. */
  vigentes(): Observable<Comunicado[]> {
    return this.http.get<Comunicado[]>(this.apiUrl);
  }

  /** GET /api/comunicados/todos → incluye vencidos y automáticos. Solo ADMIN. */
  todos(page = 0, size = 100): Observable<PageResponse<Comunicado>> {
    const params = new HttpParams().set('page', page).set('size', size);
    return this.http.get<PageResponse<Comunicado>>(`${this.apiUrl}/todos`, { params });
  }

  crear(comunicado: ComunicadoRequest): Observable<Comunicado> {
    return this.http.post<Comunicado>(this.apiUrl, comunicado);
  }

  actualizar(id: number, comunicado: ComunicadoRequest): Observable<Comunicado> {
    return this.http.put<Comunicado>(`${this.apiUrl}/${id}`, comunicado);
  }

  /** PATCH /api/comunicados/{id}/fijado → solo cambia si va fijado arriba. */
  fijar(id: number, fijado: boolean): Observable<Comunicado> {
    return this.http.patch<Comunicado>(`${this.apiUrl}/${id}/fijado`, { fijado });
  }

  eliminar(id: number): Observable<void> {
    return this.http.delete<void>(`${this.apiUrl}/${id}`);
  }
}