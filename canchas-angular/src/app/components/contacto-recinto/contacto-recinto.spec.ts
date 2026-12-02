import { ComponentFixture, TestBed } from '@angular/core/testing';
import { ContactoRecinto } from './contacto-recinto';

describe('ContactoRecinto', () => {
  let fixture: ComponentFixture<ContactoRecinto>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({ imports: [ContactoRecinto] }).compileComponents();
    fixture = TestBed.createComponent(ContactoRecinto);
    fixture.detectChanges();
  });

  it('muestra llamada, correo y ubicación con sus enlaces', () => {
    const el: HTMLElement = fixture.nativeElement;
    expect(el.querySelector('#contacto')).not.toBeNull();
    expect(el.querySelector('a.telefono')?.getAttribute('href')).toMatch(/^tel:/);
    expect(el.querySelector('a.correo')?.getAttribute('href')).toMatch(/^mailto:/);
    expect(el.querySelector('a.mapa')?.getAttribute('href')).toContain('google.com/maps');
  });

  it('el enlace de ubicación se abre en otra pestaña', () => {
    const mapa: HTMLAnchorElement | null = fixture.nativeElement.querySelector('a.mapa');
    expect(mapa?.target).toBe('_blank');
    expect(mapa?.rel).toBe('noopener');
  });
});
