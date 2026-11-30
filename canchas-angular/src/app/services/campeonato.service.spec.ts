import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { CampeonatoService } from './campeonato.service';

describe('CampeonatoService', () => {
  let service: CampeonatoService;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api';

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [provideHttpClient(), provideHttpClientTesting()] });
    service = TestBed.inject(CampeonatoService);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => httpMock.verify());

  it('usa las rutas del backend para fixture, llaves y resultado', () => {
    service.generarFixture(3).subscribe();
    expect(httpMock.expectOne(`${API}/campeonatos/3/fixture`).request.method).toBe('POST');

    service.generarLlaves(3).subscribe();
    expect(httpMock.expectOne(`${API}/campeonatos/3/llaves`).request.method).toBe('POST');

    service.registrarResultado(7, { golesLocal: 1, golesVisitante: 0, penalesLocal: null, penalesVisitante: null, goles: [] }).subscribe();
    const req = httpMock.expectOne(`${API}/partidos/7/resultado`);
    expect(req.request.method).toBe('PUT');
    expect(req.request.body.golesLocal).toBe(1);

  });

  it('inscribe equipos en el campeonato y los retira por /api/equipos', () => {
    service.inscribirEquipo(3, { nombre: 'Halcones', delegado: null, telefono: null, jugadores: [] }).subscribe();
    expect(httpMock.expectOne(`${API}/campeonatos/3/equipos`).request.method).toBe('POST');
    service.eliminarEquipo(9).subscribe();
    expect(httpMock.expectOne(`${API}/equipos/9`).request.method).toBe('DELETE');
  });
});
