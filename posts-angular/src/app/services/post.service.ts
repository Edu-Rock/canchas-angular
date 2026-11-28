import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpResponse } from '@angular/common/http';
import { Observable } from 'rxjs';
import { Post } from '../models/post';
import { CreatePost } from '../models/create-post';

@Injectable({ providedIn: 'root' })
export class PostService {
  private readonly http = inject(HttpClient);
  private readonly apiUrl = 'https://jsonplaceholder.typicode.com/posts';

  // GET: listado
  getPosts(): Observable<Post[]> {
    return this.http.get<Post[]>(this.apiUrl);
  }

  // GET: un post por id
  getPost(id: number): Observable<Post> {
    return this.http.get<Post>(`${this.apiUrl}/${id}`);
  }

  // POST: crear
  createPost(data: CreatePost): Observable<Post> {
    return this.http.post<Post>(this.apiUrl, data);
  }

  // PUT: reemplazar el post completo
  updatePost(id: number, post: Post): Observable<Post> {
    return this.http.put<Post>(`${this.apiUrl}/${id}`, post);
  }

  // PATCH: actualizar solo algunos campos
  patchPost(id: number, changes: Partial<Post>): Observable<Post> {
    return this.http.patch<Post>(`${this.apiUrl}/${id}`, changes);
  }

  // DELETE: devuelve la respuesta completa (código HTTP + cuerpo)
  deletePost(id: number): Observable<HttpResponse<object>> {
    return this.http.delete<object>(`${this.apiUrl}/${id}`, { observe: 'response' });
  }
}