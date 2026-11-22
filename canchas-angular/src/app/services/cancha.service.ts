import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable, map } from 'rxjs';
import { Cancha } from '../models/cancha';

@Injectable({
  providedIn: 'root'
})
export class CanchaService {
  private readonly http = inject(HttpClient);

  // Verifica en tu CanchaController.java si la ruta es /api/canchas o /api/v1/canchas
  private readonly apiUrl = 'http://localhost:8080/api/canchas';

  getCanchas(): Observable<Cancha[]> {
    return this.http.get<any>(this.apiUrl).pipe(
      map((response) => {
        if (Array.isArray(response)) return response;
        if (Array.isArray(response?.content)) return response.content;
        if (Array.isArray(response?.items)) return response.items;
        if (Array.isArray(response?.data)) return response.data;
        const lista = Object.values(response ?? {}).find((v) => Array.isArray(v));
        return (lista as Cancha[]) ?? [];
      })
    );
  }
}