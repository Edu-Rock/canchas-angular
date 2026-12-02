import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ComprobanteService } from './comprobante.service';

describe('ComprobanteService', () => {
  let service: ComprobanteService;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api';

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [provideHttpClient(), provideHttpClientTesting()] });
    service = TestBed.inject(ComprobanteService);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => httpMock.verify());

  it('el cliente pide el comprobante de su reserva', () => {
    service.deMiReserva(7).subscribe();
    const req = httpMock.expectOne(`${API}/mis-reservas/7/comprobante`);
    expect(req.request.method).toBe('GET');
    req.flush({});
  });

  it('el administrador pide el comprobante de cualquier reserva', () => {
    service.deReserva(9).subscribe();
    const req = httpMock.expectOne(`${API}/reservas/9/comprobante`);
    expect(req.request.method).toBe('GET');
    req.flush({});
  });
});