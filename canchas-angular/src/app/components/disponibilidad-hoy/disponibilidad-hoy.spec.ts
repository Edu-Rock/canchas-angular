import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { DisponibilidadHoy } from './disponibilidad-hoy';
import { DisponibilidadDia } from '../../models/cancha';

describe('DisponibilidadHoy', () => {
  let fixture: ComponentFixture<DisponibilidadHoy>;
  let component: DisponibilidadHoy;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/canchas/disponibilidad';

  const base: DisponibilidadDia = {
    idCancha: 1, nombre: 'Cancha Norte', tipoGrass: 'Sintético', precioHora: 80, estado: 'DISPONIBLE',
    imagenUrl: null, modalidad: 'FUTBOL_7', capacidadJugadores: 14, fecha: '2099-01-01',
    horasTotales: 15, horasReservadas: 9, horasLibres: 6, proximoLibre: '20:00:00'
  };

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [DisponibilidadHoy],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    fixture = TestBed.createComponent(DisponibilidadHoy);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  });

  afterEach(() => httpMock.verify());

  function responder(lista: DisponibilidadDia[]) {
    const req = httpMock.expectOne((r) => r.url === url);
    expect(req.request.params.get('fecha')).toBe(component.diaSeleccionado().fecha);
    req.flush(lista);
  }

  it('pide la disponibilidad de hoy y dibuja una tarjeta por cancha', async () => {
    responder([base, { ...base, idCancha: 2, nombre: 'Arena', horasLibres: 2, horasReservadas: 13 }]);
    await fixture.whenStable();

    const html = fixture.nativeElement as HTMLElement;
    expect(html.querySelectorAll('.tarjeta').length).toBe(2);
    expect(html.textContent).toContain('9 de 15 horas reservadas');
    expect(html.textContent).toContain('Fútbol 7 · Sintético · 60 min');
    expect(html.querySelector('.hora strong')?.textContent).toBe('20:00');
    const enlace = html.querySelector('a.reservar') as HTMLAnchorElement;
    expect(enlace.getAttribute('href')).toContain('cancha=1');
    expect(enlace.getAttribute('href')).toContain('hora=20:00');
  });

  it('elige el color y el texto del aviso según los horarios libres', () => {
    responder([]);
    expect([component.nivel(base), component.aviso(base)]).toEqual(['alto', '6 horarios libres']);
    expect(component.aviso({ ...base, horasLibres: 3 })).toBe('Quedan 3 horarios');
    expect(component.nivel({ ...base, horasLibres: 1 })).toBe('medio');
    expect([component.nivel({ ...base, horasLibres: 0 }), component.aviso({ ...base, horasLibres: 0 })]).toEqual(['bajo', 'Completo']);
    expect(component.aviso({ ...base, estado: 'MANTENIMIENTO', horasLibres: 0 })).toBe('En mantenimiento');
    expect(component.precioPorJugador(base)).toBe('5.7');
    expect(component.porcentajeOcupado(base)).toBe(60);
  });

  it('al cambiar de día vuelve a consultar con esa fecha', () => {
    responder([]);
    component.cargar(component.dias[1]);
    responder([base]);
    expect(component.diaSeleccionado().etiqueta).toBe('Mañana');
  });
});