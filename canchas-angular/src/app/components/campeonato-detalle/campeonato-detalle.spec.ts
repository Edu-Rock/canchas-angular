import { ComponentFixture, TestBed } from '@angular/core/testing';
import { ActivatedRoute, convertToParamMap, provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { CampeonatoDetalle } from './campeonato-detalle';

describe('CampeonatoDetalle', () => {
  let fixture: ComponentFixture<CampeonatoDetalle>;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api/campeonatos/3';

  beforeEach(async () => {
    localStorage.clear();
    await TestBed.configureTestingModule({
      imports: [CampeonatoDetalle],
      providers: [
        provideRouter([]), provideHttpClient(), provideHttpClientTesting(),
        { provide: ActivatedRoute, useValue: { snapshot: { paramMap: convertToParamMap({ id: '3' }) } } }
      ]
    }).compileComponents();
    fixture = TestBed.createComponent(CampeonatoDetalle);
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  });

  afterEach(() => httpMock.verify());

  it('muestra al campeón y la tabla de posiciones', async () => {
    httpMock.expectOne(API).flush({ id: 3, nombre: 'Copa Verano', fechaInicio: '2026-12-10', fechaFin: null,
      premio: 500, estado: 'FINALIZADO', campeon: 'Los Halcones' });
    httpMock.expectOne(`${API}/equipos`).flush([]);
    httpMock.expectOne(`${API}/partidos`).flush([{ id: 1, fase: 'GRUPOS' }]);
    httpMock.expectOne(`${API}/posiciones`).flush([{ grupo: 'A', filas: [
      { posicion: 1, idEquipo: 1, equipo: 'Los Halcones', pj: 3, pg: 3, pe: 0, pp: 0, gf: 7, gc: 1, dg: 6, pts: 9, clasificado: true }
    ] }]);
    httpMock.expectOne(`${API}/goleadores`).flush([]);
    await fixture.whenStable();

    const html = fixture.nativeElement as HTMLElement;
    expect(html.querySelector('.campeon')?.textContent).toContain('Los Halcones');
    expect(html.querySelector('tr.clasificado')?.textContent).toContain('Los Halcones');
  });
});
