import { Routes } from '@angular/router';
import { Home } from './components/home/home';
import { CanchasList } from './components/canchas-list/canchas-list';
import { Login } from './components/login/login';
import { Admin } from './components/admin/admin';
import { AdminCanchas } from './components/admin-canchas/admin-canchas';
import { CanchaForm } from './components/cancha-form/cancha-form';
import { Reservar } from './components/reservar/reservar';
import { AdminReservas } from './components/admin-reservas/admin-reservas';
import { CampeonatosList } from './components/campeonatos-list/campeonatos-list';
import { CampeonatoDetalle } from './components/campeonato-detalle/campeonato-detalle';
import { AdminCampeonatos } from './components/admin-campeonatos/admin-campeonatos';
import { CampeonatoForm } from './components/campeonato-form/campeonato-form';
import { AdminTorneo } from './components/admin-torneo/admin-torneo';
import { AdminReportes } from './components/admin-reportes/admin-reportes';
import { MisReservas } from './components/mis-reservas/mis-reservas';
import { authGuard } from './guards/auth.guard';
import { adminGuard } from './guards/admin.guard';

export const routes: Routes = [
  { path: '', component: Home, title: 'Inicio | Gestión de Canchas' },
  { path: 'canchas', component: CanchasList, title: 'Listado de canchas' },
  { path: 'reservar', component: Reservar, title: 'Reservar cancha' },
  { path: 'campeonatos', component: CampeonatosList, title: 'Campeonatos' },
  { path: 'campeonatos/:id', component: CampeonatoDetalle, title: 'Campeonato' },
  { path: 'login', component: Login, title: 'Iniciar sesión' },
  { path: 'mis-reservas', component: MisReservas, canActivate: [authGuard], title: 'Mis reservas' },
  {
    path: 'admin',
    canActivate: [adminGuard],
    children: [
      { path: '', component: Admin, title: 'Administración' },
      { path: 'canchas', component: AdminCanchas, title: 'Administrar canchas' },
      { path: 'canchas/nueva', component: CanchaForm, title: 'Nueva cancha' },
      { path: 'canchas/:id/editar', component: CanchaForm, title: 'Editar cancha' },
      { path: 'reservas', component: AdminReservas, title: 'Reservas' },
      { path: 'campeonatos', component: AdminCampeonatos, title: 'Administrar campeonatos' },
      { path: 'campeonatos/nuevo', component: CampeonatoForm, title: 'Nuevo campeonato' },
      { path: 'campeonatos/:id/editar', component: CampeonatoForm, title: 'Editar campeonato' },
      { path: 'campeonatos/:id/gestion', component: AdminTorneo, title: 'Gestionar torneo' },
      { path: 'reportes', component: AdminReportes, title: 'Reportes' }
    ]
  },
  { path: '**', redirectTo: '' }
];