import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { AdminComunicados } from './admin-comunicados';
import { Comunicado } from '../../models/comunicado';

describe('AdminComunicados', () => {
  let fixture: ComponentFixture<AdminComunicados>;
  let component: AdminComunicados;
  let httpMock: HttpTestingController;
  const URL = 'http://localhost:8080/api/comunicados';

  const aviso: Comunicado = {
    id: 1, titulo: 'La Bombonera en mantenimiento', contenido: 'No recibe reservas', tipo: 'CANCHA', fijado: false,
    automatico: true, fechaPublicacion: '2026-12-01T10:00:00', venceEl: null, enlace: '/reservar', vigente: true
  };

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [AdminComunicados],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    fixture = TestBed.createComponent(AdminComunicados);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
    httpMock.expectOne((r) => r.url === `${URL}/todos`).flush({
      contenido: [aviso], pagina: 0, tamanio: 100, totalElementos: 1, totalPaginas: 1
    });
    await fixture.whenStable();
  });

  afterEach(() => httpMock.verify());

  it('lista los avisos automáticos con su etiqueta', () => {
    expect((fixture.nativeElement as HTMLElement).querySelector('.etq.auto')?.textContent).toContain('Automático');
  });

  it('no publica si falta el título o el contenido', () => {
    component.guardar();
    httpMock.expectNone(URL);
    expect(component.invalido('titulo')).toBe(true);
  });

  it('publica con los datos limpios (vacíos → null) y recarga la lista', () => {
    component.form.setValue({ titulo: ' Feriado ', contenido: 'Abrimos de 10 a 20', tipo: 'AVISO', fijado: true, venceEl: '', enlace: '' });
    component.guardar();
    const req = httpMock.expectOne(URL);
    expect(req.request.method).toBe('POST');
    expect(req.request.body).toEqual({ titulo: 'Feriado', contenido: 'Abrimos de 10 a 20', tipo: 'AVISO', fijado: true, venceEl: null, enlace: null });
    req.flush({ ...aviso, id: 2, titulo: 'Feriado', automatico: false });
    httpMock.expectOne((r) => r.url === `${URL}/todos`).flush({ contenido: [], pagina: 0, tamanio: 100, totalElementos: 0, totalPaginas: 0 });
  });

  it('fijar invierte el estado con PATCH', () => {
    component.fijar(aviso);
    const req = httpMock.expectOne(`${URL}/1/fijado`);
    expect(req.request.body).toEqual({ fijado: true });
    req.flush({ ...aviso, fijado: true });
    expect(component.comunicados()[0].fijado).toBe(true);
  });
});