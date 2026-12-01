import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { AdminReportes } from './admin-reportes';
import { Reporte } from '../../models/reporte';

describe('AdminReportes', () => {
  let fixture: ComponentFixture<AdminReportes>;
  let component: AdminReportes;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/reportes/resumen';

  const reporte: Reporte = {
    desde: '2026-11-01', hasta: '2026-11-30',
    indicadores: { ingresos: 1250.5, reservas: 12, horasReservadas: 18, ocupacion: 10, ticketPromedio: 104.21, canceladas: 2, tasaCancelacion: 14.29 },
    ingresosPorMes: [{ mes: '2026-11', ingresos: 1250.5, reservas: 12 }],
    porCancha: [{ idCancha: 1, cancha: 'Norte', reservas: 12, horas: 18, ingresos: 1250.5, ocupacion: 20 }],
    mapaCalor: { dias: ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'], horas: [8, 9],
      valores: [[0, 1], [0, 0], [0, 0], [0, 0], [2, 0], [0, 0], [0, 0]], maximo: 2 },
    clientesFrecuentes: [{ nombre: 'Ana', telefono: '999', reservas: 3, horas: 4, gasto: 320 }]
  };

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [AdminReportes],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    fixture = TestBed.createComponent(AdminReportes);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  });

  afterEach(() => httpMock.verify());

  it('al abrir consulta el mes actual y muestra los indicadores', async () => {
    const req = httpMock.expectOne((r) => r.url === url);
    const desde = req.request.params.get('desde') ?? '';
    expect(desde.endsWith('-01')).toBe(true);
    req.flush(reporte);
    await fixture.whenStable();

    const html = fixture.nativeElement as HTMLElement;
    expect(html.querySelector('.kpi.destacado')?.textContent).toContain('1,250.5');
    expect(html.textContent).toContain('Nov 2026');
    expect(html.querySelectorAll('.celda').length).toBe(14);
    expect(html.textContent).toContain('Ana');
  });

  it('calcula el mes pasado y valida el rango personalizado', () => {
    httpMock.expectOne((r) => r.url === url).flush(reporte);
    component.elegir('mesPasado');
    const req = httpMock.expectOne((r) => r.url === url);
    expect(req.request.params.get('hasta')! < req.request.params.get('desde')!).toBe(false);
    req.flush(reporte);

    component.desde = '2026-11-30';
    component.hasta = '2026-11-01';
    component.consultar();
    httpMock.expectNone((r) => r.url === url);
    expect(component.errorMessage()).toContain('rango válido');
  });

  it('intensidad del mapa de calor según el máximo', () => {
    httpMock.expectOne((r) => r.url === url).flush(reporte);
    expect(component.intensidad(0)).toBe(0);
    expect(component.intensidad(2)).toBe(1);
    expect(component.intensidad(1)).toBe(0.5);
  });

  it('separa los ingresos por medio de pago con su porcentaje', async () => {
    httpMock.expectOne((r) => r.url === url).flush({
      ...reporte,
      porMetodo: [
        { metodo: 'YAPE', reservas: 6, ingresos: 600 },
        { metodo: 'EFECTIVO', reservas: 4, ingresos: 300 },
        { metodo: 'POR_COBRAR', reservas: 2, ingresos: 100 }
      ]
    });
    await fixture.whenStable();

    expect(component.porMetodo().map((m) => m.porcentaje)).toEqual([60, 30, 10]);
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Yape (en línea)');
  });
});