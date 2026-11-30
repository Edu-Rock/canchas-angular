import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { AdminReservas } from './admin-reservas';
import { Reserva } from '../../models/reserva';

describe('AdminReservas', () => {
  let fixture: ComponentFixture<AdminReservas>;
  let component: AdminReservas;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/reservas';
  const reserva: Reserva = {
    id: 4, idCancha: 1, canchaNombre: 'Cancha Norte', clienteNombre: 'Ana', clienteTelefono: null,
    fechaReserva: '2099-01-01', horaInicio: '18:00:00', horaFin: '20:00:00', totalPago: 160, estadoReserva: 'CONFIRMADA'
  };

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [AdminReservas],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    fixture = TestBed.createComponent(AdminReservas);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
    httpMock.expectOne((r) => r.url === url).flush({
      contenido: [reserva], pagina: 0, tamanio: 100, totalElementos: 1, totalPaginas: 1
    });
    await fixture.whenStable();
  });

  afterEach(() => httpMock.verify());

  it('muestra la reserva con su horario', () => {
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('18:00–20:00');
  });

  it('cancelar hace PUT con estado CANCELADA', () => {
    component.cancelar(reserva);
    const req = httpMock.expectOne(`${url}/4`);
    expect(req.request.method).toBe('PUT');
    expect(req.request.body).toEqual({
      idCancha: 1, clienteNombre: 'Ana', clienteTelefono: null, fechaReserva: '2099-01-01',
      horaInicio: '18:00', horaFin: '20:00', estadoReserva: 'CANCELADA'
    });
    req.flush({ ...reserva, estadoReserva: 'CANCELADA' });
    expect(component.reservas()[0].estadoReserva).toBe('CANCELADA');
  });

  it('eliminar hace DELETE y quita la fila', () => {
    component.pedirConfirmacion(4);
    component.eliminar(reserva);
    httpMock.expectOne(`${url}/4`).flush(null, { status: 204, statusText: 'No Content' });
    expect(component.reservas().length).toBe(0);
  });
});
