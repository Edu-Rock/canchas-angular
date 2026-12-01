import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { InscripcionService } from './inscripcion.service';

describe('InscripcionService', () => {
  let service: InscripcionService;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api';

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [provideHttpClient(), provideHttpClientTesting()] });
    service = TestBed.inject(InscripcionService);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => httpMock.verify());

  it('solicitudes filtra por campeonato y estado', () => {
    service.solicitudes(3, 'PENDIENTE').subscribe();
    const req = httpMock.expectOne((r) => r.url === `${API}/solicitudes-inscripcion`);
    expect(req.request.params.get('idCampeonato')).toBe('3');
    expect(req.request.params.get('estado')).toBe('PENDIENTE');
    req.flush([]);
  });

  it('rechazar envía el motivo', () => {
    service.rechazar(8, 'Faltan jugadores').subscribe();
    const req = httpMock.expectOne(`${API}/solicitudes-inscripcion/8/rechazar`);
    expect(req.request.method).toBe('PATCH');
    expect(req.request.body).toEqual({ motivo: 'Faltan jugadores' });
    req.flush({});
  });
});