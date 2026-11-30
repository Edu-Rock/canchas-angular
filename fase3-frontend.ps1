# Fase 3 frontend (tarjetas Hoy): escribe los archivos nuevos y modificados en su ruta exacta.
# Uso: powershell -ExecutionPolicy Bypass -File C:\Angular\fase3-frontend.ps1
$base = 'C:\Angular\canchas-angular\src\app'
if (-not (Test-Path "$base\app.ts")) { Write-Host "No encuentro $base\app.ts" -ForegroundColor Red; exit 1 }
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Escribir($ruta, $contenido) {
  $destino = Join-Path $base $ruta
  New-Item -ItemType Directory -Force -Path (Split-Path $destino) | Out-Null
  [System.IO.File]::WriteAllText($destino, $contenido, $utf8)
  Write-Host "  OK  $ruta" -ForegroundColor Green
}

Escribir 'components\cancha-form\cancha-form.css' @'
.form-page {
  max-width: 480px;
  margin: 32px auto;
  padding: 0 20px;
  color: #1f2937;
}

.back {
  color: #2563eb;
  text-decoration: none;
  font-weight: 600;
}

form {
  display: flex;
  flex-direction: column;
  gap: 6px;
  padding: 24px;
  background: #fff;
  border: 1px solid #dbe3ee;
  border-radius: 10px;
  box-shadow: 0 2px 8px #0f172a0d;
}

label {
  font-weight: 600;
  margin-top: 10px;
}

input,
select {
  padding: 10px 12px;
  border: 1px solid #cbd5e1;
  border-radius: 8px;
  font-size: 15px;
  background: white;
}

input:focus,
select:focus {
  outline: 2px solid #93c5fd;
  border-color: #2563eb;
}

.input-error {
  border-color: #dc2626;
}

.field-error {
  color: #b91c1c;
}

.error {
  padding: 10px 14px;
  color: #991b1b;
  background: #fee2e2;
  border-radius: 8px;
  font-weight: 600;
  margin: 12px 0 0;
}

.message {
  color: #2563eb;
  font-weight: 600;
}

.botones {
  display: flex;
  gap: 12px;
  align-items: center;
  margin-top: 18px;
}

button {
  padding: 12px 18px;
  color: white;
  background: #2563eb;
  border: none;
  border-radius: 8px;
  font-weight: 600;
  font-size: 15px;
  cursor: pointer;
}

button:hover:not(:disabled) {
  background: #1d4ed8;
}

button:disabled {
  background: #93c5fd;
  cursor: default;
}

.cancelar {
  color: #475569;
  text-decoration: none;
  font-weight: 600;
}

.detalles {
  display: flex;
  flex-direction: column;
  gap: 6px;
  margin: 12px 0 4px;
  padding: 12px 14px 14px;
  border: 1px dashed #cbd5e1;
  border-radius: 10px;
}

.detalles legend {
  padding: 0 6px;
  font-size: 13px;
  font-weight: 600;
  color: #475569;
}

.preview {
  max-height: 120px;
  border-radius: 8px;
  object-fit: cover;
}

.ayuda {
  color: #64748b;
  font-size: 13px;
}
'@

Escribir 'components\cancha-form\cancha-form.html' @'
<section class="form-page">
  <a class="back" routerLink="/admin/canchas">← Volver a canchas</a>
  <h1>{{ idEditando() === null ? 'Nueva cancha' : 'Editar cancha #' + idEditando() }}</h1>

  @if (cargando()) {
    <p class="message">Cargando cancha...</p>
  } @else {
    <form [formGroup]="form" (ngSubmit)="onSubmit()" novalidate>
      <label for="nombre">Nombre</label>
      <input id="nombre" type="text" formControlName="nombre" maxlength="100"
             placeholder="Ej. Cancha Norte" [class.input-error]="invalido('nombre')" />
      @if (invalido('nombre')) {
        <small class="field-error">{{ mensaje('nombre') }}</small>
      }

      <label for="tipoGrass">Tipo de grass</label>
      <input id="tipoGrass" type="text" formControlName="tipoGrass" maxlength="50" list="tipos-grass"
             placeholder="Ej. Sintético" [class.input-error]="invalido('tipoGrass')" />
      <datalist id="tipos-grass">
        <option value="Sintético"></option>
        <option value="Natural"></option>
        <option value="Híbrido"></option>
      </datalist>
      @if (invalido('tipoGrass')) {
        <small class="field-error">{{ mensaje('tipoGrass') }}</small>
      }

      <label for="precioHora">Precio por hora (S/)</label>
      <input id="precioHora" type="number" formControlName="precioHora" min="0.01" step="0.50"
             [class.input-error]="invalido('precioHora')" />
      @if (invalido('precioHora')) {
        <small class="field-error">{{ mensaje('precioHora') }}</small>
      }

      <fieldset class="detalles">
        <legend>Detalles para las tarjetas de inicio (opcional)</legend>

        <label for="modalidad">Modalidad</label>
        <select id="modalidad" formControlName="modalidad" (change)="sugerirCapacidad()">
          <option value="">Sin especificar</option>
          @for (m of modalidades; track m.valor) {
            <option [value]="m.valor">{{ m.etiqueta }}</option>
          }
        </select>

        <label for="capacidadJugadores">Jugadores (los dos equipos)</label>
        <input id="capacidadJugadores" type="number" formControlName="capacidadJugadores" min="2" max="30"
               placeholder="14" [class.input-error]="invalido('capacidadJugadores')" />
        @if (invalido('capacidadJugadores')) {
          <small class="field-error">{{ mensaje('capacidadJugadores') }}</small>
        }

        <label for="imagenUrl">URL de la foto</label>
        <input id="imagenUrl" type="url" formControlName="imagenUrl" maxlength="500"
               placeholder="https://..." [class.input-error]="invalido('imagenUrl')" />
        @if (invalido('imagenUrl')) {
          <small class="field-error">{{ mensaje('imagenUrl') }}</small>
        } @else if (form.controls.imagenUrl.value) {
          <img class="preview" [src]="form.controls.imagenUrl.value" alt="Vista previa de la foto" />
        } @else {
          <small class="ayuda">Si la dejas vacía, la tarjeta muestra una ilustración de cancha.</small>
        }
      </fieldset>

      <label for="estado">Estado</label>
      <select id="estado" formControlName="estado" [class.input-error]="invalido('estado')">
        @for (estado of estados; track estado) {
          <option [value]="estado">{{ estado }}</option>
        }
      </select>
      @if (invalido('estado')) {
        <small class="field-error">{{ mensaje('estado') }}</small>
      }

      @if (errorMessage()) {
        <p class="error">{{ errorMessage() }}</p>
      }

      <div class="botones">
        <button type="submit" [disabled]="guardando()">
          {{ guardando() ? 'Guardando...' : (idEditando() === null ? 'Crear cancha' : 'Guardar cambios') }}
        </button>
        <a class="cancelar" routerLink="/admin/canchas">Cancelar</a>
      </div>
    </form>
  }
