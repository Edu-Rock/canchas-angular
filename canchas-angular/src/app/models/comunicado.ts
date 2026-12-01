/** Tipos de comunicado (TipoComunicado.java). Definen el icono y el color. */
export type TipoComunicado = 'AVISO' | 'TORNEO' | 'CANCHA' | 'PROMOCION';

export const TIPOS_COMUNICADO: { valor: TipoComunicado; nombre: string; icono: string }[] = [
  { valor: 'AVISO', nombre: 'Aviso', icono: '📢' },
  { valor: 'TORNEO', nombre: 'Torneo', icono: '🏆' },
  { valor: 'CANCHA', nombre: 'Cancha', icono: '⚽' },
  { valor: 'PROMOCION', nombre: 'Promoción', icono: '🎉' }
];

export function iconoComunicado(tipo: TipoComunicado): string {
  return TIPOS_COMUNICADO.find((t) => t.valor === tipo)?.icono ?? '📢';
}

/** Respuesta del backend (ComunicadoResponse.java). */
export interface Comunicado {
  id: number;
  titulo: string;
  contenido: string;
  tipo: TipoComunicado;
  fijado: boolean;
  /** true = lo publicó el sistema (aviso automático). */
  automatico: boolean;
  /** "yyyy-MM-ddTHH:mm:ss" */
  fechaPublicacion: string;
  venceEl: string | null;
  /** Ruta interna para "Ver más" (ej. /campeonatos/5). */
  enlace: string | null;
  vigente: boolean;
}

/** Cuerpo de POST y PUT (ComunicadoRequest.java). */
export interface ComunicadoRequest {
  titulo: string;
  contenido: string;
  tipo: TipoComunicado;
  fijado: boolean;
  venceEl: string | null;
  enlace: string | null;
}