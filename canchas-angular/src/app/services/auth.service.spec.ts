import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { AuthService } from './auth.service';
import { TokenResponse } from '../models/auth';

describe('AuthService', () => {
  let service: AuthService;
  let httpMock: HttpTestingController;

  beforeEach(() => {
    localStorage.clear();
    TestBed.configureTestingModule({
      providers: [provideHttpClient(), provideHttpClientTesting()]
    });
    service = TestBed.inject(AuthService);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    httpMock.verify();
    localStorage.clear();
  });

  it('empieza sin sesión', () => {
    expect(service.autenticado()).toBe(false);
    expect(service.obtenerToken()).toBeNull();
  });

  it('login guarda el token y marca la sesión como iniciada', () => {
    const respuesta: TokenResponse = { token: 'abc.def.ghi', tipo: 'Bearer', expiraEnSegundos: 7200 };

    service.login({ username: 'admin', password: 'clave' }).subscribe();
    const req = httpMock.expectOne('http://localhost:8080/api/auth/login');
    expect(req.request.method).toBe('POST');
    expect(req.request.body).toEqual({ username: 'admin', password: 'clave' });
    req.flush(respuesta);

    expect(service.autenticado()).toBe(true);
    expect(service.obtenerToken()).toBe('abc.def.ghi');
  });

  it('logout borra la sesión', () => {
    service.login({ username: 'admin', password: 'clave' }).subscribe();
    httpMock.expectOne('http://localhost:8080/api/auth/login')
      .flush({ token: 't', tipo: 'Bearer', expiraEnSegundos: 60 });

    service.logout();

    expect(service.autenticado()).toBe(false);
    expect(localStorage.getItem('canchas_token')).toBeNull();
  });

  it('login con usuario y clave queda como ADMIN aunque el backend no envíe rol', () => {
    service.login({ username: 'admin', password: 'clave' }).subscribe();
    httpMock.expectOne('http://localhost:8080/api/auth/login')
      .flush({ token: 't', tipo: 'Bearer', expiraEnSegundos: 60 });

    expect(service.esAdmin()).toBe(true);
    expect(service.usuario()?.nombre).toBe('Administrador');
  });

  it('loginConGoogle envía el ID token y guarda nombre, foto y rol CLIENTE', () => {
    service.loginConGoogle('id-token-google').subscribe();
    const req = httpMock.expectOne('http://localhost:8080/api/auth/google');
    expect(req.request.body).toEqual({ idToken: 'id-token-google' });
    req.flush({ token: 't', tipo: 'Bearer', expiraEnSegundos: 3600, rol: 'CLIENTE', nombre: 'Ana Pérez',
      email: 'ana@gmail.com', foto: 'https://foto' });

    expect(service.esCliente()).toBe(true);
    expect(service.esAdmin()).toBe(false);
    expect(service.usuario()).toEqual({ rol: 'CLIENTE', nombre: 'Ana Pérez', email: 'ana@gmail.com', foto: 'https://foto' });
    expect(JSON.parse(localStorage.getItem('canchas_usuario') ?? '{}').rol).toBe('CLIENTE');
  });
});