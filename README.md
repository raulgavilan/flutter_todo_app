# Todo App

Aplicación de tareas hecha con Flutter. Guarda los datos en el teléfono con SQLite y envía recordatorios con notificaciones locales.

<!-- Agregá aquí dos o tres capturas: ![Lista de tareas](docs/lista.png) -->

## Funciones

- Crear, editar, completar y borrar tareas, también varias a la vez
- Fecha límite y hora de recordatorio
- Tareas que se repiten por día, semana, mes o año
- Comentarios en cada tarea
- Búsqueda y filtros: todas, pendientes, completadas y atrasadas
- Textos en español e inglés (algunas pantallas todavía están solo en inglés)

## Tecnologías

- Flutter y Dart
- SQLite (`sqflite`)
- `flutter_local_notifications` y `timezone`
- `intl` para idiomas y fechas

## Estructura

```
lib/
  main.dart     Lista principal, filtros y tareas repetidas
  models/       Task y Comment
  services/     Base de datos y notificaciones
  widgets/      Pantallas de edición y comentarios
  l10n/         Textos en español e inglés
test/           Pruebas del modelo Task
```

## Cómo ejecutarla

```bash
flutter pub get
flutter run
```

Para correr las pruebas:

```bash
flutter test
```

## Autor

Raúl Gavilán · [GitHub](https://github.com/raulgavilan) · [LinkedIn](https://www.linkedin.com/in/raul-gavilan-13747539a/)
