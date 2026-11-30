import { ComponentFixture, TestBed } from '@angular/core/testing';
import { Llaves } from './llaves';
import { Partido } from '../../../models/campeonato';

function partido(fase: Partido['fase'], llave: number, local: string, visitante: string, gl: number | null, gv: number | null): Partido {
  return {
    id: llave + (fase === 'FINAL' ? 100 : 0), idCampeonato: 1, fase, grupo: null, jornada: null, llave,
    idLocal: llave * 10, local, idVisitante: llave * 10 + 1, visitante,
    golesLocal: gl, golesVisitante: gv, penalesLocal: null, penalesVisitante: null,
    estado: gl === null ? 'PENDIENTE' : 'JUGADO', idGanador: gl !== null && gv !== null ? (gl > gv ? llave * 10 : llave * 10 + 1) : null,
    ganador: null, goles: []
  };
}

describe('Llaves', () => {
  let fixture: ComponentFixture<Llaves>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({ imports: [Llaves] }).compileComponents();
    fixture = TestBed.createComponent(Llaves);
  });

  it('con 4 grupos dibuja cuartos, semifinal y final con casillas por definir', async () => {
    fixture.componentRef.setInput('partidos', [
      partido('CUARTOS', 1, 'A1', 'B2', 2, 0), partido('CUARTOS', 2, 'C1', 'D2', null, null),
      partido('CUARTOS', 3, 'B1', 'A2', null, null), partido('CUARTOS', 4, 'D1', 'C2', null, null)
    ]);
    fixture.componentRef.setInput('grupos', 4);
    await fixture.whenStable();

    const cols = fixture.componentInstance.columnas();
    expect(cols.map((c) => c.fase)).toEqual(['CUARTOS', 'SEMIFINAL', 'FINAL']);
    expect(cols.map((c) => c.llaves.length)).toEqual([4, 2, 1]);
    expect(cols[1].llaves.every((l) => l === null)).toBe(true);
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Por definir');
  });

  it('con 2 grupos empieza en semifinal y muestra al campeón', async () => {
    fixture.componentRef.setInput('partidos', [
      partido('SEMIFINAL', 1, 'A1', 'B2', 1, 0), partido('SEMIFINAL', 2, 'B1', 'A2', 0, 2),
      partido('FINAL', 1, 'A1', 'A2', 3, 1)
    ]);
    fixture.componentRef.setInput('grupos', 2);
    fixture.componentRef.setInput('campeon', 'A1');
    await fixture.whenStable();

    expect(fixture.componentInstance.columnas().map((c) => c.fase)).toEqual(['SEMIFINAL', 'FINAL']);
    expect((fixture.nativeElement as HTMLElement).querySelector('.campeon.definido')?.textContent).toContain('A1');
  });
});
