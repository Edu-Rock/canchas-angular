import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ComprobantePago } from './comprobante-pago';
import { Comprobante } from '../../models/comprobante';

describe('ComprobantePago', () => {
  let fixture: ComponentFixture<ComprobantePago>;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api';

  const comprobante: Comprobante = {
    numero: 'R001-00000012', fechaEmision: '2026-12-01T10:15:02', idReserva: 7,
    clienteNombre: 'Ana Pérez', clienteEmail: 'ana@gmail.com', clienteTelefono: '987654321',
    canchaNombre: 'Cancha Norte', fechaReserva: '2026-12-05', horaInicio: '18:00:00', horaFin: '20:00:00',
    horas: 2, precioHora: 70, total: 140, metodoPago: 'YAPE', idOperacion: '1325874', estadoReserva: 'CONFIRMADA',
    codigoReserva: 'CG-7KX9M2'
  };

  function crear(admin: boolean): void {
    TestBed.configureTestingModule({
      imports: [ComprobantePago],
      providers: [provideHttpClient(), provideHttpClientTesting()]
    });
    fixture = TestBed.createComponent(ComprobantePago);
    fixture.componentRef.setInput('idReserva', 7);
    fixture.componentRef.setInput('admin', admin);
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  }

  afterEach(() => {
    httpMock.verify();
    document.querySelectorAll('.zona-impresion').forEach((z) => z.remove());
    document.body.classList.remove('imprimiendo-comprobante');
  });

  it('el cliente ve su recibo con número, detalle, total y operación de Yape', async () => {
    crear(false);
    httpMock.expectOne(`${API}/mis-reservas/7/comprobante`).flush(comprobante);
    await fixture.whenStable();

    const texto = (fixture.nativeElement as HTMLElement).textContent ?? '';
    expect(texto).toContain('R001-00000012');
    expect(texto).toContain('Alquiler de Cancha Norte');
    expect(texto).toContain('05/12/2026');
    expect(texto).toContain('S/ 140.00');
    expect(texto).toContain('Yape (Mercado Pago)');
    expect(texto).toContain('1325874');
  });

  it('el recibo trae el código de la reserva con su QR para el check-in', async () => {
    crear(false);
    httpMock.expectOne(`${API}/mis-reservas/7/comprobante`).flush(comprobante);
    await fixture.whenStable();

    const el = fixture.nativeElement as HTMLElement;
    expect(el.querySelector('.tarjeta-codigo')?.textContent).toContain('CG-7KX9M2');
    expect(el.querySelector('svg[aria-label="QR de la reserva CG-7KX9M2"]')).not.toBeNull();
  });

  it('el admin usa su ruta y ve el error si la reserva aún no está pagada', async () => {
    crear(true);
    httpMock.expectOne(`${API}/reservas/7/comprobante`).flush(
      { status: 404, error: 'Not Found', mensaje: 'La reserva #7 todavia no tiene un pago registrado' },
      { status: 404, statusText: 'Not Found' }
    );
    await fixture.whenStable();

    expect(fixture.componentInstance.errorMessage()).toContain('todavia no tiene un pago');
    const boton = (fixture.nativeElement as HTMLElement).querySelector('button.imprimir') as HTMLButtonElement;
    expect(boton.disabled).toBe(true);
  });

  it('imprimir copia solo el recibo a la zona de impresión y la limpia al terminar', async () => {
    crear(false);
    httpMock.expectOne(`${API}/mis-reservas/7/comprobante`).flush(comprobante);
    await fixture.whenStable();
    const print = vi.spyOn(window, 'print').mockImplementation(() => undefined);

    fixture.componentInstance.imprimir();

    expect(print).toHaveBeenCalled();
    expect(document.body.classList.contains('imprimiendo-comprobante')).toBe(true);
    expect(document.querySelector('.zona-impresion')?.textContent).toContain('R001-00000012');

    window.dispatchEvent(new Event('afterprint'));
    expect(document.querySelector('.zona-impresion')).toBeNull();
    expect(document.body.classList.contains('imprimiendo-comprobante')).toBe(false);
  });
});