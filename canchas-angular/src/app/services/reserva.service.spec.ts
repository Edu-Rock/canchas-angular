import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ReservaService } from './reserva.service';

describe('ReservaService', () => {
  let service: ReservaService;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/reservas';

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [provideHttpClient(), provideHttpClientTesting()] });
    service = TestBed.inject(ReservaService);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => httpMock.verify());

  it('disponibilidad envía idCancha y fecha como parámetros', () => {
    service.disponibilidad(3, '2026-12-05').subscribe();
    const req = httpMock.expectOne((r) => r.url === `${url}/disponibilidad`);
    expect(req.request.params.get('idCancha')).toBe('3');
    expect(req.request.params.get('fecha')).toBe('2026-12-05');
    req.flush({});
  });

  it('listar ordena por fecha descendente', () => {
    service.listar().subscribe();
    const req = httpMock.expectOne((r) => r.url === url);
    expect(req.request.params.getAll('sort')).toEqual(['fechaReserva,desc', 'horaInicio,desc']);
    req.flush({ contenido: [], pagina: 0, tamanio: 100, totalElementos: 0, totalPaginas: 0 });
  });
});
