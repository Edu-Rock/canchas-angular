import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { TarjetaCampeonato } from './tarjeta-campeonato';
import { TarjetaTorneo } from '../../models/tarjeta-torneo';

const base: TarjetaTorneo = {
  id: 3, nombre: 'Copa Navidad', estado: 'INSCRIPCIONES', premio: 800, fechas: '20 – 21 dic 2026',
  formato: 'Grupos + eliminatoria', equipos: 9, cupoMaximo: 16, escudos: ['HA', 'RB', 'LG', 'TD', 'DF', 'LP'],
  faltan: { dias: 15, horas: 6 }, fases: [], partidosJugados: 0, partidosTotales: 0, goles: 0,
  proximo: null, lider: null, goleador: null, campeon: null, subcampeon: null
};

function render(t: TarjetaTorneo, cargando = false): HTMLElement {
  TestBed.configureTestingModule({ imports: [TarjetaCampeonato], providers: [provideRouter([])] });
  const fixture = TestBed.createComponent(TarjetaCampeonato);
  fixture.componentRef.setInput('t', t);
  fixture.componentRef.setInput('cargando', cargando);
  fixture.detectChanges();
  return fixture.nativeElement as HTMLElement;
}

describe('TarjetaCampeonato', () => {
  it('inscripciones: anillo de cupos, escudos extra y cuenta regresiva', () => {
    const el = render(base);
    expect(el.querySelector('.anillo text')?.textContent).toBe('9/16');
    expect(el.querySelector('.escudo.mas')?.textContent).toBe('+3');
    expect(el.querySelector('.contador')?.textContent).toContain('7');
    expect(el.querySelector('.boton')?.textContent).toContain('Inscribe a tu equipo');
  });

  it('finalizado: podio con campeón y subcampeón', () => {
    const el = render({ ...base, estado: 'FINALIZADO', campeon: 'Real Barrio', subcampeon: 'Halcones',
      partidosJugados: 15, partidosTotales: 15, goles: 48, goleador: { jugador: 'J. Pérez', goles: 9 } });
    expect(el.querySelector('.podio')?.textContent).toContain('Real Barrio');
    expect(el.querySelector('.podio')?.textContent).toContain('Halcones');
    expect(el.textContent).toContain('Bota de oro');
    expect(el.querySelector('.boton')?.getAttribute('href')).toBe('/campeonatos/3');
  });

  it('mientras cargan los datos muestra un esqueleto en lugar de los gráficos', () => {
    const el = render(base, true);
    expect(el.querySelector('.esqueleto')).not.toBeNull();
    expect(el.querySelector('.anillo')).toBeNull();
    expect(el.querySelector('h2')?.textContent).toBe('Copa Navidad');
  });
});
