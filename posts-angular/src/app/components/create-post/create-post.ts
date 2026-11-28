import { Component, inject } from '@angular/core';
import { JsonPipe } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, Validators } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { PostService } from '../../services/post.service';
import { Post } from '../../models/post';
import { CreatePost } from '../../models/create-post';

@Component({
  selector: 'app-create-post',
  standalone: true,
  imports: [ReactiveFormsModule, RouterLink, JsonPipe],
  templateUrl: './create-post.html',
  styleUrl: './create-post.css'
})
export class CreatePostComponent {
  private readonly fb = inject(FormBuilder);
  private readonly postService = inject(PostService);

  postForm = this.fb.nonNullable.group({
    title: ['', [Validators.required, Validators.minLength(3)]],
    body: ['', [Validators.required, Validators.minLength(5)]],
    userId: [1, [Validators.required, Validators.min(1)]]
  });

  createdPost: Post | null = null;
  loading = false;
  errorMessage = '';

  submitPost(): void {
    if (this.postForm.invalid || this.loading) {
      this.postForm.markAllAsTouched();
      return;
    }

    const data: CreatePost = this.postForm.getRawValue();
    this.loading = true;
    this.errorMessage = '';
    this.createdPost = null;

    this.postService.createPost(data).subscribe({
      next: (response) => {
        this.createdPost = response;
        this.loading = false;
        this.postForm.reset({ title: '', body: '', userId: 1 });
      },
      error: () => {
        this.errorMessage = 'No fue posible crear la publicación. Intente nuevamente.';
        this.loading = false;
      }
    });
  }
}