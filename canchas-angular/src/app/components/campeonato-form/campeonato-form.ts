import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { AbstractControl, FormBuilder, ReactiveFormsModule, ValidationErrors, Validators } from '@angular/forms';
import { ActivatedRoute, Router, RouterLink } from '@angular/router';
import { CampeonatoService } from '../../services/campeonato.service';
import { CampeonatoRequest, ESTADOS_CAMPEONATO, EstadoCampeonato, MODOS_INSCRIPCION, ModoInscripcion } from '../../models/campeonato';
import { ApiError, mensajeDeError } from '../../models/api-error';
import { ToastService } from '../../services/toast.service';

type Campo = 'nombre' | 'fechaInicio' | 'fechaFin' | 'premio';

/** La fecha de fin no puede ser anterior a la de inicio (igual que el backend). */
function fechasValidas(grupo: AbstractControl): ValidationErrors | null {
  const inicio = grupo.get('fechaInicio')?.value as string;
  const fin = grupo.get('fechaFin')?.value as string;
  return inicio && fin && fin < inicio ? { fechas: true } : null;
}

/**
 * Crear (/admin/campeonatos/nuevo) o editar (/admin/campeonatos/:id/editar) un campeonato.
 * Al crear, nace en INSCRIPCIONES; el estado solo se puede cambiar al editar.
 */
@Component({
  selector: 'app-campeonato-form',
  standalone: true,
  imports: [ReactiveFormsModule, RouterLink],
  templateUrl: './campeonato-form.html',
  styleUrl: './campeonato-form.css'
})
export class CampeonatoForm implements OnInit {
  private readonly fb = inject(FormBuilder);
  private readonly campeonatoService = inject(CampeonatoService);
  private readonly route = inject(ActivatedRoute);
  private readonly router = inject(Router);
  private readonly toast = inject(ToastService);

  readonly estados = ESTADOS_CAMPEONATO;
  readonly modos = MODOS_INSCRIPCION;

  readonly form = this.fb.nonNullable.group({
    nombre: ['', [Validators.required, Validators.maxLength(150)]],
    fechaInicio: ['', [Validators.required]],
    fechaFin: [''],
    premio: [null as number | null, [Validators.min(0)]],
    estado: ['INSCRIPCIONES' as EstadoCampeonato],
    modoInscripcion: ['APROBACION' as ModoInscripcion]
  }, { validators: fechasValidas });

  readonly idEditando = signal<number | null>(null);
  readonly cargando = signal(false);
  readonly guardando = signal(false);
  readonly errorMessage = signal('');
  readonly erroresServidor = signal<Partial<Record<Campo, string>>>({});

  ngOnInit(): void {
    const idParam = this.route.snapshot.paramMap.get('id');
    if (!idParam) {
      return;
    }
    const id = Number(idParam);
    this.idEditando.set(id);
    this.cargando.set(true);
    this.campeonatoService.obtener(id).subscribe({
      next: (c) => {
        this.form.setValue({
          nombre: c.nombre,
          fechaInicio: c.fechaInicio,
          fechaFin: c.fechaFin ?? '',
          premio: c.premio,
          estado: c.estado,
          modoInscripcion: c.modoInscripcion ?? 'APROBACION'
        });
        this.cargando.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar el campeonato.'));
        this.cargando.set(false);
      }
    });
  }

  onSubmit(): void {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }
    const v = this.form.getRawValue();
    const id = this.idEditando();
    const solicitud: CampeonatoRequest = {
      nombre: v.nombre.trim(),
      fechaInicio: v.fechaInicio,
      fechaFin: v.fechaFin || null,
      premio: v.premio === null || String(v.premio) === '' ? null : Number(v.premio),
      modoInscripcion: v.modoInscripcion,
      ...(id !== null ? { estado: v.estado } : {})
    };

    this.guardando.set(true);
    this.errorMessage.set('');
    this.erroresServidor.set({});
    const peticion = id === null
      ? this.campeonatoService.crear(solicitud)
      : this.campeonatoService.actualizar(id, solicitud);

    peticion.subscribe({
      next: (c) => {
        this.toast.exito(id === null ? 'Campeonato creado' : 'Cambios guardados',
          id === null ? `${c.nombre}: ya puedes inscribir equipos.` : c.nombre);
        this.router.navigate(['/admin/campeonatos', c.id, 'gestion']);
      },
      error: (err: HttpErrorResponse) => {
        this.guardando.set(false);
        const cuerpo = err.error as Partial<ApiError> | null;
        if (err.status === 400 && cuerpo?.errores) {
          this.erroresServidor.set(cuerpo.errores as Partial<Record<Campo, string>>);
        }
        this.errorMessage.set(mensajeDeError(err, 'No fue posible guardar el campeonato.'));
      }
    });
  }

  invalido(campo: Campo): boolean {
    const c = this.form.controls[campo];
    return (c.invalid && c.touched) || !!this.erroresServidor()[campo];
  }

  mensaje(campo: Campo): string {
    const e = this.form.controls[campo].errors;
    if (e?.['required']) return 'Este campo es obligatorio.';
    if (e?.['maxlength']) return `Máximo ${e['maxlength'].requiredLength} caracteres.`;
    if (e?.['min']) return 'No puede ser negativo.';
    return this.erroresServidor()[campo] ?? '';
  }
}