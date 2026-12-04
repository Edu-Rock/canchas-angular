import { ComponentFixture, TestBed } from '@angular/core/testing';
import { FiltrosCanchas } from './filtros-canchas';
import { Cancha, FILTRO_VACIO, filtrarCanchas } from '../../models/cancha';

describe('FiltrosCanchas', () => {
  const canchas: Cancha[] = [
    { id: 1, nombre: 'Norte', tipoGrass: 'Sintético', precioHora: 80, estado: 'DISPONIBLE', modalidad: 'FUTBOL_7',
      servicios: ['BANOS', 'ILUMINACION', 'TECHADA'] },
    { id: 2, nombre: 'Sur', tipoGrass: 'sintético', precioHora: 60, estado: 'DISPONIBLE', modalidad: 'FUTBOL_5',
      servicios: ['BANOS'] },
    { id: 3, nombre: 'Este', tipoGrass: 'Natural', precioHora: 120, estado: 'DISPONIBLE', modalidad: 'FUTBOL_11' }
  ];

  let fixture: ComponentFixture<FiltrosCanchas>;
  let component: FiltrosCanchas;

  beforeEach(() => {
    TestBed.configureTestingModule({ imports: [FiltrosCanchas] });
    fixture = TestBed.createComponent(FiltrosCanchas);
    component = fixture.componentInstance;
    fixture.componentRef.setInput('canchas', canchas);
    fixture.detectChanges();
  });

  it('ofrece solo los formatos y superficies que existen', () => {
    expect(component.formatos().map((m) => m.etiqueta)).toEqual(['Fútbol 5', 'Fútbol 7', 'Fútbol 11']);
    expect(component.superficies()).toEqual(['Natural', 'Sintético']);
  });

  it('combina formato, superficie, precio máximo y servicios', () => {
    expect(filtrarCanchas(canchas, { ...FILTRO_VACIO, superficie: 'Sintético' }).map((c) => c.id)).toEqual([1, 2]);
    expect(filtrarCanchas(canchas, { ...FILTRO_VACIO, precioMaximo: 80 }).map((c) => c.id)).toEqual([1, 2]);
    expect(filtrarCanchas(canchas, { ...FILTRO_VACIO, servicios: ['BANOS', 'TECHADA'] }).map((c) => c.id)).toEqual([1]);
    expect(filtrarCanchas(canchas, { ...FILTRO_VACIO, modalidad: 'FUTBOL_11', precioMaximo: 100 })).toEqual([]);
  });

  it('marcar un servicio actualiza el filtro y "Quitar filtros" lo limpia', () => {
    component.alternarServicio('ILUMINACION');
    expect(component.filtro().servicios).toEqual(['ILUMINACION']);
    fixture.detectChanges();
    const limpiar = (fixture.nativeElement as HTMLElement).querySelector('button.limpiar') as HTMLButtonElement;
    limpiar.click();
    expect(component.filtro()).toEqual(FILTRO_VACIO);
  });
});
