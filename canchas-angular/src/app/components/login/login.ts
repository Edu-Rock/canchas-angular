import { Component, inject, signal } from '@angular/core';
import { ReactiveFormsModule, FormBuilder, Validators } from '@angular/forms';
import { ActivatedRoute, Router } from '@angular/router';
import { HttpErrorResponse } from '@angular/common/http';
import { AuthService } from '../../services/auth.service';
import { ToastService } from '../../services/toast.service';
import { mensajeDeError } from '../../models/api-error';
import { TokenResponse } from '../../models/auth';
import { BotonGoogle } from '../boton-google/boton-google';

/**
 * Dos formas de entrar:
 * - Clientes (y administradores con Gmail): botón "Continuar con Google".
 * - Administrador del recinto: usuario y clave del .env (se mantiene igual que antes).
 */
@Component({
  selector: 'app-login',
  standalone: true,
  imports: [ReactiveFormsModule, BotonGoogle],
  templateUrl: './login.html',
  styleUrl: './login.css'
})
export class Login {
  private readonly fb = inject(FormBuilder);
  private readonly auth = inject(AuthService);
  private readonly router = inject(Router);
  private readonly route = inject(ActivatedRoute);
  private readonly toast = inject(ToastService);

  readonly form = this.fb.nonNullable.group({
    username: ['', [Validators.required]],
    password: ['', [Validators.required]]
  });

  readonly enviando = signal(false);
  readonly errorMessage = signal('');
  readonly entrandoConGoogle = signal(false);
  readonly errorGoogle = signal('');

  onSubmit(): void {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }

    this.enviando.set(true);
    this.errorMessage.set('');

    this.auth.login(this.form.getRawValue()).subscribe({
      next: () => {
        this.toast.exito('Sesión iniciada', 'Bienvenido al panel de administración.');
        const returnUrl = this.route.snapshot.queryParamMap.get('returnUrl') || '/admin';
        this.router.navigateByUrl(returnUrl);
      },
      error: (err: HttpErrorResponse) => {
        this.enviando.set(false);
        if (err.status === 0) {
          this.errorMessage.set('No hay conexión con el servidor. Verifique que demospring esté corriendo.');
        } else {
          this.errorMessage.set(mensajeDeError(err, 'No fue posible iniciar sesión.'));
        }
      }
    });
  }

  /** Google ya confirmó la cuenta: el backend verifica el token y devuelve nuestro JWT. */
  conGoogle(idToken: string): void {
    this.entrandoConGoogle.set(true);
    this.errorGoogle.set('');

    this.auth.loginConGoogle(idToken).subscribe({
      next: (respuesta: TokenResponse) => {
        this.entrandoConGoogle.set(false);
        const esAdmin = respuesta.rol === 'ADMIN';
        this.toast.exito(`¡Hola, ${respuesta.nombre ?? 'bienvenido'}!`,
          esAdmin ? 'Entraste como administrador.' : 'Ya puedes reservar y ver tus reservas.');
        const porDefecto = esAdmin ? '/admin' : '/mis-reservas';
        this.router.navigateByUrl(this.route.snapshot.queryParamMap.get('returnUrl') || porDefecto);
      },
      error: (err: HttpErrorResponse) => {
        this.entrandoConGoogle.set(false);
        if (err.status === 0) {
          this.errorGoogle.set('No hay conexión con el servidor. Verifique que demospring esté corriendo.');
        } else {
          this.errorGoogle.set(mensajeDeError(err, 'No fue posible entrar con Google.'));
        }
      }
    });
  }

  /** true si el campo fue tocado y no cumple sus validaciones (para pintar el error). */
  invalido(campo: 'username' | 'password'): boolean {
    const control = this.form.controls[campo];
    return control.invalid && control.touched;
  }
}