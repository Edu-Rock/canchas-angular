import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { provideHttpClientTesting } from '@angular/common/http/testing';
import { Admin } from './admin';

describe('Admin (panel)', () => {
  beforeEach(() => {
    localStorage.setItem('canchas_token', 'x.y.z');
    localStorage.setItem('canchas_token_expira', String(Date.now() + 3_600_000));
    localStorage.setItem('canchas_usuario', JSON.stringify({ rol: 'ADMIN', nombre: 'Eduardo Rodríguez', email: null, foto: null }));
    TestBed.configureTestingModule({
      imports: [Admin],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    });
  });

  afterEach(() => localStorage.clear());

  it('saluda por el nombre y agrupa las opciones por tema', () => {
    const fixture = TestBed.createComponent(Admin);
    fixture.detectChanges();
    const html = fixture.nativeElement as HTMLElement;

    expect(html.querySelector('.saludo')?.textContent).toContain('Hola, Eduardo.');
    expect([...html.querySelectorAll('.grupo')].map((h) => h.textContent?.trim()))
      .toEqual(['Operación del día', 'Recinto y torneos', 'Análisis']);
    expect(html.querySelectorAll('a.tarjeta').length).toBe(8);
  });

  it('cada tarjeta lleva a su pantalla y explica qué hace', () => {
    const fixture = TestBed.createComponent(Admin);
    fixture.detectChanges();
    const html = fixture.nativeElement as HTMLElement;
    const checkin = [...html.querySelectorAll('a.tarjeta')].find((a) => a.textContent?.includes('Check-in')) as HTMLAnchorElement;

    expect(checkin.getAttribute('href')).toBe('/admin/check-in');
    expect(checkin.textContent).toContain('código del recibo');
  });
});
