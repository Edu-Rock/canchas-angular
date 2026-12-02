import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { of, throwError } from 'rxjs';
import { CanchaService } from '../../services/cancha.service';
import { DisponibilidadDia } from '../../models/cancha';
import { CarruselCanchas, aDiapositiva, partirNombre } from './carrusel-canchas';

function dia(parcial: Partial<DisponibilidadDia>): DisponibilidadDia {
  return {
    idCancha: 1, nombre: 'Cancha 1 - Monumental', tipoGrass: 'Sintético', precioHora: 90, estado: 'DISPONIBLE',
    imagenUrl: null, modalidad: 'FUTBOL_7', capacidadJugadores: 14, fecha: '2026-12-01',
    horasTotales: 15, horasReservadas: 3, horasLibres: 8, proximoLibre: '18:00:00', ...parcial
  };
}

describe('partirNombre', () => {
  it('separa el nombre en dos líneas por el guion o por la mitad de las palabras', () => {
    expect(partirNombre('Cancha 1 - Monumental')).toEqual(['CANCHA 1', 'MONUMENTAL']);
    expect(partirNombre('Los Pinos')).toEqual(['LOS', 'PINOS']);
    expect(partirNombre('Principal')).toEqual(['PRINCIPAL', '']);
  });
});

describe('aDiapositiva', () => {
  it('describe precio, horas libres y próximo horario de una cancha disponible', () => {
    const d = aDiapositiva(dia({}));
    expect(d.lugar).toBe('Fútbol 7 · Sintético');
    expect(d.descripcion).toContain('S/ 90 por hora');
    expect(d.descripcion).toContain('8 horas libres');
    expect(d.descripcion).toContain('18:00');
    expect(d.disponible).toBe(true);
  });

  it('avisa cuando la cancha está en mantenimiento y no permite reservarla', () => {
    const d = aDiapositiva(dia({ estado: 'MANTENIMIENTO', horasLibres: 0, proximoLibre: null }));
    expect(d.descripcion).toContain('mantenimiento');
    expect(d.disponible).toBe(false);
  });
});

describe('CarruselCanchas', () => {
  let fixture: ComponentFixture<CarruselCanchas>;
  let component: CarruselCanchas;

  async function crear(datos: DisponibilidadDia[] | 'error') {
    const servicio = {
      disponibilidadDia: () => (datos === 'error' ? throwError(() => new Error('sin conexión')) : of(datos))
    };
    await TestBed.configureTestingModule({
      imports: [CarruselCanchas],
      providers: [provideRouter([]), { provide: CanchaService, useValue: servicio }]
    }).compileComponents();
    fixture = TestBed.createComponent(CarruselCanchas);
    component = fixture.componentInstance;
    fixture.detectChanges();
    await fixture.whenStable();
  }

  afterEach(() => fixture?.destroy());

  it('muestra una tarjeta por cancha, con las disponibles primero y sin las inactivas', async () => {
    await crear([
      dia({ idCancha: 1, nombre: 'Cancha A', estado: 'MANTENIMIENTO' }),
      dia({ idCancha: 2, nombre: 'Cancha B' }),
      dia({ idCancha: 3, nombre: 'Cancha C', estado: 'INACTIVA' })
    ]);
    const el: HTMLElement = fixture.nativeElement;
    expect(el.querySelectorAll('.tarjeta').length).toBe(2);
    expect(component.actual().nombre).toBe('Cancha B');
    expect(el.querySelector('.titulo-1')?.textContent).toContain('CANCHA');
    expect(el.querySelector('a.reservar')?.getAttribute('href')).toContain('cancha=2');
  });

  it('las flechas avanzan y retroceden entre canchas', async () => {
    await crear([dia({ idCancha: 1, nombre: 'Uno' }), dia({ idCancha: 2, nombre: 'Dos' }), dia({ idCancha: 3, nombre: 'Tres' })]);
    expect(component.actual().nombre).toBe('Uno');
    component.siguiente();
    expect(component.actual().nombre).toBe('Dos');
    component.siguiente();
    expect(component.actual().nombre).toBe('Tres');
    component.anterior();
    expect(component.actual().nombre).toBe('Dos');
    component.irA(0);
    expect(component.actual().nombre).toBe('Uno');
  });

  it('la cancha activa ocupa todo el escenario y las demás quedan como miniaturas', async () => {
    await crear([dia({ idCancha: 1 }), dia({ idCancha: 2 })]);
    component.ancho.set(1200);
    component.alto.set(620);
    const [activa, miniatura] = component.cajas();
    expect(activa).toMatchObject({ x: 0, y: 0, w: 1200, h: 620, z: 20 });
    expect(miniatura.w).toBeLessThan(300);
    expect(miniatura.x).toBeGreaterThan(600);
  });

  it('si la API falla no muestra el carrusel', async () => {
    await crear('error');
    expect(fixture.nativeElement.querySelector('.carrusel')).toBeNull();
  });
});
