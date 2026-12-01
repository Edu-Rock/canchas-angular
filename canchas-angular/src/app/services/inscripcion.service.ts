import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable } from 'rxjs';
import { API_URL } from '../api.config';
import { EstadoSolicitud, InscripcionRequest, SolicitudInscripcion } from '../models/inscripcion';

/** Inscripción en línea de equipos: lado del cliente (/mis-inscripciones) y del administrador (/solicitudes-inscripcion). */
@Injectable({
  providedIn: 'root'
})
export class InscripcionService {
  private readonly http = inject(HttpClient);

  // ---------- Cliente con Google ----------

  /** POST /api/mis-inscripciones → APROBADA (modo directo) o PENDIENTE (con aprobación). */
  inscribir(solicitud: InscripcionRequest): Observable<SolicitudInscripcion> {
    return this.http.post<SolicitudInscripcion>(`${API_URL}/mis-inscripciones`, solicitud);
  }

  misInscripciones(): Observable<SolicitudInscripcion[]> {
    return this.http.get<SolicitudInscripcion[]>(`${API_URL}/mis-inscripciones`);
  }

  retirar(id: number): Observable<SolicitudInscripcion> {
    return this.http.patch<SolicitudInscripcion>(`${API_URL}/mis-inscripciones/${id}/retirar`, {});
  }

  // ---------- Administrador ----------

  solicitudes(idCampeonato: number, estado?: EstadoSolicitud): Observable<SolicitudInscripcion[]> {
    let params = new HttpParams().set('idCampeonato', idCampeonato);
    if (estado) params = params.set('estado', estado);
    return this.http.get<SolicitudInscripcion[]>(`${API_URL}/solicitudes-inscripcion`, { params });
  }

  aprobar(id: number): Observable<SolicitudInscripcion> {
    return this.http.patch<SolicitudInscripcion>(`${API_URL}/solicitudes-inscripcion/${id}/aprobar`, {});
  }

  rechazar(id: number, motivo: string | null): Observable<SolicitudInscripcion> {
    return this.http.patch<SolicitudInscripcion>(`${API_URL}/solicitudes-inscripcion/${id}/rechazar`, { motivo });
  }
}