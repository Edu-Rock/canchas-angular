import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { Router, provideRouter } from '@angular/router';
import { Login } from './login';

describe('Login', () => {
  let fixture: ComponentFixture<Login>;
  let component: Login;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/auth/login';

  beforeEach(async () => {
    localStorage.clear();
    await TestBed.configureTestingModule({
      imports: [Login],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();

    fixture = TestBed.createComponent(Login);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
    await fixture.whenStable();
  });

  afterEach(() => {
    httpMock.verify();
    localStorage.clear();
  });

  it('no envía nada si el formulario está vacío', () => {
    component.onSubmit();
    httpMock.expectNone(url);
    expect(component.invalido('username')).toBe(true);
  });

  it('con credenciales correctas navega a /admin', () => {
    const navegar = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    component.form.setValue({ username: 'admin', password: 'clave' });

    component.onSubmit();
    httpMock.expectOne(url).flush({ token: 't', tipo: 'Bearer', expiraEnSegundos: 3600 });

    expect(navegar).toHaveBeenCalledWith('/admin');
  });

  it('con credenciales incorrectas muestra el mensaje del backend', async () => {
    component.form.setValue({ username: 'admin', password: 'mala' });

    component.onSubmit();
    httpMock.expectOne(url).flush(
      { status: 401, mensaje: 'Usuario o contrasena incorrectos' },
      { status: 401, statusText: 'Unauthorized' }
    );
    await fixture.whenStable();

    const html = fixture.nativeElement as HTMLElement;
    expect(html.querySelector('.error')?.textContent).toContain('Usuario o contrasena incorrectos');
  });
});
