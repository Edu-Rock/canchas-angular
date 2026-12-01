import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { PagoYape } from './pago-yape';
import { YapeService } from '../../services/yape.service';
import { Reserva } from '../../models/reserva';

describe('PagoYape', () => {
  let fixture: ComponentFixture<PagoYape>;
  let component: PagoYape;
  let httpMock: HttpTestingController;
  const crearToken = vi.fn<(celular: string, otp: string) => Promise<string>>();
  const URL = 'http://localhost:8080/api/mis-reservas/7/pagar-yape';

  const reserva: Reserva = {
    id: 7, idCancha: 1, canchaNombre: 'Cancha Norte', clienteNombre: 'Ana', clienteTelefono: null,
    fechaReserva: '2099-01-01', horaInicio: '18:00:00', horaFin: '19:00:00', totalPago: 80,
    estadoReserva: 'PENDIENTE', metodoPago: null
  };

  beforeEach(async () => {
    crearToken.mockReset();
    await TestBed.configureTestingModule({
      imports: [PagoYape],
      providers: [provideHttpClient(), provideHttpClientTesting(), { provide: YapeService, useValue: { crearToken } }]
    }).compileComponents();
    fixture = TestBed.createComponent(PagoYape);
    component = fixture.componentInstance;
    fixture.componentRef.setInput('reserva', reserva);
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  });

  afterEach(() => httpMock.verify());

  it('no pide token si el celular o el código no son válidos', async () => {
    component.form.setValue({ celular: '12', otp: '1' });
    await component.pagar();
    expect(crearToken).not.toHaveBeenCalled();
  });

  it('aprobado: envía solo el token y avisa con la reserva confirmada', async () => {
    crearToken.mockResolvedValue('tok-123');
    const pagada = vi.fn();
    component.pagada.subscribe(pagada);
    component.form.setValue({ celular: '111111111', otp: '123456' });

    await component.pagar();
    expect(crearToken).toHaveBeenCalledWith('111111111', '123456');
    const req = httpMock.expectOne(URL);
    expect(req.request.body).toEqual({ token: 'tok-123' });
    req.flush({ aprobado: true, estado: 'approved', detalle: 'accredited', mensaje: '¡Pago aprobado!',
      idPagoMercadoPago: '1', reserva: { ...reserva, estadoReserva: 'CONFIRMADA', metodoPago: 'YAPE' } });

    expect(pagada).toHaveBeenCalledWith(expect.objectContaining({ metodoPago: 'YAPE' }));
  });

  it('rechazado: muestra el motivo y limpia el código para generar otro', async () => {
    crearToken.mockResolvedValue('tok-456');
    component.form.setValue({ celular: '111111112', otp: '123456' });

    await component.pagar();
    httpMock.expectOne(URL).flush({ aprobado: false, estado: 'rejected', detalle: 'cc_rejected_call_for_authorize',
      mensaje: 'Yape no autorizó el pago.', idPagoMercadoPago: '2', reserva });
    await fixture.whenStable();

    expect(component.rechazo()).toBe('Yape no autorizó el pago.');
    expect(component.form.controls.otp.value).toBe('');
    expect((fixture.nativeElement as HTMLElement).querySelector('.rechazo')?.textContent).toContain('no autorizó');
  });
});