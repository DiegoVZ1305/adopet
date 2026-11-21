/// Techos de filas para las consultas en lista.
///
/// Sin limite, cada pantalla se traia la tabla entera. Con los datos de hoy
/// no se nota, pero el coste crece con el catalogo y PostgREST corta en 1000
/// por su cuenta sin avisar.
class QueryLimits {
  QueryLimits._();

  /// Cuadriculas de mascotas y refugios.
  static const int catalog = 120;

  /// Listas propias del usuario: solicitudes, citas, donaciones, chats.
  static const int userList = 100;

  /// Mensajes que se cargan al abrir un chat.
  static const int messages = 200;

  /// Tablas del panel de administracion.
  static const int adminTable = 300;
}
