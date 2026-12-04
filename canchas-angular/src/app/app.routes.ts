import { Routes } from '@angular/router';
import { Home } from './components/home/home';
import { CanchasList } from './components/canchas-list/canchas-list';
import { authGuard } from './guards/auth.guard';
import { adminGuard } from './guards/admin.guard';

/**
 * Con la aplicación solo se cargan el inicio y el listado de canchas (lo primero que ve un visitante).
 * Reservar, campeonatos, el inicio de sesión, la administración y "Mis reservas" se cargan bajo demanda (loadComponent = lazy loading):
 * un visitante que solo mira las canchas no descarga el código del panel de administración.
 */
export const routes: Routes = [
  { path: '', component: Home, title: 'Inicio | Gestión de Canchas' },
  { path: 'canchas', component: CanchasList, title: 'Listado de canchas' },
  { path: 'reservar', title: 'Reservar cancha',
    loadComponent: () => import('./components/reservar/reservar').then((m) => m.Reservar) },
  { path: 'campeonatos', title: 'Campeonatos',
    loadComponent: () => import('./components/campeonatos-list/campeonatos-list').then((m) => m.CampeonatosList) },
  { path: 'campeonatos/:id', title: 'Campeonato',
    loadComponent: () => import('./components/campeonato-detalle/campeonato-detalle').then((m) => m.CampeonatoDetalle) },
  { path: 'login', title: 'Iniciar sesión',
    loadComponent: () => import('./components/login/login').then((m) => m.Login) },
  {
    path: 'mis-reservas',
    canActivate: [authGuard],
    title: 'Mis reservas',
    loadComponent: () => import('./components/mis-reservas/mis-reservas').then((m) => m.MisReservas)
  },
  {
    path: 'admin',
    canActivate: [adminGuard],
    children: [
      {
        path: '', title: 'Administración',
        loadComponent: () => import('./components/admin/admin').then((m) => m.Admin)
      },
      {
        path: 'canchas', title: 'Administrar canchas',
        loadComponent: () => import('./components/admin-canchas/admin-canchas').then((m) => m.AdminCanchas)
      },
      {
        path: 'canchas/nueva', title: 'Nueva cancha',
        loadComponent: () => import('./components/cancha-form/cancha-form').then((m) => m.CanchaForm)
      },
      {
        path: 'canchas/:id/editar', title: 'Editar cancha',
        loadComponent: () => import('./components/cancha-form/cancha-form').then((m) => m.CanchaForm)
      },
      {
        path: 'reservas', title: 'Reservas',
        loadComponent: () => import('./components/admin-reservas/admin-reservas').then((m) => m.AdminReservas)
      },
      {
        path: 'check-in', title: 'Check-in',
        loadComponent: () => import('./components/admin-checkin/admin-checkin').then((m) => m.AdminCheckin)
      },
      {
        path: 'campeonatos', title: 'Administrar campeonatos',
        loadComponent: () => import('./components/admin-campeonatos/admin-campeonatos').then((m) => m.AdminCampeonatos)
      },
      {
        path: 'campeonatos/nuevo', title: 'Nuevo campeonato',
        loadComponent: () => import('./components/campeonato-form/campeonato-form').then((m) => m.CampeonatoForm)
      },
      {
        path: 'campeonatos/:id/editar', title: 'Editar campeonato',
        loadComponent: () => import('./components/campeonato-form/campeonato-form').then((m) => m.CampeonatoForm)
      },
      {
        path: 'campeonatos/:id/gestion', title: 'Gestionar torneo',
        loadComponent: () => import('./components/admin-torneo/admin-torneo').then((m) => m.AdminTorneo)
      },
      {
        path: 'reportes', title: 'Reportes',
        loadComponent: () => import('./components/admin-reportes/admin-reportes').then((m) => m.AdminReportes)
      },
      {
        path: 'comunicados', title: 'Comunicados',
        loadComponent: () => import('./components/admin-comunicados/admin-comunicados').then((m) => m.AdminComunicados)
      }
    ]
  },
  { path: '**', redirectTo: '' }
];