import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { ReactiveFormsModule, FormBuilder, Validators } from '@angular/forms';
import { ActivatedRoute, Router, RouterLink } from '@angular/router';
import { CanchaService } from '../../services/cancha.service';
import { CanchaRequest, ESTADOS_CANCHA, EstadoCancha, MODALIDADES, Modalidad, SERVICIOS_CANCHA, ServicioCancha } from '../../models/cancha';
import { ApiError, mensajeDeError } from '../../models/api-error';
import { ToastService } from '../../services/toast.service';

/** Tipos de grass que ofrece la lista desplegable del formulario. */
const TIPOS_GRASS = ['Sintético', 'Sintético FIFA Pro', 'Natural', 'Híbrido'];

type Campo = 'nombre' | 'tipoGrass' | 'precioHora' | 'precioHoraPunta' | 'estado' | 'imagenUrl' | 'modalidad' | 'capacidadJugadores';

/**
 * Formulario reactivo para crear (POST) y editar (PUT) una cancha.
 * - /admin/canchas/nueva       → modo crear
 * - /admin/canchas/:id/editar  → modo editar (carga la cancha con GET)
 * Las validaciones replican las de CanchaRequest.java.
 */
@Component({
  selector: 'app-cancha-form',
  standalone: true,
  imports: [ReactiveFormsModule, RouterLink],
  templateUrl: './cancha-form.html',
  styleUrl: './cancha-form.css'
})
export class CanchaForm implements OnInit {
  private readonly fb = inject(FormBuilder);
  private readonly canchaService = inject(CanchaService);
  private readonly route = inject(ActivatedRoute);
  private readonly router = inject(Router);
  private readonly toast = inject(ToastService);

  readonly estados = ESTADOS_CANCHA;
  readonly modalidades = MODALIDADES;
  readonly serviciosDisponibles = SERVICIOS_CANCHA;

  /**
   * Opciones del tipo de grass. Si una cancha guardada tiene otro valor (ej. "Grass americano"),
   * también aparece, para no perderlo al editarla.
   */
  tiposGrass(): string[] {
    const actual = this.form.controls.tipoGrass.value.trim();
    return actual && !TIPOS_GRASS.includes(actual) ? [...TIPOS_GRASS, actual] : TIPOS_GRASS;
  }

  /** Al elegir modalidad, sugiere la capacidad (ej. Fútbol 7 = 14) si el campo está vacío. */
  sugerirCapacidad(): void {
    const m = MODALIDADES.find((x) => x.valor === this.form.controls.modalidad.value);
    const capacidad = this.form.controls.capacidadJugadores;
    if (m && (capacidad.value === null || String(capacidad.value) === '')) {
      capacidad.setValue(m.jugadores);
    }
  }

  readonly form = this.fb.nonNullable.group({
    nombre: ['', [Validators.required, Validators.maxLength(100)]],
    tipoGrass: ['', [Validators.required, Validators.maxLength(50)]],
    precioHora: [0, [Validators.required, Validators.min(0.01)]],
    // Opcional: precio desde las 18:00 y fines de semana (mejora 2)
    precioHoraPunta: [null as number | null, [Validators.min(0.01)]],
    estado: ['DISPONIBLE' as EstadoCancha, [Validators.required]],
    // Opcionales (tarjetas de disponibilidad)
    modalidad: ['' as Modalidad | ''],
    capacidadJugadores: [null as number | null, [Validators.min(2), Validators.max(30)]],
    imagenUrl: ['', [Validators.maxLength(500), Validators.pattern(/^$|^https?:\/\/.+/)]],
    // Servicios de la cancha (mejora 3)
    servicios: [[] as ServicioCancha[]]
  });

  /** Marca o desmarca un servicio (casillas del formulario). */
  alternarServicio(servicio: ServicioCancha): void {
    const control = this.form.controls.servicios;
    const actuales = control.value;
    control.setValue(actuales.includes(servicio) ? actuales.filter((s) => s !== servicio) : [...actuales, servicio]);
    control.markAsDirty();
  }

