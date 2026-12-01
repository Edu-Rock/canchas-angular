import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { InscripcionCampeonato } from './inscripcion-campeonato';
import { AuthService } from '../../services/auth.service';
import { Campeonato } from '../../models/campeonato';

describe('InscripcionCampeonato', () => {
  let fixture: ComponentFixture<InscripcionCampeonato>;
  let component: InscripcionCampeonato;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api';

  const campeonato = (modo: 'APROBACION' | 'DIRECTA'): Campeonato => ({
    id: 3, nombre: 'Copa Verano', fechaInicio: '2099-01-10', fechaFin: null, premio: null,
    estado: 'INSCRIPCIONES', campeon: null, modoInscripcion: modo
  });

  async function iniciar(conGoogle: boolean, modo: 'APROBACION' | 'DIRECTA' = 'APROBACION') {
    localStorage.clear();
    await TestBed.configureTestingModule({
      imports: [InscripcionCampeonato],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    httpMock = TestBed.inject(HttpTestingController);
    if (conGoogle) {
      TestBed.inject(AuthService).loginConGoogle('id-token').subscribe();
      httpMock.expectOne(`${API}/auth/google`).flush({ token: 't', tipo: 'Bearer', expiraEnSegundos: 3600,
        rol: 'CLIENTE', nombre: 'Ana', email: 'ana@gmail.com', foto: null });
    }
    fixture = TestBed.createComponent(InscripcionCampeonato);
    component = fixture.componentInstance;
    fixture.componentRef.setInput('campeonato', campeonato(modo));
    fixture.componentRef.setInput('equiposInscritos', 4);
    fixture.detectChanges();
    if (conGoogle) {
      httpMock.expectOne(`${API}/mis-inscripciones`).flush([]);
    }
    await fixture.whenStable();
  }

  afterEach(() => {
    httpMock.verify();
    localStorage.clear();
  });

  it('sin sesión invita a entrar con Google', async () => {
    await iniciar(false);
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Inicia sesión con tu cuenta de Google');
  });

  it('envía equipo, teléfono y solo los jugadores con nombre', async () => {
    await iniciar(true, 'DIRECTA');
    const inscrito = vi.fn();
    component.equipoInscrito.subscribe(inscrito);
    component.form.patchValue({ nombreEquipo: ' Los Halcones ', telefono: '987654321' });
    component.jugadores.at(0).setValue({ nombre: 'Juan', numeroCamiseta: 10 });

    component.enviar();
    const req = httpMock.expectOne(`${API}/mis-inscripciones`);
    expect(req.request.body).toEqual({
      idCampeonato: 3, nombreEquipo: 'Los Halcones', telefono: '987654321',
      jugadores: [{ nombre: 'Juan', numeroCamiseta: 10 }]
    });
    req.flush({ id: 1, idCampeonato: 3, campeonatoNombre: 'Copa Verano', nombreEquipo: 'Los Halcones', delegado: 'Ana',
      telefono: '987654321', correo: 'ana@gmail.com', jugadores: [], estado: 'APROBADA', motivoRechazo: null, idEquipo: 9,
      fechaSolicitud: '2026-12-01T10:00:00', fechaRespuesta: null });

    expect(inscrito).toHaveBeenCalled();
    expect(component.activa()).toBe(true);
  });

  it('una solicitud pendiente se muestra y no deja enviar otra', async () => {
    await iniciar(true);
    component.misSolicitudes.set([{ id: 2, idCampeonato: 3, campeonatoNombre: 'Copa Verano', nombreEquipo: 'Los Halcones',
      delegado: 'Ana', telefono: null, correo: 'ana@gmail.com', jugadores: [], estado: 'PENDIENTE', motivoRechazo: null,
      idEquipo: null, fechaSolicitud: '2026-12-01T10:00:00', fechaRespuesta: null }]);
    await fixture.whenStable();
    const html = fixture.nativeElement as HTMLElement;
    expect(html.textContent).toContain('Pendiente de aprobación');
    expect(html.querySelector('button.principal')).toBeNull();
  });
});