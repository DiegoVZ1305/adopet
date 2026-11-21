import 'package:adoptapet/data/models/adoption_request.dart';
import 'package:adoptapet/data/models/donation.dart';

/// Fecha fija para los escenarios: nada de lo que se comprueba depende del
/// reloj, y una fecha constante hace que un fallo sea siempre reproducible.
final DateTime fechaDeReferencia = DateTime.utc(2026, 11, 21, 12);

/// Una donación con el estado cambiado.
///
/// `Donation` es inmutable y no tiene `copyWith`, así que el cambio de estado
/// se hace reconstruyéndola igual que haría `fromJson` al releerla de
/// Supabase: así el escenario comprueba el modelo tal como lo usa la app.
Donation conEstado(Donation original, String estado) => Donation(
  id: original.id,
  userId: original.userId,
  shelterId: original.shelterId,
  amount: original.amount,
  currency: original.currency,
  message: original.message,
  status: estado,
  createdAt: original.createdAt,
);

/// Una solicitud de adopción con el estado cambiado.
AdoptionRequest conEstadoSolicitud(AdoptionRequest original, String estado) =>
    AdoptionRequest(
      id: original.id,
      userId: original.userId,
      petId: original.petId,
      shelterId: original.shelterId,
      status: estado,
      message: original.message,
      adminNote: original.adminNote,
      createdAt: original.createdAt,
      petName: original.petName,
      petImageUrl: original.petImageUrl,
      petSpecies: original.petSpecies,
      shelterName: original.shelterName,
      userName: original.userName,
      userEmail: original.userEmail,
    );
