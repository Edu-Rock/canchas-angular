import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable, map } from 'rxjs';
import { Cancha } from '../models/cancha';

interface PageResponse<T> {
  content: T[];
}

@Injectable({
  providedIn: 'root'
})
export class CanchaService {
  private readonly http = inject(HttpClient);
  // Ajusta si en tu CanchaController es /api/canchas o /api/v1/canchas
  private readonly apiUrl = 'http://localhost:8080/api/canchas';

  getCanchas(): Observable<Cancha[]> {
    return this.http
      .get<PageResponse<Cancha>>(this.apiUrl)
      .pipe(map((response) => response.content));
  }
}