  /** id de la cancha en modo edición; null en modo crear. */
  readonly idEditando = signal<number | null>(null);
  readonly cargando = signal(false);
  readonly guardando = signal(false);
  readonly errorMessage = signal('');
  /** Errores por campo que devuelve el backend en un 400 de validación. */
  readonly erroresServidor = signal<Partial<Record<Campo, string>>>({});

  ngOnInit(): void {
    const idParam = this.route.snapshot.paramMap.get('id');
    if (!idParam) {
      return;
    }
    const id = Number(idParam);
    this.idEditando.set(id);
    this.cargando.set(true);
    this.canchaService.obtener(id).subscribe({
      next: (cancha) => {
        this.form.setValue({
          nombre: cancha.nombre,
          tipoGrass: cancha.tipoGrass,
          precioHora: cancha.precioHora,
          precioHoraPunta: cancha.precioHoraPunta ?? null,
          estado: cancha.estado,
          modalidad: cancha.modalidad ?? '',
          capacidadJugadores: cancha.capacidadJugadores ?? null,
          imagenUrl: cancha.imagenUrl ?? '',
          servicios: cancha.servicios ?? []
        });
        this.cargando.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar la cancha.'));
        this.cargando.set(false);
      }
    });
  }

  onSubmit(): void {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }

    const valores = this.form.getRawValue();
    const solicitud: CanchaRequest = {
      nombre: valores.nombre.trim(),
      tipoGrass: valores.tipoGrass.trim(),
      precioHora: Number(valores.precioHora),
      estado: valores.estado,
      modalidad: valores.modalidad || null,
      capacidadJugadores: valores.capacidadJugadores === null || String(valores.capacidadJugadores) === ''
        ? null : Number(valores.capacidadJugadores),
      imagenUrl: valores.imagenUrl.trim() || null,
      precioHoraPunta: valores.precioHoraPunta === null || String(valores.precioHoraPunta) === ''
        ? null : Number(valores.precioHoraPunta),
      servicios: valores.servicios
    };

    this.guardando.set(true);
    this.errorMessage.set('');
    this.erroresServidor.set({});

    const id = this.idEditando();
    const peticion = id === null
      ? this.canchaService.crear(solicitud)
      : this.canchaService.actualizar(id, solicitud);

    peticion.subscribe({
      next: (cancha) => {
        this.toast.exito(id === null ? 'Cancha creada' : 'Cambios guardados', `${cancha.nombre} · S/ ${cancha.precioHora}/h`);
        this.router.navigateByUrl('/admin/canchas');
      },
      error: (err: HttpErrorResponse) => {
        this.guardando.set(false);
        const cuerpo = err.error as Partial<ApiError> | null;
        if (err.status === 400 && cuerpo?.errores) {
          this.erroresServidor.set(cuerpo.errores as Partial<Record<Campo, string>>);
        }
        this.errorMessage.set(mensajeDeError(err, 'No fue posible guardar la cancha.'));
      }
    });
  }

  /** true si el campo fue tocado y no cumple sus validaciones. */
  invalido(campo: Campo): boolean {
    const control = this.form.controls[campo];
    return (control.invalid && control.touched) || !!this.erroresServidor()[campo];
  }

  /** Mensaje a mostrar debajo del campo (primero validación local, luego la del backend). */
  mensaje(campo: Campo): string {
    const errores = this.form.controls[campo].errors;
    if (errores?.['required']) return 'Este campo es obligatorio.';
    if (errores?.['maxlength']) return `Máximo ${errores['maxlength'].requiredLength} caracteres.`;
    if (errores?.['min'] && campo === 'capacidadJugadores') return 'Entre 2 y 30 jugadores.';
    if (errores?.['max']) return 'Entre 2 y 30 jugadores.';
    if (errores?.['pattern']) return 'Debe ser una URL que empiece con http:// o https://';
    if (errores?.['min']) return 'El precio debe ser mayor a 0.';
    return this.erroresServidor()[campo] ?? '';
  }
}