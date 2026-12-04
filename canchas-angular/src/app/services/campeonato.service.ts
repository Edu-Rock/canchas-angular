import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable } from 'rxjs';
import { API_URL } from '../api.config';
import { PageResponse } from '../models/page-response';
import {
  Campeonato,
  CampeonatoRequest,
  Equipo,
  EquipoRequest,
  Goleador,
  JugadorRequest,
  Partido,
  PosicionesGrupo,
  ProgramacionRequest,
  ResultadoRequest
} from '../models/campeonato';

/**
 * Campeonatos y torneo. Los GET son públicos; POST/PUT/DELETE requieren JWT
 * (el interceptor agrega el token).
 */
@Injectable({
  providedIn: 'root'
})
export class CampeonatoService {
  private readonly http = inject(HttpClient);
  private readonly apiUrl = `${API_URL}/campeonatos`;

  // ---------- Campeonatos ----------

  /** GET /api/campeonatos (los más recientes primero). */
  listar(page = 0, size = 100): Observable<PageResponse<Campeonato>> {
    const params = new HttpParams().set('page', page).set('size', size).set('sort', 'fechaInicio,desc');
    return this.http.get<PageResponse<Campeonato>>(this.apiUrl, { params });
  }

  obtener(id: number): Observable<Campeonato> {
    return this.http.get<Campeonato>(`${this.apiUrl}/${id}`);
  }

  crear(campeonato: CampeonatoRequest): Observable<Campeonato> {
    return this.http.post<Campeonato>(this.apiUrl, campeonato);
  }

  actualizar(id: number, campeonato: CampeonatoRequest): Observable<Campeonato> {
    return this.http.put<Campeonato>(`${this.apiUrl}/${id}`, campeonato);
  }

  /** Borra también equipos, jugadores, partidos y goles. */
  eliminar(id: number): Observable<void> {
    return this.http.delete<void>(`${this.apiUrl}/${id}`);
  }

  // ---------- Equipos ----------

  equipos(idCampeonato: number): Observable<Equipo[]> {
    return this.http.get<Equipo[]>(`${this.apiUrl}/${idCampeonato}/equipos`);
  }

  inscribirEquipo(idCampeonato: number, equipo: EquipoRequest): Observable<Equipo> {
    return this.http.post<Equipo>(`${this.apiUrl}/${idCampeonato}/equipos`, equipo);
  }

  actualizarEquipo(idEquipo: number, equipo: EquipoRequest): Observable<Equipo> {
    return this.http.put<Equipo>(`${API_URL}/equipos/${idEquipo}`, equipo);
  }

  eliminarEquipo(idEquipo: number): Observable<void> {
    return this.http.delete<void>(`${API_URL}/equipos/${idEquipo}`);
  }

  agregarJugador(idEquipo: number, jugador: JugadorRequest): Observable<Equipo> {
    return this.http.post<Equipo>(`${API_URL}/equipos/${idEquipo}/jugadores`, jugador);
  }

  // ---------- Fixture, llaves y resultados ----------

  /** Sortea grupos y crea los partidos. 409 si la cantidad de equipos no es 8/10/12/14/16. */
  generarFixture(idCampeonato: number): Observable<Partido[]> {
    return this.http.post<Partido[]>(`${this.apiUrl}/${idCampeonato}/fixture`, null);
  }

  /** Crea cuartos o semifinal con los 2 primeros de cada grupo. 409 si faltan partidos. */
  generarLlaves(idCampeonato: number): Observable<Partido[]> {
    return this.http.post<Partido[]>(`${this.apiUrl}/${idCampeonato}/llaves`, null);
  }

  partidos(idCampeonato: number): Observable<Partido[]> {
    return this.http.get<Partido[]>(`${this.apiUrl}/${idCampeonato}/partidos`);
  }

  registrarResultado(idPartido: number, resultado: ResultadoRequest): Observable<Partido> {
    return this.http.put<Partido>(`${API_URL}/partidos/${idPartido}/resultado`, resultado);
  }

  /** PUT /api/partidos/{id}/programacion → cancha y horario; el bloque queda "ocupado por torneo". 409 si se cruza. */
  programar(idPartido: number, programacion: ProgramacionRequest): Observable<Partido> {
    return this.http.put<Partido>(`${API_URL}/partidos/${idPartido}/programacion`, programacion);
  }

  /** DELETE /api/partidos/{id}/programacion → el horario vuelve a quedar libre. */
  quitarProgramacion(idPartido: number): Observable<Partido> {
    return this.http.delete<Partido>(`${API_URL}/partidos/${idPartido}/programacion`);
  }

  // ---------- Tablas ----------

  posiciones(idCampeonato: number): Observable<PosicionesGrupo[]> {
    return this.http.get<PosicionesGrupo[]>(`${this.apiUrl}/${idCampeonato}/posiciones`);
  }

  goleadores(idCampeonato: number): Observable<Goleador[]> {
    return this.http.get<Goleador[]>(`${this.apiUrl}/${idCampeonato}/goleadores`);
  }
}