</section>
'@

Escribir 'components\cancha-form\cancha-form.spec.ts' @'
import { TestBed } from '@angular/core/testing';
import { ActivatedRoute, Router, convertToParamMap, provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { CanchaForm } from './cancha-form';

describe('CanchaForm', () => {
  const url = 'http://localhost:8080/api/canchas';

  async function crearComponente(id: string | null) {
    await TestBed.configureTestingModule({
      imports: [CanchaForm],
      providers: [
        provideRouter([]),
        provideHttpClient(),
        provideHttpClientTesting(),
        { provide: ActivatedRoute, useValue: { snapshot: { paramMap: convertToParamMap(id ? { id } : {}) } } }
      ]
    }).compileComponents();

    const fixture = TestBed.createComponent(CanchaForm);
    const httpMock = TestBed.inject(HttpTestingController);
    const navegar = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    fixture.detectChanges();
    return { fixture, component: fixture.componentInstance, httpMock, navegar };
  }

  afterEach(() => TestBed.inject(HttpTestingController).verify());

  it('no envía si el formulario está incompleto', async () => {
    const { component, httpMock } = await crearComponente(null);
    component.onSubmit();
    httpMock.expectNone(url);
    expect(component.invalido('nombre')).toBe(true);
    expect(component.mensaje('nombre')).toBe('Este campo es obligatorio.');
  });

  it('modo crear: hace POST y vuelve al listado', async () => {
    const { component, httpMock, navegar } = await crearComponente(null);
    component.form.patchValue({ nombre: ' Cancha Este ', tipoGrass: 'Sintético', precioHora: 90, estado: 'DISPONIBLE' });

    component.onSubmit();
    const req = httpMock.expectOne(url);
    expect(req.request.method).toBe('POST');
    expect(req.request.body).toEqual({ nombre: 'Cancha Este', tipoGrass: 'Sintético', precioHora: 90, estado: 'DISPONIBLE',
      modalidad: null, capacidadJugadores: null, imagenUrl: null });
    req.flush({ id: 3, ...req.request.body }, { status: 201, statusText: 'Created' });

    expect(navegar).toHaveBeenCalledWith('/admin/canchas');
  });

  it('modo editar: carga la cancha y hace PUT', async () => {
    const { component, httpMock, navegar } = await crearComponente('5');
    httpMock.expectOne(`${url}/5`).flush({ id: 5, nombre: 'Cancha 5', tipoGrass: 'Natural', precioHora: 70, estado: 'DISPONIBLE' });
    expect(component.form.getRawValue().nombre).toBe('Cancha 5');

    component.form.patchValue({ estado: 'MANTENIMIENTO' });
    component.onSubmit();
    const req = httpMock.expectOne(`${url}/5`);
    expect(req.request.method).toBe('PUT');
    expect(req.request.body.estado).toBe('MANTENIMIENTO');
    req.flush({ id: 5, ...req.request.body });

    expect(navegar).toHaveBeenCalledWith('/admin/canchas');
  });

  it('muestra los errores de validación que devuelve el backend (400)', async () => {
    const { fixture, component, httpMock } = await crearComponente(null);
    component.form.patchValue({ nombre: 'X', tipoGrass: 'Sintético', precioHora: 90, estado: 'DISPONIBLE' });

    component.onSubmit();
    httpMock.expectOne(url).flush(
      { status: 400, mensaje: 'Hay errores de validacion en la solicitud', errores: { nombre: 'Nombre repetido' } },
      { status: 400, statusText: 'Bad Request' }
    );
    await fixture.whenStable();

    expect(component.mensaje('nombre')).toBe('Nombre repetido');
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Hay errores de validacion');
  });

  it('envía modalidad, capacidad e imagen, y sugiere la capacidad según la modalidad', async () => {
    const { component, httpMock } = await crearComponente(null);
    component.form.patchValue({ nombre: 'Cancha F7', tipoGrass: 'Sintético', precioHora: 80, modalidad: 'FUTBOL_7',
      imagenUrl: 'https://ejemplo.pe/f7.jpg' });
    component.sugerirCapacidad();
    expect(component.form.controls.capacidadJugadores.value).toBe(14);

    component.onSubmit();
    const req = httpMock.expectOne(url);
    expect(req.request.body).toEqual(expect.objectContaining({
      modalidad: 'FUTBOL_7', capacidadJugadores: 14, imagenUrl: 'https://ejemplo.pe/f7.jpg' }));
    req.flush({ id: 9, ...req.request.body });
  });

  it('rechaza una imagen que no es URL', async () => {
    const { component, httpMock } = await crearComponente(null);
    component.form.patchValue({ nombre: 'X', tipoGrass: 'Y', precioHora: 10, imagenUrl: 'foto.jpg' });
    component.onSubmit();
    httpMock.expectNone(url);
    expect(component.mensaje('imagenUrl')).toContain('http');
  });
});
'@

Escribir 'components\cancha-form\cancha-form.ts' @'
import { Component, OnInit, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { ReactiveFormsModule, FormBuilder, Validators } from '@angular/forms';
import { ActivatedRoute, Router, RouterLink } from '@angular/router';
import { CanchaService } from '../../services/cancha.service';
import { CanchaRequest, ESTADOS_CANCHA, EstadoCancha, MODALIDADES, Modalidad } from '../../models/cancha';
import { ApiError, mensajeDeError } from '../../models/api-error';
import { ToastService } from '../../services/toast.service';

type Campo = 'nombre' | 'tipoGrass' | 'precioHora' | 'estado' | 'imagenUrl' | 'modalidad' | 'capacidadJugadores';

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
    estado: ['DISPONIBLE' as EstadoCancha, [Validators.required]],
    // Opcionales (tarjetas de disponibilidad)
    modalidad: ['' as Modalidad | ''],
    capacidadJugadores: [null as number | null, [Validators.min(2), Validators.max(30)]],
    imagenUrl: ['', [Validators.maxLength(500), Validators.pattern(/^$|^https?:\/\/.+/)]]
  });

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
          estado: cancha.estado,
          modalidad: cancha.modalidad ?? '',
          capacidadJugadores: cancha.capacidadJugadores ?? null,
          imagenUrl: cancha.imagenUrl ?? ''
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
      imagenUrl: valores.imagenUrl.trim() || null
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
'@

Escribir 'components\disponibilidad-hoy\disponibilidad-hoy.css' @'
.hoy {
  margin-top: 36px;
}

.cabecera {
  display: flex;
  justify-content: space-between;
  align-items: baseline;
  flex-wrap: wrap;
  gap: 8px;
}

h2 {
  margin: 0;
  font-size: 22px;
  color: #1f2937;
  text-transform: none;
}

