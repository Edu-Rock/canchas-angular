/** GET /api/reportes/resumen (ReporteResponse.java). Solo administrador. */
export interface Reporte {
  desde: string;
  hasta: string;
  indicadores: Indicadores;
  ingresosPorMes: Mes[];
  porCancha: PorCancha[];
  mapaCalor: MapaCalor;
  clientesFrecuentes: ClienteFrecuente[];
  /** Agregado en la fase 6: Yape vs efectivo vs por cobrar. */
  porMetodo?: PorMetodo[];
}

/** metodo: YAPE, EFECTIVO (en el recinto o confirmada por el admin) o POR_COBRAR (pendiente sin pago). */
export interface PorMetodo {
  metodo: 'YAPE' | 'EFECTIVO' | 'POR_COBRAR';
  reservas: number;
  ingresos: number;
}

export interface Indicadores {
  ingresos: number;
  reservas: number;
  horasReservadas: number;
  /** % de horas reservadas sobre las disponibles. */
  ocupacion: number;
  ticketPromedio: number;
  canceladas: number;
  tasaCancelacion: number;
}

/** mes: "yyyy-MM" */
export interface Mes {
  mes: string;
  ingresos: number;
  reservas: number;
}

export interface PorCancha {
  idCancha: number;
  cancha: string;
  reservas: number;
  horas: number;
  ingresos: number;
  ocupacion: number;
}

/** valores[d][h]: d = 0 lunes … 6 domingo; h = índice en "horas". */
export interface MapaCalor {
  dias: string[];
  horas: number[];
  valores: number[][];
  maximo: number;
}

export interface ClienteFrecuente {
  nombre: string;
  telefono: string | null;
  reservas: number;
  horas: number;
  gasto: number;
}