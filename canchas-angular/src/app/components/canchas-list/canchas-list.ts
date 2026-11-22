import { Component, OnInit, inject } from '@angular/core';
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

  canchas: Cancha[] = [];
  loading = true;
  errorMessage = '';

  ngOnInit(): void {
    this.canchaService.getCanchas().subscribe({
      next: (data) => {
        this.canchas = data;
        this.loading = false;
      },
      error: (err) => {
        if (err.status === 401 || err.status === 403) {
          this.errorMessage = 'Acceso denegado (401/403). Habilita el GET público en SecurityConfig.java.';
        } else {
          this.errorMessage = 'No fue posible cargar las canchas. Verifique que demospring esté corriendo en el puerto 8080.';
        }
        this.loading = false;
      }
    });
  }
}
