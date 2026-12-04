import { ComponentFixture, TestBed } from '@angular/core/testing';
import { ActivatedRoute, convertToParamMap, provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { Reservar } from './reservar';
import { AuthService } from '../../services/auth.service';
import { ToastService } from '../../services/toast.service';
import { Disponibilidad } from '../../models/reserva';

describe('Reservar', () => {
  let fixture: ComponentFixture<Reservar>;
  let component: Reservar;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api';

  // 08:00–12:00, con 09:00–10:00 ocupado
  const disponibilidad: Disponibilidad = {
    idCancha: 1, canchaNombre: 'Cancha Norte', estadoCancha: 'DISPONIBLE', precioHora: 80,
    fecha: '2099-01-01', horaApertura: '08:00:00', horaCierre: '12:00:00',
    ocupados: [{ horaInicio: '09:00:00', horaFin: '10:00:00' }],
    libres: [
      { horaInicio: '08:00:00', horaFin: '09:00:00' },
      { horaInicio: '10:00:00', horaFin: '11:00:00' },
      { horaInicio: '11:00:00', horaFin: '12:00:00' }
    ]
  };

  async function iniciar(conSesion: boolean, comoCliente = false) {
    localStorage.clear();
    await TestBed.configureTestingModule({
      imports: [Reservar],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    httpMock = TestBed.inject(HttpTestingController);

    if (conSesion && comoCliente) {
      TestBed.inject(AuthService).loginConGoogle('id-token').subscribe();
      httpMock.expectOne(`${API}/auth/google`).flush({
        token: 't', tipo: 'Bearer', expiraEnSegundos: 3600, rol: 'CLIENTE', nombre: 'Ana Pérez', email: 'ana@gmail.com', foto: null
      });
    } else if (conSesion) {
      TestBed.inject(AuthService).login({ username: 'admin', password: 'x' }).subscribe();
      httpMock.expectOne(`${API}/auth/login`).flush({ token: 't', tipo: 'Bearer', expiraEnSegundos: 3600 });
    }

    fixture = TestBed.createComponent(Reservar);
    component = fixture.componentInstance;
    fixture.detectChanges();

    httpMock.expectOne((r) => r.url === `${API}/canchas`).flush({
      contenido: [{ id: 1, nombre: 'Cancha Norte', tipoGrass: 'Sintético', precioHora: 80, estado: 'DISPONIBLE' }],
      pagina: 0, tamanio: 100, totalElementos: 1, totalPaginas: 1
    });
    component.busqueda.controls.fecha.setValue('2099-01-01');
    // setValue de cancha y de fecha disparan consultas: respondemos todas
    httpMock.match((r) => r.url === `${API}/reservas/disponibilidad`).forEach((r) => r.flush(disponibilidad));
    await fixture.whenStable();
  }

  afterEach(() => {
    httpMock.verify();
    localStorage.clear();
  });

  it('arma la grilla con libres y ocupados', async () => {
    await iniciar(false);
    expect(component.slots().map((s) => `${s.inicio}:${s.estado}`))
      .toEqual(['08:00:libre', '09:00:ocupado', '10:00:libre', '11:00:libre']);
  });

  it('no permite un rango que pisa un horario ocupado', async () => {
    await iniciar(true);
    component.seleccionar(component.slots()[0]); // 08:00
    component.cliente.controls.duracion.setValue(2); // 08–10 choca con 09–10
    expect(component.finSeleccionado()).toBeNull();

    component.seleccionar(component.slots()[2]); // 10:00
    expect(component.finSeleccionado()).toBe('12:00');
    expect(component.total()).toBe(160);
  });

  it('suma el total por tramo cuando el rango entra en hora punta', async () => {
    await iniciar(true);
    // Hora punta desde las 11:00 a S/ 100 (la cancha cuesta S/ 80 en horario normal)
    component.disponibilidad.set({ ...disponibilidad, precioHoraPunta: 100, horaPuntaDesde: '11:00:00', puntaTodoElDia: false });
    expect(component.slots().map((s) => s.precio)).toEqual([80, 80, 80, 100]);

    component.seleccionar(component.slots()[2]); // 10:00
    component.cliente.controls.duracion.setValue(2); // 10–12 = 80 + 100
    expect(component.total()).toBe(180);
    expect(component.detalleTotal()).toBe('1 h × S/ 80 + 1 h × S/ 100 (hora punta)');
  });

  it('marca como torneo el horario de un partido programado (mejora 4)', async () => {
    await iniciar(false);
    component.disponibilidad.set({
      ...disponibilidad,
      ocupados: [{ horaInicio: '09:00:00', horaFin: '10:00:00', motivo: 'TORNEO', detalle: 'Copa Verano: Halcones vs Real Barrio' }]
    });
    const slot = component.slots()[1];
    expect(slot.estado).toBe('torneo');
    expect(slot.detalle).toContain('Halcones vs Real Barrio');
    expect(component.hayTorneo()).toBe(true);
  });

  it('sin sesión pide iniciar sesión para reservar', async () => {
    await iniciar(false);
    component.seleccionar(component.slots()[0]);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('inicia sesión con tu cuenta de Google');
  });

  it('con sesión hace POST con los datos correctos', async () => {
    await iniciar(true);
    component.seleccionar(component.slots()[2]);
    component.cliente.setValue({ clienteNombre: 'Juan Pérez', clienteTelefono: '987654321', duracion: 1 });

    component.reservar();
    const req = httpMock.expectOne(`${API}/reservas`);
    expect(req.request.body).toEqual({
      idCancha: 1, clienteNombre: 'Juan Pérez', clienteTelefono: '987654321',
      fechaReserva: '2099-01-01', horaInicio: '10:00', horaFin: '11:00', estadoReserva: 'CONFIRMADA'
    });
    req.flush({ id: 7, idCancha: 1, canchaNombre: 'Cancha Norte', clienteNombre: 'Juan Pérez', clienteTelefono: '987654321',
      fechaReserva: '2099-01-01', horaInicio: '10:00:00', horaFin: '11:00:00', totalPago: 80, estadoReserva: 'CONFIRMADA' },
      { status: 201, statusText: 'Created' });
    httpMock.expectOne((r) => r.url === `${API}/reservas/disponibilidad`).flush(disponibilidad);

    expect(component.reservaCreada()?.id).toBe(7);
    expect(TestBed.inject(ToastService).toasts()[0]).toEqual(
      expect.objectContaining({ tipo: 'exito', titulo: 'Reserva #7 confirmada' }));
  });

  it('un cliente con Google reserva en /api/mis-reservas sin escribir su nombre', async () => {
    await iniciar(true, true);
    expect(component.cliente.controls.clienteNombre.value).toBe('Ana Pérez');
    component.seleccionar(component.slots()[2]);
    component.cliente.controls.clienteTelefono.setValue('987654321');

    component.reservar();
    const req = httpMock.expectOne(`${API}/mis-reservas`);
    expect(req.request.body).toEqual({
      idCancha: 1, clienteTelefono: '987654321', fechaReserva: '2099-01-01', horaInicio: '10:00', horaFin: '11:00'
    });
    req.flush({ id: 9, idCancha: 1, canchaNombre: 'Cancha Norte', clienteNombre: 'Ana Pérez', clienteTelefono: '987654321',
      fechaReserva: '2099-01-01', horaInicio: '10:00:00', horaFin: '11:00:00', totalPago: 80, estadoReserva: 'PENDIENTE' },
      { status: 201, statusText: 'Created' });
    httpMock.expectOne((r) => r.url === `${API}/reservas/disponibilidad`).flush(disponibilidad);

    expect(TestBed.inject(ToastService).toasts()[0].titulo).toBe('Reserva #9 registrada');
    expect(component.cliente.controls.clienteNombre.value).toBe('Ana Pérez');
  });

  it('si el backend responde 409 (doble reserva) muestra el mensaje y recarga la grilla', async () => {
    await iniciar(true);
    component.seleccionar(component.slots()[0]);
    component.cliente.setValue({ clienteNombre: 'Ana', clienteTelefono: '', duracion: 1 });

    component.reservar();
    httpMock.expectOne(`${API}/reservas`).flush(
      { status: 409, mensaje: 'El horario seleccionado ya se encuentra reservado para esta cancha' },
      { status: 409, statusText: 'Conflict' }
    );
    httpMock.expectOne((r) => r.url === `${API}/reservas/disponibilidad`).flush(disponibilidad);
    await fixture.whenStable();

    const toast = TestBed.inject(ToastService).toasts().find((t) => t.tipo === 'error');
    expect(toast?.titulo).toBe('Horario no disponible');
    expect(toast?.detalle).toContain('ya se encuentra reservado');
  });

  it('preselecciona fecha y hora que llegan desde las tarjetas de inicio', async () => {
    TestBed.resetTestingModule();
    localStorage.clear();
    await TestBed.configureTestingModule({
      imports: [Reservar],
      providers: [
        provideRouter([]), provideHttpClient(), provideHttpClientTesting(),
        { provide: ActivatedRoute, useValue: { snapshot: { queryParamMap: convertToParamMap({ cancha: '1', fecha: '2099-01-01', hora: '10:00' }) } } }
      ]
    }).compileComponents();
    httpMock = TestBed.inject(HttpTestingController);
    fixture = TestBed.createComponent(Reservar);
    component = fixture.componentInstance;
    fixture.detectChanges();

    expect(component.busqueda.controls.fecha.value).toBe('2099-01-01');
    httpMock.expectOne((r) => r.url === `${API}/canchas`).flush({
      contenido: [{ id: 1, nombre: 'Cancha Norte', tipoGrass: 'Sintético', precioHora: 80, estado: 'DISPONIBLE' }],
      pagina: 0, tamanio: 100, totalElementos: 1, totalPaginas: 1
    });
    const req = httpMock.expectOne((r) => r.url === `${API}/reservas/disponibilidad`);
    expect(req.request.params.get('fecha')).toBe('2099-01-01');
    req.flush(disponibilidad);

    expect(component.inicioSeleccionado()).toBe('10:00');
  });
});