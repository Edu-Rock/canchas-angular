import { ComponentFixture, TestBed } from '@angular/core/testing';
import { ActivatedRoute, convertToParamMap, provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { AdminCheckin } from './admin-checkin';
import { Reserva } from '../../models/reserva';
import { Inasistencias } from '../../models/asistencia';
import { ToastService } from '../../services/toast.service';

describe('AdminCheckin', () => {
  let fixture: ComponentFixture<AdminCheckin>;
  let component: AdminCheckin;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api';

  const reserva: Reserva = {
    id: 9, idCancha: 1, canchaNombre: 'Cancha Norte', clienteNombre: 'Juan Pérez', clienteTelefono: '987654321',
    fechaReserva: '2026-12-06', horaInicio: '17:00:00', horaFin: '19:00:00', totalPago: 180,
    estadoReserva: 'CONFIRMADA', metodoPago: 'YAPE', codigo: 'CG-7KX9M2', fechaAsistencia: null
  };
  const reporte: Inasistencias = {
    desde: '2026-11-06', hasta: '2026-12-06', reservasTerminadas: 62, asistidas: 58, inasistencias: 4,
    porcentajeInasistencia: 6.5, detalle: [{ ...reserva, id: 3, codigo: 'CG-ABCD23', clienteNombre: 'Luis Rojas' }]
  };

  function crear(codigoEnUrl: string | null): void {
    TestBed.configureTestingModule({
      imports: [AdminCheckin],
      providers: [
        provideRouter([]),
        provideHttpClient(),
        provideHttpClientTesting(),
        {
          provide: ActivatedRoute,
          useValue: { snapshot: { queryParamMap: convertToParamMap(codigoEnUrl ? { codigo: codigoEnUrl } : {}) } }
        }
      ]
    });
    fixture = TestBed.createComponent(AdminCheckin);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  }

  function responderReporte(): void {
    httpMock.expectOne((r) => r.url === `${API}/reportes/inasistencias`).flush(reporte);
  }

  afterEach(() => httpMock.verify());

  it('al llegar desde el QR busca la reserva del código y muestra el reporte', async () => {
    crear('CG-7KX9M2');
    httpMock.expectOne(`${API}/check-in/CG-7KX9M2`).flush(reserva);
    responderReporte();
    await fixture.whenStable();

    const texto = (fixture.nativeElement as HTMLElement).textContent ?? '';
    expect(texto).toContain('Juan Pérez');
    expect(texto).toContain('17:00–19:00');
    expect(texto).toContain('Registrar asistencia');
    expect(texto).toContain('6.5%');
    expect(texto).toContain('CG-ABCD23');
  });

  it('registrar asistencia hace POST y marca "Asistió"', async () => {
    crear('CG-7KX9M2');
    httpMock.expectOne(`${API}/check-in/CG-7KX9M2`).flush(reserva);
    responderReporte();

    component.registrar();
    const req = httpMock.expectOne(`${API}/check-in/CG-7KX9M2`);
    expect(req.request.method).toBe('POST');
    req.flush({ ...reserva, fechaAsistencia: '2026-12-06T16:52:10' });
    responderReporte();
    await fixture.whenStable();

    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Asistió a las 16:52');
    expect(TestBed.inject(ToastService).toasts()[0].titulo).toContain('Asistencia registrada');
  });

  it('muestra el 409 del backend (por ejemplo, pendiente de pago)', async () => {
    crear('CG-7KX9M2');
    httpMock.expectOne(`${API}/check-in/CG-7KX9M2`).flush({ ...reserva, estadoReserva: 'PENDIENTE', metodoPago: null });
    responderReporte();

    component.registrar();
    httpMock.expectOne(`${API}/check-in/CG-7KX9M2`).flush(
      { status: 409, mensaje: 'La reserva CG-7KX9M2 esta pendiente de pago: registra el cobro antes del check-in' },
      { status: 409, statusText: 'Conflict' }
    );
    await fixture.whenStable();

    expect(component.errorMessage()).toContain('pendiente de pago');
  });

  it('sin código no llama al backend', () => {
    crear(null);
    responderReporte();
    component.buscar();
    expect(component.errorMessage()).toContain('Escribe el código');
  });
});
