import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { AdminCanchas } from './admin-canchas';
import { Cancha } from '../../models/cancha';
import { ToastService } from '../../services/toast.service';

describe('AdminCanchas', () => {
  let fixture: ComponentFixture<AdminCanchas>;
  let component: AdminCanchas;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/canchas';
  const canchas: Cancha[] = [
    { id: 1, nombre: 'Cancha Norte', tipoGrass: 'Sintético', precioHora: 80, estado: 'DISPONIBLE' },
    { id: 2, nombre: 'Cancha Sur', tipoGrass: 'Natural', precioHora: 100, estado: 'MANTENIMIENTO' }
  ];

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [AdminCanchas],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();

    fixture = TestBed.createComponent(AdminCanchas);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
    httpMock.expectOne((req) => req.url === url).flush({
      contenido: canchas, pagina: 0, tamanio: 100, totalElementos: 2, totalPaginas: 1
    });
    await fixture.whenStable();
  });

  afterEach(() => httpMock.verify());

  it('muestra una fila por cancha', () => {
    const filas = (fixture.nativeElement as HTMLElement).querySelectorAll('tbody tr');
    expect(filas.length).toBe(2);
  });

  it('eliminar pide confirmación y luego hace DELETE', async () => {
    component.pedirConfirmacion(1);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('¿Eliminar?');

    component.eliminar(canchas[0]);
    const req = httpMock.expectOne(`${url}/1`);
    expect(req.request.method).toBe('DELETE');
    req.flush(null, { status: 204, statusText: 'No Content' });
    await fixture.whenStable();

    expect(component.canchas().length).toBe(1);
    expect(TestBed.inject(ToastService).toasts()).toEqual([
      expect.objectContaining({ tipo: 'exito', titulo: 'Cancha eliminada', detalle: 'Cancha Norte' })
    ]);
  });

  it('si el backend responde 409 muestra su mensaje y no borra la fila', async () => {
    component.pedirConfirmacion(1);
    component.eliminar(canchas[0]);
    httpMock.expectOne(`${url}/1`).flush(
      { status: 409, mensaje: 'No se puede eliminar la cancha porque tiene reservas asociadas' },
      { status: 409, statusText: 'Conflict' }
    );
    await fixture.whenStable();

    expect(component.canchas().length).toBe(2);
    const toast = TestBed.inject(ToastService).toasts()[0];
    expect(toast.tipo).toBe('error');
    expect(toast.detalle).toContain('tiene reservas asociadas');
  });
});