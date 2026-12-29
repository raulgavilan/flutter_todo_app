// ignore: unused_import

import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Mi Sistema';

  @override
  String get allTasks => 'Todas';

  @override
  String get pendingTasks => 'Pendientes';

  @override
  String get completedTasks => 'Completadas';

  @override
  String get overdueTasks => 'Atrasadas';

  @override
  // TODO: implement addTask
  String get addTask => 'Agregar tarea';

  @override
  // TODO: implement cancelSelected
  String get cancelSelected => 'Cancelar seleccionados';

  @override
  // TODO: implement complete
  String get complete => 'Completado';

  @override
  // TODO: implement deleteSelected
  String get deleteSelected => 'Borrar seleccionados';

  @override
  // TODO: implement due
  String get due => 'Fecha ';

  @override
  // TODO: implement noOverdueTask
  String get noCompletedTask =>
      'No hay tareas completas!\nCompleta algunas tareas para verlas aqui';

  @override
  // TODO: implement noOverdueTask
  String get noOverdueTask =>
      'No hay tareas atrasadas!\nBuen trabajo, sigue así!';

  @override
  // TODO: implement noPendingTask
  String get noPendingTask => 'No hay tareas pendientes!';

  @override
  // TODO: implement noTaskFoundMatch
  String get noTaskFoundMatch =>
      'No se encontró ninguna tarea que coincida con ';

  @override
  // TODO: implement noTaskYet
  String get noTaskYet =>
      'Todavía no hay tareas!\nPresiona Agregar tareas para empezar';

  @override
  // TODO: implement searchText
  String get searchText => 'Buscar tarea...';

  @override
  // TODO: implement selected
  String get selected => 'Seleccionada';

  @override
  // TODO: implement taskAddedSuccessfully
  String get taskAddedSuccessfully => 'Tarea agregada exitosamente!';

  @override
  // TODO: implement taskUpdatedSuccessfully
  String get taskUpdatedSuccessfully => 'Tarea actualizada exitosamente';

  @override
  // TODO: implement taskDeleted
  String get taskDeleted => 'Tarea borrada';

  @override
  // TODO: implement tasksTotal
  String get tasksTotal => 'Tareas totales';

  @override
  // TODO: implement today
  String get today => 'Hoy';

  @override
  // TODO: implement tomorrow
  String get tomorrow => 'Mañana';

  @override
  // TODO: implement yesterday
  String get yesterday => 'Ayer';

  @override
  // TODO: implement taskCompleted
  String get taskCompleted => 'Tarea completada!';

  @override
  // TODO: implement taskMarkedPending
  String get taskMarkedPending => 'Tarea marcada como pendiente';

  @override
  String greeting(String name) {
    return 'Hola, $name';
  }

  @override
  String errorMessage(String type, String e) {
    switch (type) {
      case 'failedToLoadTasks':
        return 'Falla al cargar las tareas, $e';
      case 'failedToAddTasks':
        return 'Falla al agregar la tarea, $e';
      case 'failedUpdateTask':
        return 'Falla al actualizar tarea, $e';
      case 'failedDeleteTask':
        return 'Falla al eliminar tarea, $e';
      default:
        return e;
    }
  }

  @override
  String deletedTasks(int amount) {
    return '${amount} tarea(s) eliminadas.';
  }

  @override
  String selectedTasks(int amount) {
    return '${amount} seleccionadas.';
  }

  @override
  String noTaskMatching(String text) {
    return 'No hay tareas coincidentes con "${text}"';
  }

  @override
  String dueDate(String text) {
    return 'Fecha: ${text}';
  }

  @override
  String completedDate(String text) {
    return 'Completado : ${text}';
  }

  @override
  String totalTasks(int amount) {
    return '${amount} tareas en total';
  }
}
