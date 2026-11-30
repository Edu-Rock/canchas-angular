import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable } from 'rxjs';
import { API_URL } from '../api.config';
import { Reporte } from '../models/reporte';

/** Reportes de gestión. Requieren JWT (el interceptor agrega el token). */
@Injectable({
  providedIn: 'root'
})
export class ReporteService {
  private readonly http = inject(HttpClient);
  private readonly apiUrl = `${API_URL}/reportes`;

  /** GET /api/reportes/resumen?desde=yyyy-MM-dd&hasta=yyyy-MM-dd */
  resumen(desde: string, hasta: string): Observable<Reporte> {
    return this.http.get<Reporte>(`${this.apiUrl}/resumen`, { params: this.rango(desde, hasta) });
  }

  /** GET /api/reportes/reservas.csv → archivo (se descarga como Blob porque lleva el token). */
  csv(desde: string, hasta: string): Observable<Blob> {
    return this.http.get(`${this.apiUrl}/reservas.csv`, { params: this.rango(desde, hasta), responseType: 'blob' });
  }

  private rango(desde: string, hasta: string): HttpParams {
    return new HttpParams().set('desde', desde).set('hasta', hasta);
  }
}