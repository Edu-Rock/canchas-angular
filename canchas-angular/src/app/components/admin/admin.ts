import { Component } from '@angular/core';
import { RouterLink } from '@angular/router';

/** Panel de administración (protegido por authGuard). En el paso 4 aquí irá el CRUD de canchas. */
@Component({
  selector: 'app-admin',
  standalone: true,
  imports: [RouterLink],
  templateUrl: './admin.html',
  styleUrl: './admin.css'
})
export class Admin {}
