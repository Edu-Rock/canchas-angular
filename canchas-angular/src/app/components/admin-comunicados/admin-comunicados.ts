import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { ComunicadoService } from '../../services/comunicado.service';
import { ToastService } from '../../services/toast.service';
import { Comunicado, ComunicadoRequest, TIPOS_COMUNICADO, TipoComunicado, iconoComunicado } from '../../models/comunicado';
import { hoyISO } from '../../models/reserva';
import { mensajeDeError } from '../../models/api-error';

/**
 * Administración de comunicados (solo ADMIN): publicar, editar, fijar y eliminar.
 * También lista los avisos automáticos que publica el sistema (campeonatos, canchas).
 */
@Component({
  selector: 'app-admin-comunicados',
  standalone: true,
  imports: [ReactiveFormsModule, RouterLink],
  templateUrl: './admin-comunicados.html',
  styleUrl: './admin-comunicados.css'
})
export class AdminComunicados implements OnInit {
  private readonly fb = inject(FormBuilder);
  private readonly servicio = inject(ComunicadoService);
  private readonly toast = inject(ToastService);

  readonly tipos = TIPOS_COMUNICADO;
  readonly hoy = hoyISO();

  readonly comunicados = signal<Comunicado[]>([]);
  readonly cargando = signal(true);
  readonly errorMessage = signal('');
  readonly guardando = signal(false);
  readonly editandoId = signal<number | null>(null);
  readonly confirmandoId = signal<number | null>(null);

  readonly form = this.fb.nonNullable.group({
    titulo: ['', [Validators.required, Validators.maxLength(120)]],
    contenido: ['', [Validators.required, Validators.maxLength(1000)]],
    tipo: ['AVISO' as TipoComunicado, [Validators.required]],
    fijado: [false],
    venceEl: [''],
    enlace: ['', [Validators.maxLength(200), Validators.pattern(/^(\/[A-Za-z0-9/_\-?=&.]*)?$/)]]
  });

  protected readonly icono = iconoComunicado;

  ngOnInit(): void {
    this.cargar();
  }

  cargar(): void {
    this.cargando.set(true);
    this.servicio.todos().subscribe({
      next: (pagina) => {
        this.comunicados.set(pagina.contenido);
        this.cargando.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar los comunicados.'));
        this.cargando.set(false);
      }
    });
  }

  guardar(): void {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }
    const v = this.form.getRawValue();
    const solicitud: ComunicadoRequest = {
      titulo: v.titulo.trim(),
      contenido: v.contenido.trim(),
      tipo: v.tipo,
      fijado: v.fijado,
      venceEl: v.venceEl || null,
      enlace: v.enlace.trim() || null
    };
    const id = this.editandoId();
    const peticion = id ? this.servicio.actualizar(id, solicitud) : this.servicio.crear(solicitud);

    this.guardando.set(true);
    peticion.subscribe({
      next: (guardado) => {
        this.guardando.set(false);
        this.toast.exito(id ? 'Comunicado actualizado' : 'Comunicado publicado', guardado.titulo);
        this.limpiar();
        this.cargar();
      },
      error: (err: HttpErrorResponse) => {
        this.guardando.set(false);
        this.toast.error('No se pudo guardar el comunicado', mensajeDeError(err, 'Revisa los datos.'));
      }
    });
  }

  editar(c: Comunicado): void {
    this.editandoId.set(c.id);
    this.form.setValue({
      titulo: c.titulo,
      contenido: c.contenido,
      tipo: c.tipo,
      fijado: c.fijado,
      venceEl: c.venceEl && c.venceEl >= this.hoy ? c.venceEl : '',
      enlace: c.enlace ?? ''
    });
    globalThis.scrollTo?.({ top: 0, behavior: 'smooth' });
  }

  limpiar(): void {
    this.editandoId.set(null);
    this.form.reset({ titulo: '', contenido: '', tipo: 'AVISO', fijado: false, venceEl: '', enlace: '' });
  }

  fijar(c: Comunicado): void {
    this.servicio.fijar(c.id, !c.fijado).subscribe({
      next: (actualizado) => {
        this.comunicados.update((lista) => lista.map((x) => (x.id === actualizado.id ? actualizado : x)));
        this.toast.info(actualizado.fijado ? 'Comunicado fijado arriba' : 'Comunicado desfijado', actualizado.titulo);
      },
      error: (err: HttpErrorResponse) => this.toast.error('No se pudo cambiar', mensajeDeError(err, 'Intenta nuevamente.'))
    });
  }

  eliminar(c: Comunicado): void {
    this.servicio.eliminar(c.id).subscribe({
      next: () => {
        this.comunicados.update((lista) => lista.filter((x) => x.id !== c.id));
        this.confirmandoId.set(null);
        if (this.editandoId() === c.id) this.limpiar();
        this.toast.exito('Comunicado eliminado', c.titulo);
      },
      error: (err: HttpErrorResponse) => {
        this.confirmandoId.set(null);
        this.toast.error('No se pudo eliminar', mensajeDeError(err, 'Intenta nuevamente.'));
      }
    });
  }

  invalido(campo: 'titulo' | 'contenido' | 'enlace'): boolean {
    const control = this.form.controls[campo];
    return control.invalid && control.touched;
  }

  /** "2026-12-01T10:30:00" → "01/12/2026 10:30" */
  fecha(valor: string): string {
    const d = new Date(valor);
    return Number.isNaN(d.getTime())
      ? valor
      : d.toLocaleString('es-PE', { day: '2-digit', month: '2-digit', year: 'numeric', hour: '2-digit', minute: '2-digit' });
  }
}