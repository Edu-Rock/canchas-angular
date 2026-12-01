import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { SolicitudesInscripcion } from './solicitudes-inscripcion';
import { SolicitudInscripcion } from '../../models/inscripcion';

describe('SolicitudesInscripcion', () => {
  let fixture: ComponentFixture<SolicitudesInscripcion>;
  let component: SolicitudesInscripcion;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api/solicitudes-inscripcion';

  const solicitud: SolicitudInscripcion = {
    id: 5, idCampeonato: 3, campeonatoNombre: 'Copa', nombreEquipo: 'Los Halcones', delegado: 'Ana', telefono: '987654321',
    correo: 'ana@gmail.com', jugadores: [{ nombre: 'Juan', numeroCamiseta: 10 }], estado: 'PENDIENTE', motivoRechazo: null,
    idEquipo: null, fechaSolicitud: '2026-12-01T10:00:00', fechaRespuesta: null
  };

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [SolicitudesInscripcion],
      providers: [provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    fixture = TestBed.createComponent(SolicitudesInscripcion);
    component = fixture.componentInstance;
    fixture.componentRef.setInput('idCampeonato', 3);
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
    httpMock.expectOne((r) => r.url === API).flush([solicitud]);
    await fixture.whenStable();
  });

  afterEach(() => httpMock.verify());

  it('aprobar crea el equipo y avisa al padre', () => {
    const aprobada = vi.fn();
    component.aprobada.subscribe(aprobada);
    component.aprobar(solicitud);
    const req = httpMock.expectOne(`${API}/5/aprobar`);
    expect(req.request.method).toBe('PATCH');
    req.flush({ ...solicitud, estado: 'APROBADA', idEquipo: 12 });

    expect(aprobada).toHaveBeenCalled();
    expect(component.pendientes().length).toBe(0);
  });

  it('rechazar envía el motivo escrito', () => {
    vi.spyOn(window, 'prompt').mockReturnValue('Faltan jugadores');
    component.rechazar(solicitud);
    const req = httpMock.expectOne(`${API}/5/rechazar`);
    expect(req.request.body).toEqual({ motivo: 'Faltan jugadores' });
    req.flush({ ...solicitud, estado: 'RECHAZADA', motivoRechazo: 'Faltan jugadores' });
    expect(component.historial()[0].estado).toBe('RECHAZADA');
  });
});