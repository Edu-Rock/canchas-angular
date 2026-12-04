import { ComponentFixture, TestBed } from '@angular/core/testing';
import { ActivatedRoute, convertToParamMap, provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { AdminTorneo } from './admin-torneo';
import { Campeonato, Equipo, Partido } from '../../models/campeonato';
import { ToastService } from '../../services/toast.service';

describe('AdminTorneo', () => {
  let fixture: ComponentFixture<AdminTorneo>;
  let component: AdminTorneo;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api/campeonatos/3';

  const equipos = (n: number): Equipo[] => Array.from({ length: n }, (_, i) => ({
    id: i + 1, idCampeonato: 3, nombre: `Equipo ${i + 1}`, delegado: null, telefono: null, grupo: null, jugadores: []
  }));

  function responder(campeonato: Partial<Campeonato>, eqs: Equipo[], partidos: Partido[] = []) {
    httpMock.expectOne(API).flush({ id: 3, nombre: 'Copa', fechaInicio: '2026-12-10', fechaFin: null, premio: null,
      estado: 'INSCRIPCIONES', campeon: null, ...campeonato });
    httpMock.expectOne(`${API}/equipos`).flush(eqs);
    httpMock.expectOne(`${API}/partidos`).flush(partidos);
    httpMock.expectOne(`${API}/posiciones`).flush([]);
  }

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [AdminTorneo],
      providers: [
        provideRouter([]), provideHttpClient(), provideHttpClientTesting(),
        { provide: ActivatedRoute, useValue: { snapshot: { paramMap: convertToParamMap({ id: '3' }) } } }
      ]
    }).compileComponents();
    fixture = TestBed.createComponent(AdminTorneo);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  });

  afterEach(() => {
    // Panel de solicitudes en línea (componente hijo): se responde vacío
    httpMock.match((r) => r.url.endsWith('/solicitudes-inscripcion')).forEach((r) => r.flush([]));
    httpMock.verify();
  });

  it('con 7 equipos no habilita el fixture; con 8 sí', () => {
    responder({}, equipos(7));
    expect(component.cantidadValida()).toBe(false);
    component.equipos.set(equipos(8));
    expect(component.cantidadValida()).toBe(true);
  });

  it('inscribe un equipo ignorando las filas de jugador vacías', () => {
    responder({}, equipos(2));
    component.equipoForm.patchValue({ nombre: 'Halcones', delegado: '', telefono: '987654321' });
    component.jugadores.at(0).patchValue({ nombre: 'Pedro', numeroCamiseta: 9 });

    component.inscribir();
    const req = httpMock.expectOne(`${API}/equipos`);
    expect(req.request.body).toEqual({
      nombre: 'Halcones', delegado: null, telefono: '987654321',
      jugadores: [{ nombre: 'Pedro', numeroCamiseta: 9 }]
    });
    req.flush({ ...equipos(1)[0], id: 50, nombre: 'Halcones', jugadores: [{ id: 1, nombre: 'Pedro', numeroCamiseta: 9 }] });
    expect(component.equipos().length).toBe(3);
  });

  it('muestra el 409 del backend al generar el fixture', async () => {
    responder({}, equipos(8));
    component.generarFixture();
    httpMock.expectOne(`${API}/fixture`).flush(
      { status: 409, mensaje: 'El fixture de este campeonato ya fue generado' },
      { status: 409, statusText: 'Conflict' }
    );
    await fixture.whenStable();
    const toast = TestBed.inject(ToastService).toasts()[0];
    expect(toast.tipo).toBe('error');
    expect(toast.detalle).toContain('ya fue generado');
  });

  it('solo deja editar la ronda abierta y habilita las llaves al terminar los grupos', () => {
    const base = { idCampeonato: 3, jornada: 1, llave: null, idLocal: 1, local: 'A', idVisitante: 2, visitante: 'B',
      golesLocal: 1, golesVisitante: 0, penalesLocal: null, penalesVisitante: null, estado: 'JUGADO' as const,
      idGanador: 1, ganador: 'A', goles: [] };
    responder({ estado: 'EN_CURSO' }, equipos(8), [
      { ...base, id: 1, fase: 'GRUPOS', grupo: 'A' },
      { ...base, id: 2, fase: 'GRUPOS', grupo: 'B' }
    ]);
    expect(component.puedeGenerarLlaves()).toBe(true);
    expect([...component.editables()]).toEqual([1, 2]);

    component.partidos.update((ps) => [...ps,
      { ...base, id: 3, fase: 'SEMIFINAL', grupo: null, jornada: null, llave: 1, estado: 'PENDIENTE', golesLocal: null, golesVisitante: null, idGanador: null, ganador: null }]);
    expect(component.puedeGenerarLlaves()).toBe(false);
    expect([...component.editables()]).toEqual([3]);
  });

  it('programar un partido trae las canchas, abre el formulario y actualiza la lista (mejora 4)', () => {
    const partido: Partido = {
      id: 7, idCampeonato: 3, fase: 'GRUPOS', grupo: 'A', jornada: 1, llave: null, idLocal: 1, local: 'Equipo 1',
      idVisitante: 2, visitante: 'Equipo 2', golesLocal: null, golesVisitante: null, penalesLocal: null,
      penalesVisitante: null, estado: 'PENDIENTE', idGanador: null, ganador: null, goles: []
    };
    responder({ estado: 'EN_CURSO' }, equipos(8), [partido]);
    expect([...component.programables()]).toEqual([7]);

    component.abrirProgramar(partido);
    httpMock.expectOne((r) => r.url === 'http://localhost:8080/api/canchas').flush({
      contenido: [{ id: 2, nombre: 'Cancha 2', tipoGrass: 'Sintético', precioHora: 80, estado: 'DISPONIBLE' }],
      pagina: 0, tamanio: 100, totalElementos: 1, totalPaginas: 1
    });
    expect(component.partidoProgramando()?.id).toBe(7);

    component.partidoProgramado({ ...partido, cancha: 'Cancha 2', fecha: '2099-12-07', horaInicio: '09:00:00', horaFin: '10:00:00' });
    expect(component.partidoProgramando()).toBeNull();
    expect(component.partidos()[0].cancha).toBe('Cancha 2');
    expect(TestBed.inject(ToastService).toasts()[0].titulo).toBe('Partido programado');
  });
});
