import { Component, OnInit, inject, signal } from '@angular/core';
import { RouterLink } from '@angular/router';
import { PostService } from '../../services/post.service';
import { Post } from '../../models/post';

@Component({
  selector: 'app-posts-list',
  standalone: true,
  imports: [RouterLink],
  templateUrl: './posts-list.html',
  styleUrl: './posts-list.css'
})
export class PostsList implements OnInit {
  private readonly postService = inject(PostService);

  posts = signal<Post[]>([]);
  loading = signal(true);
  errorMessage = signal('');

  ngOnInit(): void {
    this.postService.getPosts().subscribe({
      next: (data) => {
        this.posts.set(data);
        this.loading.set(false);
      },
      error: () => {
        this.errorMessage.set('No fue posible cargar las publicaciones.');
        this.loading.set(false);
      }
    });
  }
}
