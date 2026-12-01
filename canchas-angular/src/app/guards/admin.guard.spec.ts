import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ActivatedRouteSnapshot, RouterStateSnapshot, UrlTree, provideRouter } from '@angular/router';
import { adminGuard } from './admin.guard';
import { AuthService } from '../services/auth.service';
import { TokenResponse } from '../models/auth';

describe('adminGuard', () => {
  const API = 'http://localhost:8080/api';

  const ejecutar = (url: string) =>
    TestBed.runInInjectionContext(() =>
      adminGuard({} as ActivatedRouteSnapshot, { url } as RouterStateSnapshot)
    );

  function entrarConGoogle(rol: 'CLIENTE' | 'ADMIN'): void {
    TestBed.inject(AuthService).loginConGoogle('id-token-google').subscribe();
    const respuesta: TokenResponse = {
      token: 't', tipo: 'Bearer', expiraEnSegundos: 3600, rol, nombre: 'Ana', email: 'ana@gmail.com', foto: null
    };
    TestBed.inject(HttpTestingController).expectOne(`${API}/auth/google`).flush(respuesta);
  }

  beforeEach(() => {
    localStorage.clear();
    TestBed.configureTestingModule({
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    });
  });

  afterEach(() => localStorage.clear());

  it('sin sesión redirige a /login con returnUrl', () => {
    const resultado = ejecutar('/admin/reportes');
    expect((resultado as UrlTree).toString()).toBe('/login?returnUrl=%2Fadmin%2Freportes');
  });

  it('un CLIENTE no entra: va a Mis reservas', () => {
    entrarConGoogle('CLIENTE');
    const resultado = ejecutar('/admin');
    expect(resultado instanceof UrlTree).toBe(true);
    expect((resultado as UrlTree).toString()).toBe('/mis-reservas');
  });

  it('un Gmail ADMIN sí entra', () => {
    entrarConGoogle('ADMIN');
    expect(ejecutar('/admin')).toBe(true);
  });
});