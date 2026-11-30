import { Component, inject } from '@angular/core';
import { ToastService, TipoToast } from '../../services/toast.service';

const ICONO: Record<TipoToast, string> = {
  exito: '✔',
  error: '✕',
  advertencia: '⚠',
  info: 'ℹ'
};

/** Dibuja los toasts en la esquina superior derecha. Se coloca una sola vez en app.html. */
@Component({
  selector: 'app-toast-container',
  standalone: true,
  templateUrl: './toast-container.html',
  styleUrl: './toast-container.css'
})
export class ToastContainer {
  protected readonly toastService = inject(ToastService);
  protected readonly icono = ICONO;
}