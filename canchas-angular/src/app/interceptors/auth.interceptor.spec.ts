import { TestBed } from '@angular/core/testing';
import { HttpClient, provideHttpClient, withInterceptors } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { Router, provideRouter } from '@angular/router';
import { authInterceptor } from './auth.interceptor';
import { AuthService } from '../services/auth.service';
import { ToastService } from '../services/toast.service';

describe('authInterceptor', () => {
  let http: HttpClient;
  let httpMock: HttpTestingController;
  let auth: AuthService;
  const API = 'http://localhost:8080/api';

  function iniciarSesion(): void {
    auth.login({ username: 'admin', password: 'clave' }).subscribe();
    httpMock.expectOne(`${API}/auth/login`).flush({ token: 'mi-token', tipo: 'Bearer', expiraEnSegundos: 3600 });
  }

  beforeEach(() => {
    localStorage.clear();
    TestBed.configureTestingModule({
      providers: [
        provideRouter([]),
        provideHttpClient(withInterceptors([authInterceptor])),
        provideHttpClientTesting()
      ]
    });
    http = TestBed.inject(HttpClient);
    httpMock = TestBed.inject(HttpTestingController);
    auth = TestBed.inject(AuthService);
  });

  afterEach(() => {
    httpMock.verify();
    localStorage.clear();
  });

  it('agrega "Authorization: Bearer" cuando hay sesión', () => {
    iniciarSesion();
    http.post(`${API}/canchas`, {}).subscribe();
    const req = httpMock.expectOne(`${API}/canchas`);
    expect(req.request.headers.get('Authorization')).toBe('Bearer mi-token');
    req.flush({});
  });

  it('no agrega el header si no hay sesión', () => {
    http.get(`${API}/canchas`).subscribe();
    const req = httpMock.expectOne(`${API}/canchas`);
    expect(req.request.headers.has('Authorization')).toBe(false);
    req.flush({});
  });

  it('ante un 401 cierra la sesión y manda al login', () => {
    iniciarSesion();
    const router = TestBed.inject(Router);
    const navegar = vi.spyOn(router, 'navigate').mockResolvedValue(true);

    http.delete(`${API}/canchas/1`).subscribe({ error: () => undefined });
    httpMock.expectOne(`${API}/canchas/1`).flush(null, { status: 401, statusText: 'Unauthorized' });

    expect(auth.autenticado()).toBe(false);
    expect(navegar).toHaveBeenCalledWith(['/login'], expect.anything());
    expect(TestBed.inject(ToastService).toasts()[0].titulo).toBe('Tu sesión expiró');
  });

  it('sin conexión con el backend muestra un toast de error', () => {
    http.get(`${API}/canchas`).subscribe({ error: () => undefined });
    httpMock.expectOne(`${API}/canchas`).error(new ProgressEvent('error'), { status: 0 });
    expect(TestBed.inject(ToastService).toasts()[0].titulo).toBe('Sin conexión con el servidor');
  });

  it('ante un 403 avisa que la cuenta no tiene permiso (sin cerrar la sesión)', () => {
    iniciarSesion();
    http.get(`${API}/reportes/resumen`).subscribe({ error: () => undefined });
    httpMock.expectOne(`${API}/reportes/resumen`).flush(null, { status: 403, statusText: 'Forbidden' });

    expect(auth.autenticado()).toBe(true);
    expect(TestBed.inject(ToastService).toasts()[0].titulo).toBe('No tienes permiso para esta acción');
  });
});