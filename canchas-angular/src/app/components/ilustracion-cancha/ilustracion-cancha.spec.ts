import { ComponentFixture, TestBed } from '@angular/core/testing';
import { IlustracionCancha } from './ilustracion-cancha';

describe('IlustracionCancha', () => {
  let fixture: ComponentFixture<IlustracionCancha>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({ imports: [IlustracionCancha] }).compileComponents();
    fixture = TestBed.createComponent(IlustracionCancha);
  });

  it('grass natural usa el verde oscuro y una cancha techada dibuja el techo', async () => {
    fixture.componentRef.setInput('tipoGrass', 'Grass natural');
    fixture.componentRef.setInput('nombre', 'Matute');
    await fixture.whenStable();
    expect(fixture.componentInstance.base()).toBe('#3d7f2f');
    expect((fixture.nativeElement as HTMLElement).querySelector('path')).toBeNull();

    fixture.componentRef.setInput('tipoGrass', 'Sintético');
    fixture.componentRef.setInput('nombre', 'Fulbito Techado');
    await fixture.whenStable();
    expect(fixture.componentInstance.base()).toBe('#1f9d4c');
    expect((fixture.nativeElement as HTMLElement).querySelector('path')).not.toBeNull();
  });

  it('con foto muestra la foto y, si no carga, vuelve a la ilustración', async () => {
    fixture.componentRef.setInput('imagenUrl', 'https://ejemplo.com/cancha.jpg');
    await fixture.whenStable();
    const html = fixture.nativeElement as HTMLElement;
    expect(html.querySelector('img')).not.toBeNull();

    fixture.componentInstance.fotoRota.set(true);
    await fixture.whenStable();
    expect(html.querySelector('img')).toBeNull();
    expect(html.querySelector('svg')).not.toBeNull();
  });
});