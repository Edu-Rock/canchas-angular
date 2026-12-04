import { TestBed } from '@angular/core/testing';
import { ActivatedRoute, Router, convertToParamMap, provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { CanchaForm } from './cancha-form';

describe('CanchaForm', () => {
  const url = 'http://localhost:8080/api/canchas';

  async function crearComponente(id: string | null) {
    await TestBed.configureTestingModule({
      imports: [CanchaForm],
      providers: [
        provideRouter([]),
        provideHttpClient(),
        provideHttpClientTesting(),
        { provide: ActivatedRoute, useValue: { snapshot: { paramMap: convertToParamMap(id ? { id } : {}) } } }
      ]
    }).compileComponents();

    const fixture = TestBed.createComponent(CanchaForm);
    const httpMock = TestBed.inject(HttpTestingController);
    const navegar = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    fixture.detectChanges();
    return { fixture, component: fixture.componentInstance, httpMock, navegar };
  }

  afterEach(() => TestBed.inject(HttpTestingController).verify());

  it('no envía si el formulario está incompleto', async () => {
    const { component, httpMock } = await crearComponente(null);
    component.onSubmit();
    httpMock.expectNone(url);
    expect(component.invalido('nombre')).toBe(true);
    expect(component.mensaje('nombre')).toBe('Este campo es obligatorio.');
  });

  it('modo crear: hace POST y vuelve al listado', async () => {
    const { component, httpMock, navegar } = await crearComponente(null);
    component.form.patchValue({ nombre: ' Cancha Este ', tipoGrass: 'Sintético', precioHora: 90, estado: 'DISPONIBLE' });

    component.onSubmit();
    const req = httpMock.expectOne(url);
    expect(req.request.method).toBe('POST');
    expect(req.request.body).toEqual({ nombre: 'Cancha Este', tipoGrass: 'Sintético', precioHora: 90, estado: 'DISPONIBLE',
      modalidad: null, capacidadJugadores: null, imagenUrl: null, precioHoraPunta: null, servicios: [] });
    req.flush({ id: 3, ...req.request.body }, { status: 201, statusText: 'Created' });

    expect(navegar).toHaveBeenCalledWith('/admin/canchas');
  });

  it('modo editar: carga la cancha y hace PUT', async () => {
    const { component, httpMock, navegar } = await crearComponente('5');
    httpMock.expectOne(`${url}/5`).flush({ id: 5, nombre: 'Cancha 5', tipoGrass: 'Natural', precioHora: 70, estado: 'DISPONIBLE' });
    expect(component.form.getRawValue().nombre).toBe('Cancha 5');

    component.form.patchValue({ estado: 'MANTENIMIENTO' });
    component.onSubmit();
    const req = httpMock.expectOne(`${url}/5`);
    expect(req.request.method).toBe('PUT');
    expect(req.request.body.estado).toBe('MANTENIMIENTO');
    req.flush({ id: 5, ...req.request.body });

    expect(navegar).toHaveBeenCalledWith('/admin/canchas');
  });

  it('muestra los errores de validación que devuelve el backend (400)', async () => {
    const { fixture, component, httpMock } = await crearComponente(null);
    component.form.patchValue({ nombre: 'X', tipoGrass: 'Sintético', precioHora: 90, estado: 'DISPONIBLE' });

    component.onSubmit();
    httpMock.expectOne(url).flush(
      { status: 400, mensaje: 'Hay errores de validacion en la solicitud', errores: { nombre: 'Nombre repetido' } },
      { status: 400, statusText: 'Bad Request' }
    );
    await fixture.whenStable();

    expect(component.mensaje('nombre')).toBe('Nombre repetido');
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Hay errores de validacion');
  });

  it('envía modalidad, capacidad e imagen, y sugiere la capacidad según la modalidad', async () => {
    const { component, httpMock } = await crearComponente(null);
    component.form.patchValue({ nombre: 'Cancha F7', tipoGrass: 'Sintético', precioHora: 80, modalidad: 'FUTBOL_7',
      imagenUrl: 'https://ejemplo.pe/f7.jpg' });
    component.sugerirCapacidad();
    expect(component.form.controls.capacidadJugadores.value).toBe(14);

    component.onSubmit();
    const req = httpMock.expectOne(url);
    expect(req.request.body).toEqual(expect.objectContaining({
      modalidad: 'FUTBOL_7', capacidadJugadores: 14, imagenUrl: 'https://ejemplo.pe/f7.jpg' }));
    req.flush({ id: 9, ...req.request.body });
  });

  it('envía el precio de hora punta cuando se llena (mejora 2)', async () => {
    const { component, httpMock } = await crearComponente(null);
    component.form.patchValue({ nombre: 'Cancha Punta', tipoGrass: 'Sintético', precioHora: 80, precioHoraPunta: 100 });

    component.onSubmit();
    const req = httpMock.expectOne(url);
    expect(req.request.body).toEqual(expect.objectContaining({ precioHora: 80, precioHoraPunta: 100 }));
    req.flush({ id: 10, ...req.request.body });
  });

  it('envía los servicios marcados en las casillas (mejora 3)', async () => {
    const { component, httpMock } = await crearComponente(null);
    component.form.patchValue({ nombre: 'Cancha Full', tipoGrass: 'Sintético', precioHora: 80 });
    component.alternarServicio('BANOS');
    component.alternarServicio('TECHADA');
    component.alternarServicio('BANOS'); // desmarcar

    component.onSubmit();
    const req = httpMock.expectOne(url);
    expect(req.request.body).toEqual(expect.objectContaining({ servicios: ['TECHADA'] }));
    req.flush({ id: 11, ...req.request.body });
  });

  it('el tipo de grass es una lista desplegable con todas las opciones', async () => {
    const { fixture } = await crearComponente(null);
    const select = (fixture.nativeElement as HTMLElement).querySelector('select#tipoGrass') as HTMLSelectElement;
    const opciones = [...select.options].map((o) => o.textContent?.trim());
    expect(opciones).toEqual(['Elige el tipo de grass', 'Sintético', 'Sintético FIFA Pro', 'Natural', 'Híbrido']);
  });

  it('al editar conserva un tipo de grass que no está en la lista', async () => {
    const { component } = await crearComponente(null);
    component.form.patchValue({ tipoGrass: 'Grass americano' });
    expect(component.tiposGrass()).toEqual(['Sintético', 'Sintético FIFA Pro', 'Natural', 'Híbrido', 'Grass americano']);
  });

  it('rechaza una imagen que no es URL', async () => {
    const { component, httpMock } = await crearComponente(null);
    component.form.patchValue({ nombre: 'X', tipoGrass: 'Y', precioHora: 10, imagenUrl: 'foto.jpg' });
    component.onSubmit();
    httpMock.expectNone(url);
    expect(component.mensaje('imagenUrl')).toContain('http');
  });
});