.resumen {
  color: #64748b;
  font-size: 14px;
}

.dias {
  display: flex;
  gap: 6px;
  margin: 14px 0 18px;
  overflow-x: auto;
}

.dias button {
  padding: 7px 14px;
  border: 1px solid #cbd5e1;
  border-radius: 999px;
  background: white;
  color: #334155;
  font-weight: 600;
  cursor: pointer;
  white-space: nowrap;
}

.dias button.activo {
  background: #166534;
  border-color: #166534;
  color: white;
}

.grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(260px, 1fr));
  gap: 18px;
}

.tarjeta {
  display: flex;
  flex-direction: column;
  background: white;
  border: 1px solid #e2e8f0;
  border-radius: 14px;
  overflow: hidden;
  box-shadow: 0 2px 10px #0f172a0f;
}

.tarjeta.apagada {
  filter: grayscale(0.7);
  opacity: 0.85;
}

.imagen {
  position: relative;
  height: 160px;
  background: #166534;
}

.imagen img,
.imagen svg {
  display: block;
  width: 100%;
  height: 100%;
  object-fit: cover;
}

.hora {
  position: absolute;
  top: 12px;
  left: 12px;
  display: flex;
  flex-direction: column;
  align-items: center;
  padding: 4px 12px;
  background: white;
  border-radius: 10px;
  box-shadow: 0 2px 6px #0f172a26;
  line-height: 1.1;
}

.hora small {
  color: #166534;
  font-size: 11px;
  font-weight: 700;
  text-transform: uppercase;
}

.hora strong {
  font-size: 20px;
  color: #0f172a;
}

.aviso {
  position: absolute;
  top: 12px;
  right: 12px;
  padding: 4px 10px;
  border-radius: 999px;
  font-size: 12px;
  font-weight: 700;
}

