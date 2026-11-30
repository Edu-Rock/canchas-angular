import { TestBed } from '@angular/core/testing';
import { ToastService } from './toast.service';

describe('ToastService', () => {
  let service: ToastService;

  beforeEach(() => {
    vi.useFakeTimers();
    TestBed.configureTestingModule({});
    service = TestBed.inject(ToastService);
  });

  afterEach(() => vi.useRealTimers());

  it('los toasts de éxito se cierran solos a los 4 segundos', () => {
    service.exito('Cancha creada');
    expect(service.toasts().length).toBe(1);
    vi.advanceTimersByTime(3999);
    expect(service.toasts().length).toBe(1);
    vi.advanceTimersByTime(1);
    expect(service.toasts().length).toBe(0);
  });

  it('los errores no se cierran solos', () => {
    service.error('Horario no disponible');
    vi.advanceTimersByTime(60000);
    expect(service.toasts().length).toBe(1);
    service.cerrar(service.toasts()[0].id);
    expect(service.toasts().length).toBe(0);
  });

  it('muestra como máximo 3 y descarta el más antiguo', () => {
    service.info('1');
    service.info('2');
    service.info('3');
    service.info('4');
    expect(service.toasts().map((t) => t.titulo)).toEqual(['2', '3', '4']);
  });

  it('no repite un toast idéntico que ya está visible', () => {
    service.error('Sin conexión con el servidor');
    service.error('Sin conexión con el servidor');
    expect(service.toasts().length).toBe(1);
  });

  it('al pausar deja de contar y al reanudar sigue con el tiempo restante', () => {
    service.exito('Guardado');
    const id = service.toasts()[0].id;
    vi.advanceTimersByTime(3000);
    service.pausar(id);
    vi.advanceTimersByTime(10000);
    expect(service.toasts().length).toBe(1);
    service.reanudar(id);
    vi.advanceTimersByTime(1000);
    expect(service.toasts().length).toBe(0);
  });
});