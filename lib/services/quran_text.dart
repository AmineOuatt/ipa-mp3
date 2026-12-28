/// Turns the Uthmani text of the Quran into the words that the speech model
/// writes: only letters, without harakat or signs, in the Uthmani spelling.
///
/// It follows `normalize` in `code/quran_asr/text.py` of the model
/// `Abdou/quran-asr-tiny`. Both must stay the same, or words do not match.
library;

const _letters = 'ءابتثجحخدذرزسشصضطظعغفقكلمنهوي';

const _sameLetter = {
  'أ': 'ا',
  'إ': 'ا',
  'آ': 'ا',
  'ٱ': 'ا',
  'ٲ': 'ا',
  'ٳ': 'ا',
  'ى': 'ي',
  'ئ': 'ي',
  'ے': 'ي',
  'ی': 'ي',
  'ؤ': 'و',
  'ة': 'ه',
  'ک': 'ك',
};

final _space = RegExp(r'[\s\u00A0]+');

/// The words of [text]. A lone alif or ya belongs to the word before it: no
/// word of the Quran is only one of these letters.
List<String> cleanWords(String text) {
  final words = <String>[];
  for (final part in text.split(_space)) {
    final word = _cleanWord(part);
    if ((word == 'ا' || word == 'ي') && words.isNotEmpty) {
      words.last += word;
    } else if (word.isNotEmpty) {
      words.add(word);
    }
  }
  return words;
}

String _cleanWord(String word) {
  final result = StringBuffer();
  for (final rune in word.runes) {
    final character = String.fromCharCode(rune);
    final letter = _sameLetter[character] ?? character;
    if (_letters.contains(letter)) result.write(letter);
  }
  return result.toString();
}
