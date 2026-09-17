import '../../../domain/usecases/update_bookmark_note_use_case.dart';

class UpdateBookmarkNoteRequestModel {
  final String note;

  const UpdateBookmarkNoteRequestModel({required this.note});

  factory UpdateBookmarkNoteRequestModel.fromDomain(
    UpdateBookmarkNoteParams params,
  ) {
    return UpdateBookmarkNoteRequestModel(note: params.note);
  }

  Map<String, dynamic> toJson() => {'note': note};
}
