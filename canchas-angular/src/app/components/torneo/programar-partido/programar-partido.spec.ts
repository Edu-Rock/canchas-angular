import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ProgramarPartido } from './programar-partido';
import { Partido } from '../../../models/campeonato';
import { Cancha } from '../../../models/cancha';

describe('ProgramarPartido', () => {
  let fixture: ComponentFixture<ProgramarPartido>;
  let component: ProgramarPartido;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/partidos/15/programacion';

  const partido: Partido = {
    id: 15, idCampeonato: 3, fase: 'GRUPOS', grupo: 'A', jornada: 1, llave: null, idLocal: 1, local: 'Halcones',
    idVisitante: 2, visitante: 'Real Barrio', golesLocal: null, golesVisitante: null, penalesLocal: null,
    penalesVisitante: null, estado: 'PENDIENTE', idGanador: null, ganador: null, goles: []
  };
  const canchas: Cancha[] = [
    { id: 1, nombre: 'Cancha 1', tipoGrass: 'Sintético', precioHora: 80, estado: 'MANTENIMIENTO' },
    { id: 2, nombre: 'Cancha 2', tipoGrass: 'Sintético', precioHora: 80, estado: 'DISPONIBLE' }
  ];

  function crear(p: Partido): void {
    TestBed.configureTestingModule({
      imports: [ProgramarPartido],
      providers: [provideHttpClient(), provideHttpClientTesting()]
    });
    fixture = TestBed.createComponent(ProgramarPartido);
    component = fixture.componentInstance;
    fixture.componentRef.setInput('partido', p);
    fixture.componentRef.setInput('canchas', canchas);
    fixture.componentRef.setInput('fechaSugerida', '2099-12-07');
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  }

  afterEach(() => httpMock.verify());

  it('ofrece solo canchas disponibles y envía cancha, fecha y horario', () => {
    crear(partido);
    expect(component.disponibles().map((c) => c.id)).toEqual([2]);
    expect(component.fecha()).toBe('2099-12-07');

    component.hora.set('09:00');
    component.duracion.set(2);
    const emitido = vi.fn();
    component.guardado.subscribe(emitido);
    component.guardar();

    const req = httpMock.expectOne(url);
    expect(req.request.method).toBe('PUT');
    expect(req.request.body).toEqual({ idCancha: 2, fecha: '2099-12-07', horaInicio: '09:00', horaFin: '11:00' });
    req.flush({ ...partido, idCancha: 2, cancha: 'Cancha 2', fecha: '2099-12-07', horaInicio: '09:00:00', horaFin: '11:00:00' });
    expect(emitido).toHaveBeenCalled();
  });

  it('si el horario ya está reservado muestra el 409 del backend', () => {
    crear(partido);
    component.guardar();
    httpMock.expectOne(url).flush(
      { status: 409, mensaje: 'El horario seleccionado ya se encuentra reservado para esta cancha' },
      { status: 409, statusText: 'Conflict' }
    );
    expect(component.errorMessage()).toContain('ya se encuentra reservado');
  });

  it('un partido ya programado se puede liberar', () => {
    crear({ ...partido, idCancha: 2, cancha: 'Cancha 2', fecha: '2099-12-07', horaInicio: '15:00:00', horaFin: '16:00:00' });
    expect(component.actual()).toBe('Cancha 2 · 07/12 · 15:00–16:00');
    expect(component.hora()).toBe('15:00');

    component.quitar();
    const req = httpMock.expectOne(url);
    expect(req.request.method).toBe('DELETE');
    req.flush(partido);
  });
});
