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
      error: () => {
        this.errorMessage = 'No fue posible cargar las canchas. Verifique que el backend Spring Boot esté encendido.';
        this.loading = false;
      }
    });
  }
}
