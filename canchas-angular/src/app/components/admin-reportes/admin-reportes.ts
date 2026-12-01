import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { ReporteService } from '../../services/reporte.service';
import { ToastService } from '../../services/toast.service';
import { Reporte } from '../../models/reporte';
import { mensajeDeError } from '../../models/api-error';

type Periodo = 'mes' | 'mesPasado' | 'dias30' | 'anio' | 'personalizado';

/** Fecha local "yyyy-MM-dd". */
function iso(d: Date): string {
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
}

const MESES = ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'];

/**
 * Reportes de gestión (solo administrador). Gráficos dibujados con CSS, sin librerías externas.
 */
@Component({
  selector: 'app-admin-reportes',
  standalone: true,
  imports: [FormsModule, RouterLink],
  templateUrl: './admin-reportes.html',
  styleUrl: './admin-reportes.css'
})
export class AdminReportes implements OnInit {
  private readonly reporteService = inject(ReporteService);
  private readonly toast = inject(ToastService);

  readonly periodos: { id: Periodo; titulo: string }[] = [
    { id: 'mes', titulo: 'Este mes' },
    { id: 'mesPasado', titulo: 'Mes pasado' },
    { id: 'dias30', titulo: 'Últimos 30 días' },
    { id: 'anio', titulo: 'Este año' },
    { id: 'personalizado', titulo: 'Personalizado' }
  ];

  readonly periodo = signal<Periodo>('mes');
  desde = '';
  hasta = '';

  readonly reporte = signal<Reporte | null>(null);
  readonly cargando = signal(false);
  readonly descargando = signal(false);
  readonly errorMessage = signal('');

  readonly maxIngresoMes = computed(() => Math.max(1, ...(this.reporte()?.ingresosPorMes.map((m) => m.ingresos) ?? [0])));
  readonly sinDatos = computed(() => this.reporte()?.indicadores.reservas === 0);

  ngOnInit(): void {
    this.elegir('mes');
  }

  /** Calcula el rango del período y consulta (salvo "personalizado", que espera a "Aplicar"). */
  elegir(p: Periodo): void {
    this.periodo.set(p);
    const hoy = new Date();
    const y = hoy.getFullYear();
    const m = hoy.getMonth();
    switch (p) {
      case 'mes':
        [this.desde, this.hasta] = [iso(new Date(y, m, 1)), iso(new Date(y, m + 1, 0))];
        break;
      case 'mesPasado':
        [this.desde, this.hasta] = [iso(new Date(y, m - 1, 1)), iso(new Date(y, m, 0))];
        break;
      case 'dias30':
        [this.desde, this.hasta] = [iso(new Date(y, m, hoy.getDate() - 29)), iso(hoy)];
        break;
      case 'anio':
        [this.desde, this.hasta] = [iso(new Date(y, 0, 1)), iso(new Date(y, 11, 31))];
        break;
      case 'personalizado':
        return;
    }
    this.consultar();
  }

  consultar(): void {
    if (!this.desde || !this.hasta || this.hasta < this.desde) {
      this.errorMessage.set('Elige un rango válido: la fecha "hasta" no puede ser anterior a "desde".');
      return;
    }
    this.cargando.set(true);
    this.errorMessage.set('');
    this.reporteService.resumen(this.desde, this.hasta).subscribe({
      next: (r) => {
        this.reporte.set(r);
        this.cargando.set(false);
      },
      error: (err: HttpErrorResponse) => {
        this.reporte.set(null);
        this.errorMessage.set(mensajeDeError(err, 'No fue posible generar el reporte.'));
        this.cargando.set(false);
      }
    });
  }

  descargarCsv(): void {
    this.descargando.set(true);
    this.reporteService.csv(this.desde, this.hasta).subscribe({
      next: (blob) => {
        const url = URL.createObjectURL(blob);
        const a = document.createElement('a');
        a.href = url;
        a.download = `reservas_${this.desde}_${this.hasta}.csv`;
        a.click();
        URL.revokeObjectURL(url);
        this.descargando.set(false);
        this.toast.exito('CSV descargado', 'Ábrelo con Excel o Google Sheets.');
      },
      error: (err: HttpErrorResponse) => {
        this.descargando.set(false);
        this.toast.error('No se pudo descargar el CSV', mensajeDeError(err, 'Intenta nuevamente.'));
      }
    });
  }

  /** "2026-11" → "Nov 2026" */
  /** Fase 6: participación de cada medio de pago en los ingresos (Yape, efectivo, por cobrar). */
  readonly porMetodo = computed(() => {
    const lista = this.reporte()?.porMetodo ?? [];
    const total = lista.reduce((suma, m) => suma + m.ingresos, 0);
    return lista.map((m) => ({ ...m, porcentaje: total > 0 ? Math.round((m.ingresos / total) * 1000) / 10 : 0 }));
  });

  nombreMetodo(metodo: string): string {
    switch (metodo) {
      case 'YAPE':
        return 'Yape (en línea)';
      case 'EFECTIVO':
        return 'Efectivo / en el recinto';
      default:
        return 'Por cobrar';
    }
  }

  nombreMes(mes: string): string {
    const [anio, m] = mes.split('-');
    return `${MESES[Number(m) - 1]} ${anio}`;
  }

  alturaBarra(ingresos: number): number {
    return Math.round((ingresos / this.maxIngresoMes()) * 100);
  }

  /** Intensidad del color del mapa de calor (0 = sin reservas). */
  intensidad(valor: number): number {
    const max = this.reporte()?.mapaCalor.maximo ?? 0;
    return max === 0 || valor === 0 ? 0 : Math.max(0.15, valor / max);
  }

  soles(valor: number): string {
    return `S/ ${valor.toLocaleString('es-PE', { minimumFractionDigits: 0, maximumFractionDigits: 2 })}`;
  }
}