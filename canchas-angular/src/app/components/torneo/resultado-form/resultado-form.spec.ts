import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ResultadoForm } from './resultado-form';
import { Equipo, Partido } from '../../../models/campeonato';

describe('ResultadoForm', () => {
  let fixture: ComponentFixture<ResultadoForm>;
  let component: ResultadoForm;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/partidos/5/resultado';

  const local: Equipo = { id: 1, idCampeonato: 1, nombre: 'Halcones', delegado: null, telefono: null, grupo: 'A',
    jugadores: [{ id: 11, nombre: 'Pedro', numeroCamiseta: 9 }] };
  const visitante: Equipo = { id: 2, idCampeonato: 1, nombre: 'Pumas', delegado: null, telefono: null, grupo: 'A',
    jugadores: [{ id: 21, nombre: 'Raúl', numeroCamiseta: 10 }] };

  function crear(fase: Partido['fase']) {
    const partido: Partido = {
      id: 5, idCampeonato: 1, fase, grupo: fase === 'GRUPOS' ? 'A' : null, jornada: fase === 'GRUPOS' ? 1 : null,
      llave: fase === 'GRUPOS' ? null : 1, idLocal: 1, local: 'Halcones', idVisitante: 2, visitante: 'Pumas',
      golesLocal: null, golesVisitante: null, penalesLocal: null, penalesVisitante: null,
      estado: 'PENDIENTE', idGanador: null, ganador: null, goles: []
    };
    fixture = TestBed.createComponent(ResultadoForm);
    component = fixture.componentInstance;
    fixture.componentRef.setInput('partido', partido);
    fixture.componentRef.setInput('local', local);
    fixture.componentRef.setInput('visitante', visitante);
    fixture.detectChanges();
  }

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [ResultadoForm],
      providers: [provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => httpMock.verify());

  it('envía marcador y goleadores (solo los que anotaron)', () => {
    crear('GRUPOS');
    component.form.patchValue({ golesLocal: 2, golesVisitante: 1 });
    component.control(11).setValue(2);
    component.control(21).setValue(1);
    const emitido = vi.fn();
    component.guardado.subscribe(emitido);

    component.guardar();
    const req = httpMock.expectOne(url);
    expect(req.request.body).toEqual({
      golesLocal: 2, golesVisitante: 1, penalesLocal: null, penalesVisitante: null,
      goles: [{ idJugador: 11, cantidad: 2 }, { idJugador: 21, cantidad: 1 }]
    });
    req.flush({});
    expect(emitido).toHaveBeenCalled();
  });

  it('no envía si los goleadores superan el marcador', () => {
    crear('GRUPOS');
    component.form.patchValue({ golesLocal: 1, golesVisitante: 0 });
    component.control(11).setValue(3);
    component.guardar();
    httpMock.expectNone(url);
    expect(component.errorMessage()).toContain('no puede superar');
  });

  it('en eliminatoria con empate exige penales distintos', () => {
    crear('SEMIFINAL');
    component.form.patchValue({ golesLocal: 1, golesVisitante: 1 });
    expect(component.pidePenales()).toBe(true);

    component.guardar();
    httpMock.expectNone(url);
    expect(component.errorMessage()).toContain('penales');

    component.form.patchValue({ penalesLocal: 4, penalesVisitante: 4 });
    component.guardar();
    httpMock.expectNone(url);

    component.form.patchValue({ penalesLocal: 4, penalesVisitante: 3 });
    component.guardar();
    const req = httpMock.expectOne(url);
    expect(req.request.body.penalesLocal).toBe(4);
    req.flush({});
  });

  it('en fase de grupos no pide penales aunque haya empate', () => {
    crear('GRUPOS');
    component.form.patchValue({ golesLocal: 0, golesVisitante: 0 });
    expect(component.pidePenales()).toBe(false);
    component.guardar();
    httpMock.expectOne(url).flush({});
  });
});
