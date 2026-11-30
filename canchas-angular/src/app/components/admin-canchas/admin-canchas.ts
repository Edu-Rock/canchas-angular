import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { CanchaService } from '../../services/cancha.service';
import { Cancha } from '../../models/cancha';
import { mensajeDeError } from '../../models/api-error';
import { ToastService } from '../../services/toast.service';

/** Tabla de administración de canchas: listar, ir a crear/editar y eliminar con confirmación. */
@Component({
  selector: 'app-admin-canchas',
  standalone: true,
  imports: [RouterLink],
  templateUrl: './admin-canchas.html',
  styleUrl: './admin-canchas.css'
})
export class AdminCanchas implements OnInit {
  private readonly canchaService = inject(CanchaService);
  private readonly toast = inject(ToastService);

  readonly canchas = signal<Cancha[]>([]);
  readonly loading = signal(true);
  readonly errorMessage = signal('');

  /** id de la cancha que está pidiendo confirmación para eliminar (null = ninguna). */
  readonly confirmandoId = signal<number | null>(null);
  readonly eliminandoId = signal<number | null>(null);

  ngOnInit(): void {
    this.cargar();
  }

  cargar(): void {
    this.loading.set(true);
    this.canchaService.getCanchas().subscribe({
      next: (data) => {
        this.canchas.set(data);
        this.loading.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar las canchas.'));
        this.loading.set(false);
      }
    });
  }

  pedirConfirmacion(id: number): void {
    this.confirmandoId.set(id);
  }

  cancelarEliminar(): void {
    this.confirmandoId.set(null);
  }

  eliminar(cancha: Cancha): void {
    this.eliminandoId.set(cancha.id);
    this.canchaService.eliminar(cancha.id).subscribe({
      next: () => {
        this.canchas.update((lista) => lista.filter((c) => c.id !== cancha.id));
        this.toast.exito('Cancha eliminada', cancha.nombre);
        this.confirmandoId.set(null);
        this.eliminandoId.set(null);
      },
      error: (err: HttpErrorResponse) => {
        // 409 → tiene reservas asociadas (mensaje viene del backend)
        this.toast.error('No se pudo eliminar la cancha', mensajeDeError(err, 'Intenta nuevamente.'));
        this.confirmandoId.set(null);
        this.eliminandoId.set(null);
      }
    });
  }
}