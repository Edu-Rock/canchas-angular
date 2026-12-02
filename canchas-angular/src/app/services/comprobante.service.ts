import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { API_URL } from '../api.config';
import { Comprobante } from '../models/comprobante';

/** Comprobantes de pago (recibos) de reservas ya pagadas con Yape o en efectivo. */
@Injectable({
  providedIn: 'root'
})
export class ComprobanteService {
  private readonly http = inject(HttpClient);

  /** GET /api/mis-reservas/{id}/comprobante → solo reservas propias del cliente. 404 si aún no está pagada. */
  deMiReserva(idReserva: number): Observable<Comprobante> {
    return this.http.get<Comprobante>(`${API_URL}/mis-reservas/${idReserva}/comprobante`);
  }

  /** GET /api/reservas/{id}/comprobante → cualquier reserva (solo ADMIN). 404 si aún no está pagada. */
  deReserva(idReserva: number): Observable<Comprobante> {
    return this.http.get<Comprobante>(`${API_URL}/reservas/${idReserva}/comprobante`);
  }
}