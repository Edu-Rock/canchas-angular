import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { PiePagina } from './pie-pagina';

describe('PiePagina', () => {
  function crear() {
    TestBed.configureTestingModule({ imports: [PiePagina], providers: [provideRouter([])] });
    const fixture = TestBed.createComponent(PiePagina);
    fixture.detectChanges();
    return fixture;
  }

  it('dibuja 24 burbujas, siempre en las mismas posiciones', () => {
    const fixture = crear();
    const html = fixture.nativeElement as HTMLElement;
    expect(html.querySelectorAll('.burbuja').length).toBe(24);
    expect(fixture.componentInstance.burbujas).toEqual(TestBed.createComponent(PiePagina).componentInstance.burbujas);
  });

  it('enlaza las secciones del sitio y muestra los datos del recinto', () => {
    const html = crear().nativeElement as HTMLElement;
    const enlaces = [...html.querySelectorAll('a')].map((a) => a.getAttribute('href'));
    expect(enlaces).toContain('/canchas');
    expect(enlaces).toContain('/reservar');
    expect(enlaces).toContain('/#contacto');
    expect(html.textContent).toContain('Puente Piedra 123');
    expect(html.textContent).toContain('ODS 9');
  });
});
