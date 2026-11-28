import { Component, OnInit, inject, signal } from '@angular/core';
import { JsonPipe } from '@angular/common';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { PostService } from '../../services/post.service';
import { Post } from '../../models/post';

@Component({
  selector: 'app-delete-post',
  standalone: true,
  imports: [RouterLink, JsonPipe],
  templateUrl: './delete-post.html',
  styleUrl: './delete-post.css'
})
export class DeletePostComponent implements OnInit {
  private readonly route = inject(ActivatedRoute);
  private readonly postService = inject(PostService);

  postId = 0;

  // Se usan signals para que la vista se actualice al llegar la respuesta HTTP
  post = signal<Post | null>(null);
  loadingPost = signal(true);
  deleting = signal(false);
  deleted = signal(false);
  statusCode = signal<number | null>(null);
  responseBody = signal<object | null>(null);
  errorMessage = signal('');

  ngOnInit(): void {
    // Lee el id desde la URL: /posts/:id/delete
    this.postId = Number(this.route.snapshot.paramMap.get('id'));

    // GET: muestra la publicación antes de confirmar
    this.postService.getPost(this.postId).subscribe({
      next: (post) => {
        this.post.set(post);
        this.loadingPost.set(false);
      },
      error: () => {
        this.errorMessage.set(`No se encontró la publicación con id ${this.postId}.`);
        this.loadingPost.set(false);
      }
    });
  }

  // DELETE: elimina la publicación y muestra el código HTTP recibido
  deletePost(): void {
    if (this.deleting() || this.deleted()) {
      return;
    }

    this.deleting.set(true);
    this.errorMessage.set('');

    this.postService.deletePost(this.postId).subscribe({
      next: (response) => {
        this.statusCode.set(response.status);
        this.responseBody.set(response.body);
        this.deleted.set(true);
        this.deleting.set(false);
      },
      error: () => {
        this.errorMessage.set('No fue posible eliminar la publicación. Intente nuevamente.');
        this.deleting.set(false);
      }
    });
  }
}
