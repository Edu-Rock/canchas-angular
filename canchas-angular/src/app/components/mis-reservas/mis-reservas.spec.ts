import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { MisReservas } from './mis-reservas';
import { Reserva } from '../../models/reserva';

describe('MisReservas', () => {
  let fixture: ComponentFixture<MisReservas>;
  let httpMock: HttpTestingController;
  const URL = 'http://localhost:8080/api/mis-reservas';

  const reserva = (id: number, fecha: string, estado: Reserva['estadoReserva']): Reserva => ({
    id, idCancha: 1, canchaNombre: 'Cancha Norte', clienteNombre: 'Ana', clienteTelefono: null,
    fechaReserva: fecha, horaInicio: '18:00:00', horaFin: '19:00:00', totalPago: 80, estadoReserva: estado
  });

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [MisReservas],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    fixture = TestBed.createComponent(MisReservas);
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  });

  afterEach(() => httpMock.verify());

  it('separa próximas e historial y suma lo pendiente de pago', async () => {
    httpMock.expectOne(URL).flush([
      reserva(1, '2099-01-01', 'PENDIENTE'),
      reserva(2, '2099-01-02', 'CONFIRMADA'),
      reserva(3, '2000-01-01', 'CONFIRMADA'),
      reserva(4, '2099-01-03', 'CANCELADA')
    ]);
    await fixture.whenStable();

    const c = fixture.componentInstance;
    expect(c.proximas().map((r) => r.id)).toEqual([1, 2]);
    expect(c.historial().map((r) => r.id)).toEqual([4, 3]);
    expect(c.totalPorPagar()).toBe(80);
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Pendiente de pago');
  });

  it('cancelar actualiza la tarjeta sin recargar todo', async () => {
    httpMock.expectOne(URL).flush([reserva(1, '2099-01-01', 'PENDIENTE')]);
    await fixture.whenStable();
    vi.spyOn(window, 'confirm').mockReturnValue(true);

    const c = fixture.componentInstance;
    c.cancelar(c.proximas()[0]);
    const req = httpMock.expectOne(`${URL}/1/cancelar`);
    expect(req.request.method).toBe('PATCH');
    req.flush(reserva(1, '2099-01-01', 'CANCELADA'));

    expect(c.proximas().length).toBe(0);
    expect(c.historial()[0].estadoReserva).toBe('CANCELADA');
  });

  it('sin reservas invita a reservar', async () => {
    httpMock.expectOne(URL).flush([]);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Aún no tienes reservas');
  });
});