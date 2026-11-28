import { Component, OnInit, inject, signal } from '@angular/core';
import { JsonPipe } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, Validators } from '@angular/forms';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { PostService } from '../../services/post.service';
import { Post } from '../../models/post';

@Component({
  selector: 'app-edit-post',
  standalone: true,
  imports: [ReactiveFormsModule, RouterLink, JsonPipe],
  templateUrl: './edit-post.html',
  styleUrl: './edit-post.css'
})
export class EditPostComponent implements OnInit {
  private readonly fb = inject(FormBuilder);
  private readonly route = inject(ActivatedRoute);
  private readonly postService = inject(PostService);

  postId = 0;

  postForm = this.fb.nonNullable.group({
    title: ['', [Validators.required, Validators.minLength(3)]],
    body: ['', [Validators.required, Validators.minLength(5)]],
    userId: [1, [Validators.required, Validators.min(1)]]
  });

  // Se usan signals para que la vista se actualice al llegar la respuesta HTTP
  updatedPost = signal<Post | null>(null);
  usedMethod = signal<'PUT' | 'PATCH' | null>(null);
  loadingPost = signal(true);
  saving = signal(false);
  errorMessage = signal('');

  ngOnInit(): void {
    // Lee el id desde la URL: /posts/:id/edit
    this.postId = Number(this.route.snapshot.paramMap.get('id'));

    // GET: precarga el formulario con los datos actuales
    this.postService.getPost(this.postId).subscribe({
      next: (post) => {
        this.postForm.setValue({
          title: post.title,
          body: post.body,
          userId: post.userId
        });
        this.loadingPost.set(false);
      },
      error: () => {
        this.errorMessage.set(`No se encontró la publicación con id ${this.postId}.`);
        this.loadingPost.set(false);
      }
    });
  }

  // PUT: envía el objeto completo (id + todos los campos)
  updateWithPut(): void {
    if (this.postForm.invalid || this.saving()) {
      this.postForm.markAllAsTouched();
      return;
    }

    const data: Post = { id: this.postId, ...this.postForm.getRawValue() };
    this.startSaving('PUT');

    this.postService.updatePost(this.postId, data).subscribe({
      next: (response) => this.finishSaving(response),
      error: () => this.failSaving()
    });
  }

  // PATCH (opcional): envía solo el campo título
  updateTitleWithPatch(): void {
    const titleControl = this.postForm.controls.title;
    if (titleControl.invalid || this.saving()) {
      titleControl.markAsTouched();
      return;
    }

    this.startSaving('PATCH');

    this.postService.patchPost(this.postId, { title: titleControl.value }).subscribe({
      next: (response) => this.finishSaving(response),
      error: () => this.failSaving()
    });
  }

  private startSaving(method: 'PUT' | 'PATCH'): void {
    this.saving.set(true);
    this.usedMethod.set(method);
    this.errorMessage.set('');
    this.updatedPost.set(null);
  }

  private finishSaving(response: Post): void {
    this.updatedPost.set(response);
    this.saving.set(false);
  }

  private failSaving(): void {
    this.errorMessage.set('No fue posible actualizar la publicación. Intente nuevamente.');
    this.saving.set(false);
  }
}
