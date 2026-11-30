import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { CanchasList } from './canchas-list';
import { Cancha } from '../../models/cancha';
import { PageResponse } from '../../models/page-response';

describe('CanchasList', () => {
  let fixture: ComponentFixture<CanchasList>;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/canchas';

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [CanchasList],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();

    fixture = TestBed.createComponent(CanchasList);
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges(); // dispara ngOnInit → GET /api/canchas
  });

  afterEach(() => httpMock.verify());

  it('muestra las canchas que llegan en "contenido"', async () => {
    const respuesta: PageResponse<Cancha> = {
      contenido: [
        { id: 1, nombre: 'Cancha Norte', tipoGrass: 'SINTETICO', precioHora: 80, estado: 'DISPONIBLE' },
        { id: 2, nombre: 'Cancha Sur', tipoGrass: 'NATURAL', precioHora: 100, estado: 'MANTENIMIENTO' }
      ],
      pagina: 0,
      tamanio: 10,
      totalElementos: 2,
      totalPaginas: 1
    };

    httpMock.expectOne((req) => req.url === url).flush(respuesta);
    await fixture.whenStable();

    const html = fixture.nativeElement as HTMLElement;
    expect(html.querySelectorAll('.cancha-card').length).toBe(2);
    expect(html.textContent).toContain('Cancha Norte');
    expect(html.textContent).toContain('Total de canchas: 2');
  });

  it('muestra un mensaje si el backend no responde', async () => {
    httpMock.expectOne((req) => req.url === url).error(new ProgressEvent('error'), { status: 0 });
    await fixture.whenStable();

    const html = fixture.nativeElement as HTMLElement;
    expect(html.querySelector('.error')?.textContent).toContain('puerto 8080');
  });
});