.aviso.alto { background: white; color: #166534; box-shadow: 0 1px 4px #0f172a33; }
.aviso.medio { background: #fbbf24; color: #78350f; }
.aviso.bajo { background: #dc2626; color: white; }
.aviso.cerrada { background: #e5e7eb; color: #374151; }

.cuerpo {
  display: flex;
  flex-direction: column;
  gap: 6px;
  padding: 14px 16px 16px;
  flex: 1;
}

h3 {
  margin: 0;
  font-size: 18px;
  letter-spacing: 0.02em;
  text-transform: uppercase;
  color: #0f172a;
}

.detalle {
  margin: 0;
  color: #64748b;
  font-size: 13px;
}

.barra {
  height: 6px;
  margin-top: 6px;
  background: #e2e8f0;
  border-radius: 999px;
  overflow: hidden;
}

.barra span {
  display: block;
  height: 100%;
  background: #166534;
  border-radius: 999px;
}

.barra.lleno span {
  background: #dc2626;
}

.ocupacion {
  margin: 0;
  color: #475569;
  font-size: 13px;
}

.pie {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 8px;
  margin-top: auto;
  padding-top: 12px;
  border-top: 1px solid #f1f5f9;
}

.precio strong {
  font-size: 20px;
  color: #0f172a;
}

.precio span {
  margin-left: 4px;
  color: #64748b;
  font-size: 13px;
}

.precio small {
  display: block;
  color: #64748b;
  font-size: 12px;
}

.reservar {
  padding: 9px 16px;
  background: #166534;
  color: white;
  border-radius: 999px;
  font-weight: 700;
  text-decoration: none;
  white-space: nowrap;
}

.reservar:hover {
  background: #14532d;
}

.sin-horario {
  color: #94a3b8;
  font-weight: 600;
  font-size: 14px;
}

.message { color: #2563eb; font-weight: 600; }
.error { color: #b91c1c; font-weight: 600; }
.vacio { color: #64748b; }
'@

Escribir 'components\disponibilidad-hoy\disponibilidad-hoy.html' @'
<section class="hoy" aria-labelledby="titulo-hoy">
  <div class="cabecera">
    <h2 id="titulo-hoy">{{ diaSeleccionado().titulo }}</h2>
    @if (!cargando()) {
      <span class="resumen">{{ tarjetas().length }} canchas · {{ totalLibres() }} horarios libres</span>
    }
  </div>

  <nav class="dias" aria-label="Elegir día">
    @for (d of dias; track d.fecha) {
      <button type="button" [class.activo]="d.fecha === diaSeleccionado().fecha"
              [attr.aria-pressed]="d.fecha === diaSeleccionado().fecha" (click)="cargar(d)">{{ d.etiqueta }}</button>
    }
  </nav>

  @if (cargando()) {
    <p class="message">Consultando disponibilidad...</p>
  } @else if (errorMessage()) {
    <p class="error">{{ errorMessage() }}</p>
  } @else {
    <div class="grid">
      @for (t of tarjetas(); track t.idCancha) {
        <article class="tarjeta" [class.apagada]="nivel(t) === 'cerrada'">
          <div class="imagen">
            @if (t.imagenUrl) {
              <img [src]="t.imagenUrl" [alt]="'Foto de ' + t.nombre" loading="lazy" />
            } @else {
              <svg viewBox="0 0 320 180" preserveAspectRatio="xMidYMid slice" role="img" [attr.aria-label]="'Ilustración de ' + t.nombre">
                <rect width="320" height="180" fill="#166534" />
                <rect x="0" y="0" width="40" height="180" fill="#15803d" />
                <rect x="80" y="0" width="40" height="180" fill="#15803d" />
                <rect x="160" y="0" width="40" height="180" fill="#15803d" />
                <rect x="240" y="0" width="40" height="180" fill="#15803d" />
                <g fill="none" stroke="#bbf7d0" stroke-opacity="0.75" stroke-width="2">
                  <rect x="12" y="12" width="296" height="156" rx="2" />
                  <line x1="160" y1="12" x2="160" y2="168" />
                  <circle cx="160" cy="90" r="26" />
                  <rect x="12" y="55" width="34" height="70" />
                  <rect x="274" y="55" width="34" height="70" />
                </g>
              </svg>
            }
            <div class="hora">
              <small>{{ diaSeleccionado().etiqueta }}</small>
              <strong>{{ t.proximoLibre ? hhmm(t.proximoLibre) : '—' }}</strong>
            </div>
            <span class="aviso" [class]="'aviso ' + nivel(t)">{{ aviso(t) }}</span>
          </div>

          <div class="cuerpo">
            <h3>{{ t.nombre }}</h3>
            <p class="detalle">{{ detalle(t) }}</p>

            <div class="barra" [class.lleno]="nivel(t) === 'bajo'" role="progressbar" [attr.aria-valuenow]="t.horasReservadas" aria-valuemin="0"
                 [attr.aria-valuemax]="t.horasTotales" [attr.aria-label]="'Ocupación de ' + t.nombre">
              <span [style.width.%]="porcentajeOcupado(t)"></span>
            </div>
            <p class="ocupacion">{{ t.horasReservadas }} de {{ t.horasTotales }} horas reservadas</p>

            <div class="pie">
              <div class="precio">
                <strong>S/ {{ t.precioHora }}</strong> <span>por hora</span>
                @if (precioPorJugador(t); as pj) {
                  <small>≈ S/ {{ pj }} por jugador</small>
                }
              </div>
              @if (t.proximoLibre) {
                <a class="reservar" routerLink="/reservar"
                   [queryParams]="{ cancha: t.idCancha, fecha: t.fecha, hora: hhmm(t.proximoLibre) }">Reservar →</a>
              } @else {
                <span class="sin-horario">Sin horarios</span>
              }
            </div>
          </div>
        </article>
      } @empty {
        <p class="vacio">Aún no hay canchas registradas.</p>
      }
    </div>
  }
</section>
'@

Escribir 'components\disponibilidad-hoy\disponibilidad-hoy.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { DisponibilidadHoy } from './disponibilidad-hoy';
import { DisponibilidadDia } from '../../models/cancha';

describe('DisponibilidadHoy', () => {
  let fixture: ComponentFixture<DisponibilidadHoy>;
  let component: DisponibilidadHoy;
  let httpMock: HttpTestingController;
  const url = 'http://localhost:8080/api/canchas/disponibilidad';

  const base: DisponibilidadDia = {
    idCancha: 1, nombre: 'Cancha Norte', tipoGrass: 'Sintético', precioHora: 80, estado: 'DISPONIBLE',
    imagenUrl: null, modalidad: 'FUTBOL_7', capacidadJugadores: 14, fecha: '2099-01-01',
    horasTotales: 15, horasReservadas: 9, horasLibres: 6, proximoLibre: '20:00:00'
  };

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [DisponibilidadHoy],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    fixture = TestBed.createComponent(DisponibilidadHoy);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  });

  afterEach(() => httpMock.verify());

  function responder(lista: DisponibilidadDia[]) {
    const req = httpMock.expectOne((r) => r.url === url);
    expect(req.request.params.get('fecha')).toBe(component.diaSeleccionado().fecha);
    req.flush(lista);
  }

  it('pide la disponibilidad de hoy y dibuja una tarjeta por cancha', async () => {
    responder([base, { ...base, idCancha: 2, nombre: 'Arena', horasLibres: 2, horasReservadas: 13 }]);
    await fixture.whenStable();

    const html = fixture.nativeElement as HTMLElement;
    expect(html.querySelectorAll('.tarjeta').length).toBe(2);
    expect(html.textContent).toContain('9 de 15 horas reservadas');
    expect(html.textContent).toContain('Fútbol 7 · Sintético · 60 min');
    expect(html.querySelector('.hora strong')?.textContent).toBe('20:00');
    const enlace = html.querySelector('a.reservar') as HTMLAnchorElement;
    expect(enlace.getAttribute('href')).toContain('cancha=1');
    expect(enlace.getAttribute('href')).toContain('hora=20:00');
  });

  it('elige el color y el texto del aviso según los horarios libres', () => {
    responder([]);
    expect([component.nivel(base), component.aviso(base)]).toEqual(['alto', '6 horarios libres']);
    expect(component.aviso({ ...base, horasLibres: 3 })).toBe('Quedan 3 horarios');
    expect(component.nivel({ ...base, horasLibres: 1 })).toBe('medio');
    expect([component.nivel({ ...base, horasLibres: 0 }), component.aviso({ ...base, horasLibres: 0 })]).toEqual(['bajo', 'Completo']);
    expect(component.aviso({ ...base, estado: 'MANTENIMIENTO', horasLibres: 0 })).toBe('En mantenimiento');
    expect(component.precioPorJugador(base)).toBe('5.7');
    expect(component.porcentajeOcupado(base)).toBe(60);
  });

  it('al cambiar de día vuelve a consultar con esa fecha', () => {
    responder([]);
    component.cargar(component.dias[1]);
    responder([base]);
    expect(component.diaSeleccionado().etiqueta).toBe('Mañana');
  });
});
'@

Escribir 'components\disponibilidad-hoy\disponibilidad-hoy.ts' @'
import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { CanchaService } from '../../services/cancha.service';
import { DisponibilidadDia, nombreModalidad } from '../../models/cancha';
import { mensajeDeError } from '../../models/api-error';
import { hhmm } from '../../models/reserva';

interface Dia {
  fecha: string;
  etiqueta: string;
  titulo: string;
}

type Nivel = 'alto' | 'medio' | 'bajo' | 'cerrada';

/** Fecha local "yyyy-MM-dd" (sin desfase de zona horaria). */
function iso(d: Date): string {
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
}

/**
 * Tarjetas de disponibilidad del día (página de inicio).
 * Una sola petición pública: GET /api/canchas/disponibilidad?fecha=...
 */
@Component({
  selector: 'app-disponibilidad-hoy',
  standalone: true,
  imports: [RouterLink],
  templateUrl: './disponibilidad-hoy.html',
  styleUrl: './disponibilidad-hoy.css'
})
export class DisponibilidadHoy implements OnInit {
  private readonly canchaService = inject(CanchaService);

  /** Hoy y los 6 días siguientes. */
  readonly dias: Dia[] = Array.from({ length: 7 }, (_, i) => {
    const d = new Date();
    d.setDate(d.getDate() + i);
    const corto = new Intl.DateTimeFormat('es-PE', { weekday: 'short', day: 'numeric' }).format(d).replace('.', '');
    const largo = new Intl.DateTimeFormat('es-PE', { weekday: 'long', day: 'numeric', month: 'long' }).format(d);
    const etiqueta = i === 0 ? 'Hoy' : i === 1 ? 'Mañana' : corto.charAt(0).toUpperCase() + corto.slice(1);
    return { fecha: iso(d), etiqueta, titulo: `${etiqueta}, ${largo}` };
  });

  readonly diaSeleccionado = signal<Dia>(this.dias[0]);
  readonly tarjetas = signal<DisponibilidadDia[]>([]);
  readonly cargando = signal(true);
  readonly errorMessage = signal('');

  readonly totalLibres = computed(() => this.tarjetas().reduce((suma, t) => suma + t.horasLibres, 0));

  protected readonly hhmm = hhmm;
  protected readonly nombreModalidad = nombreModalidad;

  ngOnInit(): void {
    this.cargar(this.dias[0]);
  }

  cargar(dia: Dia): void {
    this.diaSeleccionado.set(dia);
    this.cargando.set(true);
    this.errorMessage.set('');
    this.canchaService.disponibilidadDia(dia.fecha).subscribe({
      next: (lista) => {
        this.tarjetas.set(lista);
        this.cargando.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.tarjetas.set([]);
        this.errorMessage.set(mensajeDeError(err, 'No fue posible consultar la disponibilidad.'));
        this.cargando.set(false);
      }
    });
  }

  /** Color del aviso: verde (más de 3 libres), ámbar (1 a 3), rojo (completo), gris (cerrada). */
  nivel(t: DisponibilidadDia): Nivel {
    if (t.estado !== 'DISPONIBLE') return 'cerrada';
    if (t.horasLibres === 0) return 'bajo';
    return t.horasLibres <= 3 ? 'medio' : 'alto';
  }

  aviso(t: DisponibilidadDia): string {
    if (t.estado === 'MANTENIMIENTO') return 'En mantenimiento';
    if (t.estado !== 'DISPONIBLE') return 'No disponible';
    if (t.horasLibres === 0) return 'Completo';
    if (t.horasLibres === 1) return 'Queda 1 horario';
    return t.horasLibres <= 3 ? `Quedan ${t.horasLibres} horarios` : `${t.horasLibres} horarios libres`;
  }

  porcentajeOcupado(t: DisponibilidadDia): number {
    return t.horasTotales > 0 ? Math.round((t.horasReservadas / t.horasTotales) * 100) : 0;
  }

  /** Precio aproximado por jugador (si se conoce la capacidad). */
  precioPorJugador(t: DisponibilidadDia): string | null {
    if (!t.capacidadJugadores) return null;
    return (t.precioHora / t.capacidadJugadores).toFixed(1).replace('.0', '');
  }

  /** Detalle "Fútbol 7 · Sintético · 60 min" sin partes vacías. */
  detalle(t: DisponibilidadDia): string {
    return [nombreModalidad(t.modalidad), t.tipoGrass, '60 min'].filter((x) => x).join(' · ');
  }
}
'@

Escribir 'components\home\home.css' @'
.home {
  max-width: 1150px;
  margin: 40px auto;
  padding: 0 20px 40px;
}

.recinto {
  font-weight: 600;
  color: #166534 !important;
}

.home p {
  color: #64748b;
}

.link-button {
  display: inline-block;
  margin-top: 16px;
  padding: 12px 18px;
  color: white;
  background: #2563eb;
  border-radius: 8px;
  text-decoration: none;
  font-weight: 600;
}

.link-button:hover {
  background: #1d4ed8;
}
.accesos {
  display: flex;
  gap: 12px;
  flex-wrap: wrap;
}

.verde {
  background: #16a34a;
}

.verde:hover {
  background: #15803d;
}

.ambar {
  background: #d97706;
}

.ambar:hover {
  background: #b45309;
}
'@

Escribir 'components\home\home.html' @'
<main class="home">
  <h1>Sistema de Gestión de Canchas</h1>
  <p class="recinto">📍 {{ recinto.nombre }} · {{ recinto.direccion }}, {{ recinto.distrito }} · {{ recinto.horario }}</p>
  <p>Consulta las canchas, reserva un horario libre y sigue los campeonatos del recinto.</p>
  <div class="accesos">
    <a class="link-button" routerLink="/canchas">Ver canchas →</a>
    <a class="link-button verde" routerLink="/reservar">Reservar un horario →</a>
    <a class="link-button ambar" routerLink="/campeonatos">Campeonatos →</a>
  </div>

  <app-disponibilidad-hoy />
</main>
'@

Escribir 'components\home\home.ts' @'
import { Component } from '@angular/core';
import { RouterLink } from '@angular/router';
import { DisponibilidadHoy } from '../disponibilidad-hoy/disponibilidad-hoy';
import { RECINTO } from '../../recinto.config';

@Component({
  selector: 'app-home',
  standalone: true,
  imports: [RouterLink, DisponibilidadHoy],
  templateUrl: './home.html',
  styleUrl: './home.css'
})
export class Home {
  protected readonly recinto = RECINTO;
}
'@

Escribir 'components\reservar\reservar.spec.ts' @'
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { ActivatedRoute, convertToParamMap, provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { Reservar } from './reservar';
import { AuthService } from '../../services/auth.service';
import { ToastService } from '../../services/toast.service';
import { Disponibilidad } from '../../models/reserva';

describe('Reservar', () => {
  let fixture: ComponentFixture<Reservar>;
  let component: Reservar;
  let httpMock: HttpTestingController;
  const API = 'http://localhost:8080/api';

  // 08:00–12:00, con 09:00–10:00 ocupado
  const disponibilidad: Disponibilidad = {
    idCancha: 1, canchaNombre: 'Cancha Norte', estadoCancha: 'DISPONIBLE', precioHora: 80,
    fecha: '2099-01-01', horaApertura: '08:00:00', horaCierre: '12:00:00',
    ocupados: [{ horaInicio: '09:00:00', horaFin: '10:00:00' }],
    libres: [
      { horaInicio: '08:00:00', horaFin: '09:00:00' },
      { horaInicio: '10:00:00', horaFin: '11:00:00' },
      { horaInicio: '11:00:00', horaFin: '12:00:00' }
    ]
  };

  async function iniciar(conSesion: boolean) {
    localStorage.clear();
    await TestBed.configureTestingModule({
      imports: [Reservar],
      providers: [provideRouter([]), provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
    httpMock = TestBed.inject(HttpTestingController);

    if (conSesion) {
      TestBed.inject(AuthService).login({ username: 'admin', password: 'x' }).subscribe();
      httpMock.expectOne(`${API}/auth/login`).flush({ token: 't', tipo: 'Bearer', expiraEnSegundos: 3600 });
    }

    fixture = TestBed.createComponent(Reservar);
    component = fixture.componentInstance;
    fixture.detectChanges();

    httpMock.expectOne((r) => r.url === `${API}/canchas`).flush({
      contenido: [{ id: 1, nombre: 'Cancha Norte', tipoGrass: 'Sintético', precioHora: 80, estado: 'DISPONIBLE' }],
      pagina: 0, tamanio: 100, totalElementos: 1, totalPaginas: 1
    });
    component.busqueda.controls.fecha.setValue('2099-01-01');
    // setValue de cancha y de fecha disparan consultas: respondemos todas
    httpMock.match((r) => r.url === `${API}/reservas/disponibilidad`).forEach((r) => r.flush(disponibilidad));
    await fixture.whenStable();
  }

  afterEach(() => {
    httpMock.verify();
    localStorage.clear();
  });

  it('arma la grilla con libres y ocupados', async () => {
    await iniciar(false);
    expect(component.slots().map((s) => `${s.inicio}:${s.estado}`))
      .toEqual(['08:00:libre', '09:00:ocupado', '10:00:libre', '11:00:libre']);
  });

  it('no permite un rango que pisa un horario ocupado', async () => {
    await iniciar(true);
    component.seleccionar(component.slots()[0]); // 08:00
    component.cliente.controls.duracion.setValue(2); // 08–10 choca con 09–10
    expect(component.finSeleccionado()).toBeNull();

    component.seleccionar(component.slots()[2]); // 10:00
    expect(component.finSeleccionado()).toBe('12:00');
    expect(component.total()).toBe(160);
  });

  it('sin sesión pide iniciar sesión para reservar', async () => {
    await iniciar(false);
    component.seleccionar(component.slots()[0]);
    await fixture.whenStable();
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('inicia sesión como administrador');
  });

  it('con sesión hace POST con los datos correctos', async () => {
    await iniciar(true);
    component.seleccionar(component.slots()[2]);
    component.cliente.setValue({ clienteNombre: 'Juan Pérez', clienteTelefono: '987654321', duracion: 1 });

    component.reservar();
    const req = httpMock.expectOne(`${API}/reservas`);
    expect(req.request.body).toEqual({
      idCancha: 1, clienteNombre: 'Juan Pérez', clienteTelefono: '987654321',
      fechaReserva: '2099-01-01', horaInicio: '10:00', horaFin: '11:00', estadoReserva: 'CONFIRMADA'
    });
    req.flush({ id: 7, idCancha: 1, canchaNombre: 'Cancha Norte', clienteNombre: 'Juan Pérez', clienteTelefono: '987654321',
      fechaReserva: '2099-01-01', horaInicio: '10:00:00', horaFin: '11:00:00', totalPago: 80, estadoReserva: 'CONFIRMADA' },
      { status: 201, statusText: 'Created' });
    httpMock.expectOne((r) => r.url === `${API}/reservas/disponibilidad`).flush(disponibilidad);

    expect(component.reservaCreada()?.id).toBe(7);
    expect(TestBed.inject(ToastService).toasts()[0]).toEqual(
      expect.objectContaining({ tipo: 'exito', titulo: 'Reserva #7 confirmada' }));
  });

  it('si el backend responde 409 (doble reserva) muestra el mensaje y recarga la grilla', async () => {
    await iniciar(true);
    component.seleccionar(component.slots()[0]);
    component.cliente.setValue({ clienteNombre: 'Ana', clienteTelefono: '', duracion: 1 });

    component.reservar();
    httpMock.expectOne(`${API}/reservas`).flush(
      { status: 409, mensaje: 'El horario seleccionado ya se encuentra reservado para esta cancha' },
      { status: 409, statusText: 'Conflict' }
    );
    httpMock.expectOne((r) => r.url === `${API}/reservas/disponibilidad`).flush(disponibilidad);
    await fixture.whenStable();

    const toast = TestBed.inject(ToastService).toasts().find((t) => t.tipo === 'error');
    expect(toast?.titulo).toBe('Horario no disponible');
    expect(toast?.detalle).toContain('ya se encuentra reservado');
  });

  it('preselecciona fecha y hora que llegan desde las tarjetas de inicio', async () => {
    TestBed.resetTestingModule();
    localStorage.clear();
    await TestBed.configureTestingModule({
      imports: [Reservar],
      providers: [
        provideRouter([]), provideHttpClient(), provideHttpClientTesting(),
        { provide: ActivatedRoute, useValue: { snapshot: { queryParamMap: convertToParamMap({ cancha: '1', fecha: '2099-01-01', hora: '10:00' }) } } }
      ]
    }).compileComponents();
    httpMock = TestBed.inject(HttpTestingController);
    fixture = TestBed.createComponent(Reservar);
    component = fixture.componentInstance;
    fixture.detectChanges();

    expect(component.busqueda.controls.fecha.value).toBe('2099-01-01');
    httpMock.expectOne((r) => r.url === `${API}/canchas`).flush({
      contenido: [{ id: 1, nombre: 'Cancha Norte', tipoGrass: 'Sintético', precioHora: 80, estado: 'DISPONIBLE' }],
      pagina: 0, tamanio: 100, totalElementos: 1, totalPaginas: 1
    });
    const req = httpMock.expectOne((r) => r.url === `${API}/reservas/disponibilidad`);
    expect(req.request.params.get('fecha')).toBe('2099-01-01');
    req.flush(disponibilidad);

    expect(component.inicioSeleccionado()).toBe('10:00');
  });
});
'@

Escribir 'components\reservar\reservar.ts' @'
import { Component, DestroyRef, OnInit, computed, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { HttpErrorResponse } from '@angular/common/http';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { CanchaService } from '../../services/cancha.service';
import { ReservaService } from '../../services/reserva.service';
import { AuthService } from '../../services/auth.service';
import { Cancha } from '../../models/cancha';
import { Disponibilidad, Reserva, ReservaRequest, hhmm, hoyISO } from '../../models/reserva';
import { mensajeDeError } from '../../models/api-error';
import { ToastService } from '../../services/toast.service';

/** Un bloque de 1 hora de la grilla ("18:00" → "19:00") y si se puede reservar. */
interface Slot {
  inicio: string;
  fin: string;
  estado: 'libre' | 'ocupado' | 'pasado';
}

/**
 * Página de reservas.
 * - Pública: elegir cancha y fecha → ver horarios libres/ocupados (GET /disponibilidad).
 * - Con sesión: seleccionar horario + datos del cliente → POST /api/reservas.
 *   Si otro usuario reservó ese horario antes, el backend responde 409 y se muestra el mensaje.
 */
@Component({
  selector: 'app-reservar',
  standalone: true,
  imports: [ReactiveFormsModule, RouterLink],
  templateUrl: './reservar.html',
  styleUrl: './reservar.css'
})
export class Reservar implements OnInit {
  private readonly fb = inject(FormBuilder);
  private readonly canchaService = inject(CanchaService);
  private readonly reservaService = inject(ReservaService);
  private readonly route = inject(ActivatedRoute);
  private readonly destroyRef = inject(DestroyRef);
  protected readonly auth = inject(AuthService);
  private readonly toast = inject(ToastService);

  readonly hoy = hoyISO();
  readonly duraciones = [1, 2, 3, 4];

  readonly busqueda = this.fb.nonNullable.group({
    idCancha: [0, [Validators.min(1)]],
    fecha: [this.hoy, [Validators.required]]
  });

  readonly cliente = this.fb.nonNullable.group({
    clienteNombre: ['', [Validators.required, Validators.maxLength(100)]],
    clienteTelefono: ['', [Validators.maxLength(20), Validators.pattern(/^[0-9+ ]*$/)]],
    duracion: [1, [Validators.required]]
  });

  readonly canchas = signal<Cancha[]>([]);
  readonly disponibilidad = signal<Disponibilidad | null>(null);
  readonly cargando = signal(false);
  readonly guardando = signal(false);
  readonly errorMessage = signal('');
  readonly reservaCreada = signal<Reserva | null>(null);

  /** Hora de inicio elegida en la grilla ("18:00"), o null. */
  readonly inicioSeleccionado = signal<string | null>(null);
  readonly duracion = signal(1);

  /** Grilla de 1 hora entre apertura y cierre, marcando ocupados y horas ya pasadas. */
  readonly slots = computed<Slot[]>(() => {
    const d = this.disponibilidad();
    if (!d) return [];
    const libres = new Set(d.libres.map((b) => hhmm(b.horaInicio)));
    const apertura = Number(hhmm(d.horaApertura).slice(0, 2));
    const cierre = Number(hhmm(d.horaCierre).slice(0, 2));
    const horaActual = new Date().getHours();
    const esHoy = d.fecha === this.hoy;

    const lista: Slot[] = [];
    for (let h = apertura; h < cierre; h++) {
      const inicio = `${String(h).padStart(2, '0')}:00`;
      const fin = `${String(h + 1).padStart(2, '0')}:00`;
      let estado: Slot['estado'] = libres.has(inicio) ? 'libre' : 'ocupado';
      if (estado === 'libre' && esHoy && h <= horaActual) estado = 'pasado';
      lista.push({ inicio, fin, estado });
    }
    return lista;
  });

  /** Hora de fin según inicio + duración, o null si algún bloque del rango no está libre. */
  readonly finSeleccionado = computed<string | null>(() => {
    const inicio = this.inicioSeleccionado();
    if (!inicio) return null;
    const slots = this.slots();
    const desde = slots.findIndex((s) => s.inicio === inicio);
    const rango = slots.slice(desde, desde + this.duracion());
    if (rango.length < this.duracion() || rango.some((s) => s.estado !== 'libre')) return null;
    return rango[rango.length - 1].fin;
  });

  readonly total = computed(() => (this.disponibilidad()?.precioHora ?? 0) * this.duracion());

  /** Hora que llegó en la URL (?hora=20:00) para seleccionarla cuando cargue la grilla. */
  private horaPendiente: string | null = null;

  ngOnInit(): void {
    // Preselección desde las tarjetas de inicio: /reservar?cancha=1&fecha=2026-12-05&hora=20:00
    const params = this.route.snapshot.queryParamMap;
    const fechaUrl = params.get('fecha');
    if (fechaUrl && /^\d{4}-\d{2}-\d{2}$/.test(fechaUrl) && fechaUrl >= this.hoy) {
      this.busqueda.controls.fecha.setValue(fechaUrl, { emitEvent: false });
    }
    const horaUrl = params.get('hora');
    this.horaPendiente = horaUrl && /^\d{2}:00$/.test(horaUrl) ? horaUrl : null;

    this.canchaService.getCanchas().subscribe({
      next: (lista) => {
        this.canchas.set(lista);
        const desdeUrl = Number(this.route.snapshot.queryParamMap.get('cancha'));
        const inicial = lista.find((c) => c.id === desdeUrl) ?? lista.find((c) => c.estado === 'DISPONIBLE') ?? lista[0];
        if (inicial) {
          this.busqueda.controls.idCancha.setValue(inicial.id);
        }
      },
      error: (err: HttpErrorResponse) =>
        this.errorMessage.set(mensajeDeError(err, 'No fue posible cargar las canchas.'))
    });

    this.busqueda.valueChanges
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe(() => this.consultar());

    this.cliente.controls.duracion.valueChanges
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe((valor) => this.duracion.set(Number(valor)));
  }

  consultar(): void {
    const { idCancha, fecha } = this.busqueda.getRawValue();
    if (!idCancha || !fecha) return;

    this.cargando.set(true);
    this.errorMessage.set('');
    this.inicioSeleccionado.set(null);
    this.reservaService.disponibilidad(Number(idCancha), fecha).subscribe({
      next: (d) => {
        this.disponibilidad.set(d);
        this.cargando.set(false);
        if (this.horaPendiente) {
          const slot = this.slots().find((s) => s.inicio === this.horaPendiente && s.estado === 'libre');
          this.horaPendiente = null;
          if (slot) {
            this.seleccionar(slot);
          }
        }
      },
      error: (err: HttpErrorResponse) => {
        this.disponibilidad.set(null);
        this.errorMessage.set(mensajeDeError(err, 'No fue posible consultar la disponibilidad.'));
        this.cargando.set(false);
      }
    });
  }

  seleccionar(slot: Slot): void {
    if (slot.estado !== 'libre') return;
    this.reservaCreada.set(null);
    this.errorMessage.set('');
    this.inicioSeleccionado.set(slot.inicio);
  }

  /** true si el slot está dentro del rango elegido (para pintarlo). */
  enSeleccion(slot: Slot): boolean {
    const inicio = this.inicioSeleccionado();
    const fin = this.finSeleccionado() ?? (inicio ? this.sumarHoras(inicio, 1) : null);
    return !!inicio && !!fin && slot.inicio >= inicio && slot.fin <= fin;
  }

  reservar(): void {
    const inicio = this.inicioSeleccionado();
    const fin = this.finSeleccionado();
    if (this.cliente.invalid || !inicio || !fin) {
      this.cliente.markAllAsTouched();
      return;
    }

    const { idCancha, fecha } = this.busqueda.getRawValue();
    const datos = this.cliente.getRawValue();
    const solicitud: ReservaRequest = {
      idCancha: Number(idCancha),
      clienteNombre: datos.clienteNombre.trim(),
      clienteTelefono: datos.clienteTelefono.trim() || null,
      fechaReserva: fecha,
      horaInicio: inicio,
      horaFin: fin,
      estadoReserva: 'CONFIRMADA'
    };

    this.guardando.set(true);
    this.errorMessage.set('');
    this.reservaService.crear(solicitud).subscribe({
      next: (reserva) => {
        this.guardando.set(false);
        this.reservaCreada.set(reserva);
        this.toast.exito(`Reserva #${reserva.id} confirmada`,
          `${reserva.canchaNombre}, ${reserva.fechaReserva} ${hhmm(reserva.horaInicio)}–${hhmm(reserva.horaFin)} · S/ ${reserva.totalPago}`);
        this.cliente.reset({ clienteNombre: '', clienteTelefono: '', duracion: 1 });
        this.consultar(); // refresca la grilla: el horario ya aparece ocupado
      },
      error: (err: HttpErrorResponse) => {
        this.guardando.set(false);
        // 409: alguien reservó ese horario antes (doble reserva evitada por el backend).
        if (err.status === 409) {
          this.consultar(); // la grilla se actualiza y muestra el horario ocupado
          this.toast.error('Horario no disponible', mensajeDeError(err, 'Ese horario ya fue reservado.'));
        } else if (err.status !== 0) {
          this.toast.error('No se pudo registrar la reserva', mensajeDeError(err, 'Intenta nuevamente.'));
        }
      }
    });
  }

  invalido(campo: 'clienteNombre' | 'clienteTelefono'): boolean {
    const control = this.cliente.controls[campo];
    return control.invalid && control.touched;
  }

  protected readonly hhmm = hhmm;

  private sumarHoras(hora: string, horas: number): string {
    return `${String(Number(hora.slice(0, 2)) + horas).padStart(2, '0')}:00`;
  }
}
'@

Escribir 'models\cancha.ts' @'
/**
 * Valores válidos de estado. Deben coincidir con el enum EstadoCancha.java del backend.
 */
export type EstadoCancha = 'DISPONIBLE' | 'MANTENIMIENTO' | 'INACTIVA';

/** Lista para llenar <select> en los formularios. */
export const ESTADOS_CANCHA: readonly EstadoCancha[] = ['DISPONIBLE', 'MANTENIMIENTO', 'INACTIVA'];

/** Modalidades de juego (Modalidad.java). */
export type Modalidad = 'FUTBOL_5' | 'FUTBOL_6' | 'FUTBOL_7' | 'FUTBOL_8' | 'FUTBOL_9' | 'FUTBOL_11';

/** Para el <select> del formulario: etiqueta y jugadores por defecto (los dos equipos). */
export const MODALIDADES: readonly { valor: Modalidad; etiqueta: string; jugadores: number }[] = [
  { valor: 'FUTBOL_5', etiqueta: 'Fútbol 5', jugadores: 10 },
  { valor: 'FUTBOL_6', etiqueta: 'Fútbol 6', jugadores: 12 },
  { valor: 'FUTBOL_7', etiqueta: 'Fútbol 7', jugadores: 14 },
  { valor: 'FUTBOL_8', etiqueta: 'Fútbol 8', jugadores: 16 },
  { valor: 'FUTBOL_9', etiqueta: 'Fútbol 9', jugadores: 18 },
  { valor: 'FUTBOL_11', etiqueta: 'Fútbol 11', jugadores: 22 }
];

/** "FUTBOL_7" → "Fútbol 7" */
export function nombreModalidad(m: string | null | undefined): string {
  return MODALIDADES.find((x) => x.valor === m)?.etiqueta ?? '';
}

/** Lo que devuelve el backend (GET). Tiene la misma forma que CanchaResponse.java. */
export interface Cancha {
  id: number;
  nombre: string;
  tipoGrass: string;
  precioHora: number;
  estado: EstadoCancha;
  /** Detalles opcionales (fase 3). */
  imagenUrl?: string | null;
  modalidad?: Modalidad | null;
  capacidadJugadores?: number | null;
}

/** Lo que se envía al backend en POST y PUT (sin id: lo genera la base de datos). */
export type CanchaRequest = Omit<Cancha, 'id'>;

/** Respuesta de PATCH /api/canchas/{id}/estado (CambioEstadoCanchaResponse.java). */
export interface CambioEstadoCancha {
  cancha: Cancha;
  /** Reservas activas desde hoy en una cancha que ya no está DISPONIBLE (0 si vuelve a DISPONIBLE). */
  reservasFuturasAfectadas: number;
}

/** GET /api/canchas/disponibilidad?fecha= (DisponibilidadDiaResponse.java). Público. */
export interface DisponibilidadDia {
  idCancha: number;
  nombre: string;
  tipoGrass: string;
  precioHora: number;
  estado: EstadoCancha;
  imagenUrl: string | null;
  modalidad: Modalidad | null;
  capacidadJugadores: number | null;
  fecha: string;
  horasTotales: number;
  horasReservadas: number;
  /** Bloques de 1 hora que aún se pueden reservar (si es hoy, sin contar los que ya pasaron). */
  horasLibres: number;
  /** "HH:mm" o "HH:mm:ss"; null si no queda ninguno. */
  proximoLibre: string | null;
}
'@

Escribir 'recinto.config.ts' @'
/**
 * Datos del recinto que se muestran en la página de inicio.
 * ✏️ Reemplázalos por los datos reales del recinto.
 */
export const RECINTO = {
  nombre: 'Complejo Deportivo',
  direccion: 'Av. Principal 123',
  distrito: 'Lima',
  horario: 'Todos los días de 08:00 a 23:00'
};
'@

Escribir 'services\cancha.service.ts' @'
import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable, map } from 'rxjs';
import { CambioEstadoCancha, Cancha, CanchaRequest, DisponibilidadDia, EstadoCancha } from '../models/cancha';
import { PageResponse } from '../models/page-response';
import { API_URL } from '../api.config';

@Injectable({
  providedIn: 'root'
})
export class CanchaService {
  private readonly http = inject(HttpClient);
  private readonly apiUrl = `${API_URL}/canchas`;

  /**
   * GET /api/canchas?page=0&size=20 → página completa (contenido + datos de paginación). Público.
   * Spring usa page (empieza en 0) y size (máximo 100).
   */
  listar(page = 0, size = 20): Observable<PageResponse<Cancha>> {
    const params = new HttpParams().set('page', page).set('size', size);
    return this.http.get<PageResponse<Cancha>>(this.apiUrl, { params });
  }

  /** Atajo para el listado actual: devuelve solo el arreglo de canchas. */
  getCanchas(): Observable<Cancha[]> {
    return this.listar(0, 100).pipe(map((respuesta) => respuesta.contenido));
  }

  /** GET /api/canchas/disponibilidad?fecha=yyyy-MM-dd → resumen del día de todas las canchas. Público. */
  disponibilidadDia(fecha: string): Observable<DisponibilidadDia[]> {
    return this.http.get<DisponibilidadDia[]>(`${this.apiUrl}/disponibilidad`, { params: new HttpParams().set('fecha', fecha) });
  }

  /** GET /api/canchas/{id}. Público. */
  obtener(id: number): Observable<Cancha> {
    return this.http.get<Cancha>(`${this.apiUrl}/${id}`);
  }

  /** POST /api/canchas → 201 con la cancha creada. Requiere JWT. */
  crear(cancha: CanchaRequest): Observable<Cancha> {
    return this.http.post<Cancha>(this.apiUrl, cancha);
  }

  /** PUT /api/canchas/{id} → 200 con la cancha actualizada. Requiere JWT. */
  actualizar(id: number, cancha: CanchaRequest): Observable<Cancha> {
    return this.http.put<Cancha>(`${this.apiUrl}/${id}`, cancha);
  }

  /** PATCH /api/canchas/{id}/estado → cambia solo el estado. Requiere JWT. */
  cambiarEstado(id: number, estado: EstadoCancha): Observable<CambioEstadoCancha> {
    return this.http.patch<CambioEstadoCancha>(`${this.apiUrl}/${id}/estado`, { estado });
  }

  /** DELETE /api/canchas/{id} → 204. Requiere JWT. */
  eliminar(id: number): Observable<void> {
    return this.http.delete<void>(`${this.apiUrl}/${id}`);
  }
}
'@

Write-Host "`nListo: 16 archivos escritos." -ForegroundColor Cyan
