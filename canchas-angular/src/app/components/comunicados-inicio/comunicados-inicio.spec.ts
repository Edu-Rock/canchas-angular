import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ComunicadosInicio } from './comunicados-inicio';
import { Comunicado } from '../../models/comunicado';

describe('ComunicadosInicio', () => {
  let fixture: ComponentFixture<ComunicadosInicio>;
  let httpMock: HttpTestingController;

  const comunicado = (id: number, titulo: string, fijado = false): Comunicado => ({
    id, titulo, contenido: 'Detalle', tipo: 'TORNEO', fijado, automatico: true,
    fechaPublicacion: '2026-12-01T10:00:00', venceEl: null, enlace: '/campeonatos/5', vigente: true
  });

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [ComunicadosInicio],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    fixture = TestBed.createComponent(ComunicadosInicio);
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  });

  afterEach(() => httpMock.verify());

  it('muestra 3 comunicados y despliega el resto', async () => {
    httpMock.expectOne('http://localhost:8080/api/comunicados').flush([
      comunicado(1, '🏆 Los Halcones FC es campeón', true), comunicado(2, 'Uno'), comunicado(3, 'Dos'), comunicado(4, 'Tres')
    ]);
    await fixture.whenStable();
    const html = fixture.nativeElement as HTMLElement;

    expect(html.querySelectorAll('.comunicado').length).toBe(3);
    expect(html.querySelector('.pin')?.textContent).toContain('Fijado');
    fixture.componentInstance.verTodos.set(true);
    await fixture.whenStable();
    expect(html.querySelectorAll('.comunicado').length).toBe(4);
  });

  it('sin comunicados no ocupa espacio en la portada', async () => {
    httpMock.expectOne('http://localhost:8080/api/comunicados').flush([]);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).querySelector('.comunicados')).toBeNull();
  });

  it('separa la ruta y los parámetros del enlace', () => {
    const c = fixture.componentInstance;
    expect(c.ruta('/reservar?cancha=2')).toBe('/reservar');
    expect(c.parametros('/reservar?cancha=2')).toEqual({ cancha: '2' });
    httpMock.expectOne('http://localhost:8080/api/comunicados').flush([]);
  });
});