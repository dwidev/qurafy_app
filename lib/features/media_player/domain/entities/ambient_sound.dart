/// Suara latar yang bisa dicampur ke murottal.
enum AmbientSound {
  none('Mati'),
  rain('Hujan'),
  wind('Angin'),
  ocean('Ombak'),
  fire('Api unggun'),
  forest('Hutan'),
  night('Malam');

  final String label;

  const AmbientSound(this.label);
}
