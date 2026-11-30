import { Routes } from '@angular/router';
import { Home } from './components/home/home';
import { CanchasList } from './components/canchas-list/canchas-list';
import { Login } from './components/login/login';
import { Admin } from './components/admin/admin';
import { AdminCanchas } from './components/admin-canchas/admin-canchas';
import { CanchaForm } from './components/cancha-form/cancha-form';
import { Reservar } from './components/reservar/reservar';
import { AdminReservas } from './components/admin-reservas/admin-reservas';
import { authGuard } from './guards/auth.guard';

export const routes: Routes = [
  { path: '', component: Home, title: 'Inicio | Gestión de Canchas' },
  { path: 'canchas', component: CanchasList, title: 'Listado de canchas' },
  { path: 'reservar', component: Reservar, title: 'Reservar cancha' },
  { path: 'login', component: Login, title: 'Iniciar sesión' },
  {
    path: 'admin',
    canActivate: [authGuard],
    children: [
      { path: '', component: Admin, title: 'Administración' },
      { path: 'canchas', component: AdminCanchas, title: 'Administrar canchas' },
      { path: 'canchas/nueva', component: CanchaForm, title: 'Nueva cancha' },
      { path: 'canchas/:id/editar', component: CanchaForm, title: 'Editar cancha' },
      { path: 'reservas', component: AdminReservas, title: 'Reservas' }
    ]
  },
  { path: '**', redirectTo: '' }
];
