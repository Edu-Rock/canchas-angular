import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { BotonWhatsapp } from './boton-whatsapp';
import { RECINTO, whatsappConfigurado } from '../../recinto.config';

describe('BotonWhatsapp', () => {
  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [BotonWhatsapp],
      providers: [provideRouter([])]
    }).compileComponents();
  });

  it('aparece solo si el número del recinto está configurado, y abre wa.me', async () => {
    const fixture = TestBed.createComponent(BotonWhatsapp);
    await fixture.whenStable();
    const enlace: HTMLAnchorElement | null = fixture.nativeElement.querySelector('a.flotante');
    if (whatsappConfigurado(RECINTO.whatsapp)) {
      expect(enlace?.href).toContain('https://wa.me/');
      expect(enlace?.target).toBe('_blank');
    } else {
      expect(enlace).toBeNull();
    }
  });
});
