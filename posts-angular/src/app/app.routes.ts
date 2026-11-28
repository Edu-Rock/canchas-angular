import { Routes } from '@angular/router';
import { Home } from './components/home/home';
import { PostsList } from './components/posts-list/posts-list';
import { CreatePostComponent } from './components/create-post/create-post';
import { EditPostComponent } from './components/edit-post/edit-post';
import { DeletePostComponent } from './components/delete-post/delete-post';

export const routes: Routes = [
  { path: '', component: Home, title: 'Inicio' },
  { path: 'posts', component: PostsList, title: 'Listado de posts' },
  { path: 'posts/new', component: CreatePostComponent, title: 'Crear publicación' },
  { path: 'posts/:id/edit', component: EditPostComponent, title: 'Editar publicación' },
  { path: 'posts/:id/delete', component: DeletePostComponent, title: 'Eliminar publicación' },
  { path: '**', redirectTo: '' }
];