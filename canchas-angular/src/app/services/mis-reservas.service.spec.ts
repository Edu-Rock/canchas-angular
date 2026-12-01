import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { MisReservasService } from './mis-reservas.service';

describe('MisReservasService', () => {
  let service: MisReservasService;
  let httpMock: HttpTestingController;
  const URL = 'http://localhost:8080/api/mis-reservas';

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [provideHttpClient(), provideHttpClientTesting()]
    });
    service = TestBed.inject(MisReservasService);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => httpMock.verify());

  it('crear hace POST sin nombre ni estado (los pone el backend)', () => {
    const pedido = { idCancha: 1, clienteTelefono: null, fechaReserva: '2099-01-01', horaInicio: '18:00', horaFin: '19:00' };
    service.crear(pedido).subscribe();
    const req = httpMock.expectOne(URL);
    expect(req.request.method).toBe('POST');
    expect(req.request.body).toEqual(pedido);
    req.flush({});
  });

  it('cancelar hace PATCH a /{id}/cancelar', () => {
    service.cancelar(7).subscribe();
    const req = httpMock.expectOne(`${URL}/7/cancelar`);
    expect(req.request.method).toBe('PATCH');
    req.flush({});
  });

  it('pagarConYape envía solo el token (el monto lo calcula el backend)', () => {
    service.pagarConYape(5, 'tok-yape').subscribe();
    const req = httpMock.expectOne(`${URL}/5/pagar-yape`);
    expect(req.request.method).toBe('POST');
    expect(req.request.body).toEqual({ token: 'tok-yape' });
    req.flush({});
  });
});