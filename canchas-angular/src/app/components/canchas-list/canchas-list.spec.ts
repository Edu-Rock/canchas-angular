import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { CanchasList } from './canchas-list';
import { Cancha } from '../../models/cancha';
import { Disponibilidad } from '../../models/reserva';
import { PageResponse } from '../../models/page-response';

describe('CanchasList', () => {
  let fixture: ComponentFixture<CanchasList>;
  let component: CanchasList;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/canchas';
  const urlDisponibilidad = 'http://localhost:8080/api/reservas/disponibilidad';

  const canchas: Cancha[] = [
    { id: 1, nombre: 'Cancha Norte', tipoGrass: 'Sintético FIFA Pro', precioHora: 80, estado: 'DISPONIBLE',
      modalidad: 'FUTBOL_7', capacidadJugadores: 14, imagenUrl: null, precioHoraPunta: 100,
      servicios: ['BANOS', 'ILUMINACION'] },
    { id: 2, nombre: 'Fulbito Techado', tipoGrass: 'Sintético', precioHora: 70, estado: 'MANTENIMIENTO' }
  ];

  // Día futuro: ningún bloque cuenta como "ya pasó". 08–12 con 09–10 ocupado.
  const disponibilidad: Disponibilidad = {
    idCancha: 1, canchaNombre: 'Cancha Norte', estadoCancha: 'DISPONIBLE', precioHora: 80, fecha: '2099-01-01',
    horaApertura: '08:00:00', horaCierre: '12:00:00', ocupados: [{ horaInicio: '09:00:00', horaFin: '10:00:00' }],
    libres: [
      { horaInicio: '08:00:00', horaFin: '09:00:00' },
      { horaInicio: '10:00:00', horaFin: '11:00:00' },
      { horaInicio: '11:00:00', horaFin: '12:00:00' }
    ]
  };

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [CanchasList],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();

    fixture = TestBed.createComponent(CanchasList);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges(); // dispara ngOnInit → GET /api/canchas
  });

  afterEach(() => httpMock.verify());

  function responderCanchas(): void {
    const respuesta: PageResponse<Cancha> = { contenido: canchas, pagina: 0, tamanio: 100, totalElementos: 2, totalPaginas: 1 };
    httpMock.expectOne((req) => req.url === url).flush(respuesta);
  }

  it('muestra una ficha por cancha con modalidad, capacidad y precio', async () => {
    responderCanchas();
    // Solo la cancha DISPONIBLE pide sus horarios de hoy
    const req = httpMock.expectOne((r) => r.url === urlDisponibilidad);
    expect(req.request.params.get('idCancha')).toBe('1');
    req.flush(disponibilidad);
    await fixture.whenStable();

    const html = fixture.nativeElement as HTMLElement;
    expect(html.querySelectorAll('.ficha').length).toBe(2);
    expect(html.textContent).toContain('Fútbol 7');
    expect(html.textContent).toContain('14 jugadores');
    expect(html.textContent).toContain('En mantenimiento');
    expect(html.querySelectorAll('app-ilustracion-cancha svg').length).toBe(2);
  });

  it('muestra los servicios, el precio de hora punta y filtra por servicio', async () => {
    responderCanchas();
    httpMock.expectOne((r) => r.url === urlDisponibilidad).flush(disponibilidad);
    await fixture.whenStable();

    const html = fixture.nativeElement as HTMLElement;
    expect(html.querySelector('app-servicios-cancha')?.textContent).toContain('Iluminación');
    expect(html.textContent).toContain('S/ 100 hora punta');

    component.filtro.set({ modalidad: '', superficie: '', precioMaximo: null, servicios: ['ILUMINACION'] });
    fixture.detectChanges();
    expect(html.querySelectorAll('.ficha').length).toBe(1);
    expect(html.textContent).toContain('1 de 2 canchas');
  });

  function sinCanchas(): void {
    httpMock.expectOne((req) => req.url === url).flush({ contenido: [], pagina: 0, tamanio: 100, totalElementos: 0, totalPaginas: 0 });
  }

  it('arma la línea de horarios: libres, reservados y el próximo libre', () => {
    sinCanchas();
    const r = component.horarios(disponibilidad);
    expect(r.bloques.map((b) => b.estado)).toEqual(['libre', 'reservado', 'libre', 'libre']);
    expect(r.libres).toBe(3);
    expect(r.proximo).toBe('08:00');
  });

  it('hoy, los bloques que ya empezaron cuentan como "ya pasó"', () => {
    sinCanchas();
    const hoy = { ...disponibilidad, fecha: component.hoy };
    const r = component.horarios(hoy, new Date(2099, 0, 1, 9, 30));
    expect(r.bloques.map((b) => b.estado)).toEqual(['pasado', 'pasado', 'libre', 'libre']);
    expect(r.proximo).toBe('10:00');
  });

  it('muestra un mensaje si el backend no responde', async () => {
    httpMock.expectOne((req) => req.url === url).error(new ProgressEvent('error'), { status: 0 });
    await fixture.whenStable();

    const html = fixture.nativeElement as HTMLElement;
    expect(html.querySelector('.error')?.textContent).toContain('puerto 8080');
  });

  it('si hoy ya no queda nada libre, muestra los horarios de mañana', async () => {
    httpMock.expectOne((req) => req.url === url).flush({ contenido: [canchas[0]], pagina: 0, tamanio: 100, totalElementos: 1, totalPaginas: 1 });
    const llenoHoy: Disponibilidad = { ...disponibilidad, fecha: component.hoy, libres: [] };
    httpMock.expectOne((r) => r.url === urlDisponibilidad && r.params.get('fecha') === component.hoy).flush(llenoHoy);
    httpMock.expectOne((r) => r.url === urlDisponibilidad && r.params.get('fecha') === component.manana)
      .flush({ ...disponibilidad, fecha: component.manana });
    await fixture.whenStable();

    const f = component.fichas()[0];
    expect(f.dia).toBe('mañana');
    expect(f.fecha).toBe(component.manana);
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Horarios de mañana');
  });
});