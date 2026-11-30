import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ReporteService } from './reporte.service';

describe('ReporteService', () => {
  let service: ReporteService;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/reportes';

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [provideHttpClient(), provideHttpClientTesting()] });
    service = TestBed.inject(ReporteService);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => httpMock.verify());

  it('pide el resumen con el rango de fechas', () => {
    service.resumen('2026-11-01', '2026-11-30').subscribe();
    const req = httpMock.expectOne((r) => r.url === `${url}/resumen`);
    expect(req.request.params.get('desde')).toBe('2026-11-01');
    expect(req.request.params.get('hasta')).toBe('2026-11-30');
    req.flush({});
  });

  it('descarga el CSV como Blob', () => {
    service.csv('2026-11-01', '2026-11-30').subscribe();
    const req = httpMock.expectOne((r) => r.url === `${url}/reservas.csv`);
    expect(req.request.responseType).toBe('blob');
    req.flush(new Blob(['id;fecha']));
  });
});