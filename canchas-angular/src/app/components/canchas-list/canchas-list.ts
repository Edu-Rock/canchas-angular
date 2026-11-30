import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { CanchaService } from '../../services/cancha.service';
import { Cancha } from '../../models/cancha';

@Component({
  selector: 'app-canchas-list',
  standalone: true,
  imports: [RouterLink],
  templateUrl: './canchas-list.html',
  styleUrl: './canchas-list.css'
})
export class CanchasList implements OnInit {
  private readonly canchaService = inject(CanchaService);

  canchas = signal<Cancha[]>([]);
  loading = signal(true);
  errorMessage = signal('');

  ngOnInit(): void {
    this.canchaService.getCanchas().subscribe({
      next: (data) => {
        this.canchas.set(data);
        this.loading.set(false);
      },
      error: (err: HttpErrorResponse) => {
        console.error('Error HTTP:', err);
        if (err.status === 0) {
          this.errorMessage.set('No hay conexión con el servidor. Verifique que demospring esté corriendo en el puerto 8080.');
        } else if (err.status === 401 || err.status === 403) {
          this.errorMessage.set('No tiene permiso para ver las canchas.');
        } else {
          this.errorMessage.set('No fue posible cargar las canchas. Intente nuevamente.');
        }
        this.loading.set(false);
      }
    });
  }
}
