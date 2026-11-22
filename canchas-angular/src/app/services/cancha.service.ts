import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable, map } from 'rxjs';
import { Cancha, PageResponse } from '../models/cancha';

@Injectable({
  providedIn: 'root'
})
export class CanchaService {
  private readonly http = inject(HttpClient);

  // Verifica en tu CanchaController.java si la ruta es /api/canchas o /api/v1/canchas
  private readonly apiUrl = 'http://localhost:8080/api/canchas';

  getCanchas(): Observable<Cancha[]> {
    return this.http.get<Cancha[] | PageResponse<Cancha>>(this.apiUrl).pipe(
      map((response) => (Array.isArray(response) ? response : response.content ?? []))
    );
  }
}
