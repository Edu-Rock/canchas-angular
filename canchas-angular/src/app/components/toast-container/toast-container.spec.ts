import { ComponentFixture, TestBed } from '@angular/core/testing';
import { ToastContainer } from './toast-container';
import { ToastService } from '../../services/toast.service';

describe('ToastContainer', () => {
  let fixture: ComponentFixture<ToastContainer>;
  let service: ToastService;

  beforeEach(async () => {
    await TestBed.configureTestingModule({ imports: [ToastContainer] }).compileComponents();
    fixture = TestBed.createComponent(ToastContainer);
    service = TestBed.inject(ToastService);
  });

  it('dibuja cada toast con su tipo y lo cierra con el botón', async () => {
    service.error('Horario no disponible', 'Ese horario ya fue reservado.');
    await fixture.whenStable();
    const html = fixture.nativeElement as HTMLElement;
    const toast = html.querySelector('.toast.error');
    expect(toast?.textContent).toContain('Horario no disponible');
    expect(toast?.getAttribute('role')).toBe('alert');

    (html.querySelector('.cerrar') as HTMLButtonElement).click();
    await fixture.whenStable();
    expect(html.querySelector('.toast')).toBeNull();
  });
});