import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ComunicadoService } from './comunicado.service';

describe('ComunicadoService', () => {
  let service: ComunicadoService;
  let httpMock: HttpTestingController;
  const URL = 'http://localhost:8080/api/comunicados';

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [provideHttpClient(), provideHttpClientTesting()] });
    service = TestBed.inject(ComunicadoService);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => httpMock.verify());

  it('fijar hace PATCH solo con { fijado }', () => {
    service.fijar(3, true).subscribe();
    const req = httpMock.expectOne(`${URL}/3/fijado`);
    expect(req.request.method).toBe('PATCH');
    expect(req.request.body).toEqual({ fijado: true });
    req.flush({});
  });

  it('todos pide la ruta de administración con paginación', () => {
    service.todos().subscribe();
    const req = httpMock.expectOne((r) => r.url === `${URL}/todos`);
    expect(req.request.params.get('size')).toBe('100');
    req.flush({ contenido: [], pagina: 0, tamanio: 100, totalElementos: 0, totalPaginas: 0 });
  });
});