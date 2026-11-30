import { Component, OnInit, computed, inject, input, output, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { FormBuilder, FormControl, ReactiveFormsModule, Validators } from '@angular/forms';
import { CampeonatoService } from '../../../services/campeonato.service';
import { Equipo, GolRequest, NOMBRE_FASE, Partido, ResultadoRequest } from '../../../models/campeonato';
import { mensajeDeError } from '../../../models/api-error';

/**
 * Registrar o corregir el resultado de un partido: marcador, penales (solo eliminatoria con empate)
 * y goles por jugador. Replica las validaciones del backend antes de enviar.
 */
@Component({
  selector: 'app-resultado-form',
  standalone: true,
  imports: [ReactiveFormsModule],
  templateUrl: './resultado-form.html',
  styleUrl: './resultado-form.css'
})
export class ResultadoForm implements OnInit {
  private readonly fb = inject(FormBuilder);
  private readonly campeonatoService = inject(CampeonatoService);

  readonly partido = input.required<Partido>();
  readonly local = input<Equipo | undefined>();
  readonly visitante = input<Equipo | undefined>();
  readonly guardado = output<Partido>();
  readonly cancelar = output<void>();

  readonly form = this.fb.nonNullable.group({
    golesLocal: [0, [Validators.required, Validators.min(0), Validators.max(99)]],
    golesVisitante: [0, [Validators.required, Validators.min(0), Validators.max(99)]],
    penalesLocal: [null as number | null, [Validators.min(0)]],
    penalesVisitante: [null as number | null, [Validators.min(0)]]
  });

  /** Goles por jugador: idJugador → control con la cantidad (0 = no anotó). */
  readonly golesPorJugador = new Map<number, FormControl<number>>();

  readonly guardando = signal(false);
  readonly errorMessage = signal('');

  readonly titulo = computed(() => {
    const p = this.partido();
    return p.fase === 'GRUPOS' ? `Grupo ${p.grupo} · Fecha ${p.jornada}` : NOMBRE_FASE[p.fase];
  });

  ngOnInit(): void {
    const p = this.partido();
    if (p.estado === 'JUGADO') {
      this.form.setValue({
        golesLocal: p.golesLocal ?? 0,
        golesVisitante: p.golesVisitante ?? 0,
        penalesLocal: p.penalesLocal,
        penalesVisitante: p.penalesVisitante
      });
    }
    for (const j of [...(this.local()?.jugadores ?? []), ...(this.visitante()?.jugadores ?? [])]) {
      const previo = p.goles.find((g) => g.idJugador === j.id)?.cantidad ?? 0;
      this.golesPorJugador.set(j.id, new FormControl(previo, { nonNullable: true, validators: [Validators.min(0)] }));
    }
  }

  control(idJugador: number): FormControl<number> {
    return this.golesPorJugador.get(idJugador) as FormControl<number>;
  }

  /** En eliminatoria, si el marcador queda empatado hay que registrar penales. */
  pidePenales(): boolean {
    const v = this.form.getRawValue();
    return this.partido().fase !== 'GRUPOS' && Number(v.golesLocal) === Number(v.golesVisitante);
  }

  guardar(): void {
    this.errorMessage.set('');
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      this.errorMessage.set('Revisa el marcador: los goles van de 0 a 99.');
      return;
    }
    const v = this.form.getRawValue();
    const gl = Number(v.golesLocal);
    const gv = Number(v.golesVisitante);
    let pl: number | null = null;
    let pv: number | null = null;
    if (this.pidePenales()) {
      if (v.penalesLocal === null || v.penalesVisitante === null || String(v.penalesLocal) === '' || String(v.penalesVisitante) === '') {
        this.errorMessage.set('Empate en eliminatoria: registra el resultado de los penales.');
        return;
      }
      pl = Number(v.penalesLocal);
      pv = Number(v.penalesVisitante);
      if (pl === pv) {
        this.errorMessage.set('Los penales no pueden terminar empatados.');
        return;
      }
    }

    const goles: GolRequest[] = [];
    let sumaLocal = 0;
    let sumaVisitante = 0;
    for (const [idJugador, control] of this.golesPorJugador) {
      const cantidad = Number(control.value);
      if (!cantidad || cantidad < 0) continue;
      goles.push({ idJugador, cantidad });
      if (this.local()?.jugadores.some((j) => j.id === idJugador)) sumaLocal += cantidad;
      else sumaVisitante += cantidad;
    }
    if (sumaLocal > gl || sumaVisitante > gv) {
      this.errorMessage.set('La suma de goles de los jugadores no puede superar el marcador de su equipo.');
      return;
    }

    const resultado: ResultadoRequest = { golesLocal: gl, golesVisitante: gv, penalesLocal: pl, penalesVisitante: pv, goles };
    this.guardando.set(true);
    this.campeonatoService.registrarResultado(this.partido().id, resultado).subscribe({
      next: (p) => {
        this.guardando.set(false);
        this.guardado.emit(p);
      },
      error: (err: HttpErrorResponse) => {
        this.guardando.set(false);
        this.errorMessage.set(mensajeDeError(err, 'No fue posible guardar el resultado.'));
      }
    });
  }
}
