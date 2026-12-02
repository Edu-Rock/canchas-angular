import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { AsistenciaService } from './asistencia.service';
import { urlCheckIn } from '../models/asistencia';

describe('AsistenciaService', () => {
  let service: AsistenciaService;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api';

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [provideHttpClient(), provideHttpClientTesting()] });
    service = TestBed.inject(AsistenciaService);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => httpMock.verify());

  it('busca y registra la llegada con el código en la URL', () => {
    service.buscar(' CG-7KX9M2 ').subscribe();
    expect(httpMock.expectOne(`${API}/check-in/CG-7KX9M2`).request.method).toBe('GET');

    service.registrar('CG-7KX9M2').subscribe();
    expect(httpMock.expectOne(`${API}/check-in/CG-7KX9M2`).request.method).toBe('POST');
  });

  it('pide el reporte de inasistencias con el rango de fechas', () => {
    service.inasistencias('2026-11-01', '2026-11-30').subscribe();
    const req = httpMock.expectOne((r) => r.url === `${API}/reportes/inasistencias`);
    expect(req.request.params.get('desde')).toBe('2026-11-01');
    expect(req.request.params.get('hasta')).toBe('2026-11-30');
  });

  it('el QR lleva a la página de check-in con el código', () => {
    expect(urlCheckIn('https://canchas.onrender.com', 'CG-7KX9M2'))
      .toBe('https://canchas.onrender.com/admin/check-in?codigo=CG-7KX9M2');
  });
});
