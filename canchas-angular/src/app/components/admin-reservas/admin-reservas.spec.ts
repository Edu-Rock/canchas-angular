import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { AdminReservas } from './admin-reservas';
import { Reserva } from '../../models/reserva';
import { ToastService } from '../../services/toast.service';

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

  it('cancelar hace PATCH solo con el estado', () => {
    component.cancelar(reserva);
    const req = httpMock.expectOne(`${url}/4/estado`);
    expect(req.request.method).toBe('PATCH');
    expect(req.request.body).toEqual({ estado: 'CANCELADA' });
    req.flush({ ...reserva, estadoReserva: 'CANCELADA' });
    expect(component.reservas()[0].estadoReserva).toBe('CANCELADA');
  });

  it('reactivar con el horario ya ocupado muestra el 409 en un toast', () => {
    component.reservas.set([{ ...reserva, estadoReserva: 'CANCELADA' }]);
    component.reactivar(component.reservas()[0]);
    const req = httpMock.expectOne(`${url}/4/estado`);
    expect(req.request.body).toEqual({ estado: 'CONFIRMADA' });
    req.flush({ status: 409, mensaje: 'No se puede reactivar: el horario seleccionado ya se encuentra reservado' },
      { status: 409, statusText: 'Conflict' });

    expect(component.reservas()[0].estadoReserva).toBe('CANCELADA');
    const toast = TestBed.inject(ToastService).toasts()[0];
    expect(toast.titulo).toBe('No se pudo reactivar la reserva');
    expect(toast.detalle).toContain('No se puede reactivar');
  });

  it('eliminar hace DELETE y quita la fila', () => {
    component.pedirConfirmacion(4);
    component.eliminar(reserva);
    httpMock.expectOne(`${url}/4`).flush(null, { status: 204, statusText: 'No Content' });
    expect(component.reservas().length).toBe(0);
  });

  it('cobrar en efectivo una reserva pendiente la deja CONFIRMADA', () => {
    component.reservas.set([{ ...reserva, estadoReserva: 'PENDIENTE', metodoPago: null }]);
    expect(component.pago(component.reservas()[0])).toBe('Por cobrar');

    component.cobrarEfectivo(component.reservas()[0]);
    const req = httpMock.expectOne(`${url}/4/pago-efectivo`);
    expect(req.request.method).toBe('POST');
    req.flush({ ...reserva, estadoReserva: 'CONFIRMADA', metodoPago: 'EFECTIVO' });

    expect(component.reservas()[0].estadoReserva).toBe('CONFIRMADA');
    expect(component.pago(component.reservas()[0])).toBe('Efectivo');
  });
});