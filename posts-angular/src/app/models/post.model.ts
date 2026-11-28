export interface Post {
  id: number;
  title: string;
  content: string;
  createdAt?: string;
}

// Lo que se envía al crear o editar (sin id)
export interface CreatePost {
  title: string;
  content: string;
}