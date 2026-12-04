import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { provideHttpClientTesting } from '@angular/common/http/testing';
import { App } from './app';

describe('App', () => {
  beforeEach(async () => {
    localStorage.clear();
    await TestBed.configureTestingModule({
      imports: [App],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
  });

  it('should create the app', () => {
    const fixture = TestBed.createComponent(App);
    expect(fixture.componentInstance).toBeTruthy();
  });

  it('should render the topbar title', async () => {
    const fixture = TestBed.createComponent(App);
    await fixture.whenStable();
    const compiled = fixture.nativeElement as HTMLElement;
    expect(compiled.querySelector('.topbar')?.textContent).toContain('Gestión de Canchas');
  });

  it('sin sesión muestra "Iniciar sesión"', async () => {
    const fixture = TestBed.createComponent(App);
    await fixture.whenStable();
    const compiled = fixture.nativeElement as HTMLElement;
    expect(compiled.querySelector('.topbar')?.textContent).toContain('Iniciar sesión');
  });

  it('el botón ☰ abre y cierra el menú del celular', async () => {
    const fixture = TestBed.createComponent(App);
    await fixture.whenStable();
    const html = fixture.nativeElement as HTMLElement;
    const boton = html.querySelector('button.hamburguesa') as HTMLButtonElement;
    expect(boton.getAttribute('aria-expanded')).toBe('false');

    boton.click();
    fixture.detectChanges();
    expect(html.querySelector('.topbar')?.classList).toContain('menu-abierto');
    expect(boton.getAttribute('aria-expanded')).toBe('true');
    expect(boton.getAttribute('aria-label')).toBe('Cerrar menú');

    boton.click();
    fixture.detectChanges();
    expect(html.querySelector('.topbar')?.classList).not.toContain('menu-abierto');
  });

  it('elegir una opción del menú lo cierra', async () => {
    const fixture = TestBed.createComponent(App);
    await fixture.whenStable();
    const html = fixture.nativeElement as HTMLElement;
    fixture.componentInstance.alternarMenu();
    fixture.detectChanges();

    (html.querySelector('#menu-principal a') as HTMLAnchorElement).click();
    fixture.detectChanges();
    expect(fixture.componentInstance.menuAbierto()).toBe(false);
  });
});
