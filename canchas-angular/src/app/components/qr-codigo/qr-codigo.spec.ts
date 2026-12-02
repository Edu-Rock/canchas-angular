import { TestBed } from '@angular/core/testing';
import { QrCodigo } from './qr-codigo';

describe('QrCodigo', () => {
  it('dibuja el QR como SVG con su etiqueta accesible', async () => {
    TestBed.configureTestingModule({ imports: [QrCodigo] });
    const fixture = TestBed.createComponent(QrCodigo);
    fixture.componentRef.setInput('texto', 'https://canchas.onrender.com/admin/check-in?codigo=CG-7KX9M2');
    fixture.componentRef.setInput('etiqueta', 'QR de la reserva CG-7KX9M2');
    fixture.detectChanges();
    await fixture.whenStable();

    const svg = (fixture.nativeElement as HTMLElement).querySelector('svg') as SVGElement;
    expect(svg.getAttribute('aria-label')).toBe('QR de la reserva CG-7KX9M2');
    expect(svg.getAttribute('width')).toBe('140');
    const lado = fixture.componentInstance.qr().lado;
    expect(lado).toBeGreaterThanOrEqual(25); // versión 1 = 21 módulos + margen
    expect(svg.querySelector('path')?.getAttribute('d')?.length).toBeGreaterThan(100);
  });
});
