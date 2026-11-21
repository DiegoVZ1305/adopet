import 'package:adoptapet/data/models/adoption_request.dart';
import 'package:adoptapet/data/models/donation.dart';
import 'package:adoptapet/data/models/pet.dart';
import 'package:adoptapet/data/models/pet_filter.dart';
import 'package:adoptapet/data/models/pet_recommendation.dart';
import 'package:adoptapet/data/models/user_profile.dart';

/// Estado que comparten los pasos de un mismo escenario.
///
/// Gherkin no pasa contexto de un paso al siguiente, y los pasos generados son
/// funciones libres, así que el escenario necesita un lugar donde dejar lo que
/// construyó un `Dado` para que lo lea el `Entonces`. Los hooks llaman a
/// [reiniciar] antes de cada escenario, de modo que ninguno hereda el estado
/// del anterior.
///
/// Cada campo se lee por un getter que falla con un mensaje legible si el
/// escenario olvidó el `Dado` correspondiente. Sin eso el fallo sería un
/// `Null check operator used on a null value` que no dice qué paso falta.
abstract final class Mundo {
  static PetFilter? _filtro;
  static Donation? _donacion;
  static Donation? _donacionRegistrada;
  static AdoptionRequest? _solicitud;
  static UserProfile? _perfil;
  static List<Pet>? _catalogo;
  static PetSearchResult? _resultado;

  static void reiniciar() {
    _filtro = null;
    _donacion = null;
    _donacionRegistrada = null;
    _solicitud = null;
    _perfil = null;
    _catalogo = null;
    _resultado = null;
  }

  static T _exigir<T>(T? valor, String paso) =>
      valor ?? (throw StateError('Falta el paso «$paso» en este escenario.'));

  static PetFilter get filtro =>
      _exigir(_filtro, 'un filtro de mascotas vacío');
  static set filtro(PetFilter valor) => _filtro = valor;

  static Donation get donacion =>
      _exigir(_donacion, 'que registro una donación de ... bolivianos');
  static set donacion(Donation valor) => _donacion = valor;

  /// La donación tal como se registró, antes de que el refugio la resolviera.
  static Donation get donacionRegistrada => _exigir(
    _donacionRegistrada,
    'que registro una donación de ... bolivianos',
  );
  static set donacionRegistrada(Donation valor) => _donacionRegistrada = valor;

  static AdoptionRequest get solicitud =>
      _exigir(_solicitud, 'que solicito la adopción de ...');
  static set solicitud(AdoptionRequest valor) => _solicitud = valor;

  static UserProfile get perfil => _exigir(_perfil, 'un perfil con el rol ...');
  static set perfil(UserProfile valor) => _perfil = valor;

  static List<Pet> get catalogo =>
      _exigir(_catalogo, 'el catálogo de mascotas disponibles');
  static set catalogo(List<Pet> valor) => _catalogo = valor;

  static PetSearchResult get resultado =>
      _exigir(_resultado, 'busco mascotas con ...');
  static set resultado(PetSearchResult valor) => _resultado = valor;
}
