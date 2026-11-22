export interface Cancha {
  id: number;
  nombre: string;
  tipoGrass: string;
  precioHora: number;
  estado: string;
}

export interface PageResponse<T> {
  content: T[];
  page?: number;
  size?: number;
  totalElements?: number;
  totalPages?: number;
}
