import 'dart:io';

import 'french_dictionary.dart';

/// Chargeur fichier local pour serveur Dart et tests hors Flutter.
class FrenchDictionaryLoaderIo {
  static Future<FrenchDictionary> loadFromFiles({
    required File dictFile,
    File? tiebreakFile,
    File? displayWordsFile,
    File? definitionsFile,
  }) async {
    final dictBytes = await dictFile.readAsBytes();
    final tbBytes =
        tiebreakFile != null && await tiebreakFile.exists()
            ? await tiebreakFile.readAsBytes()
            : null;
    final dwBytes =
        displayWordsFile != null && await displayWordsFile.exists()
            ? await displayWordsFile.readAsBytes()
            : null;
    final defBytes =
        definitionsFile != null && await definitionsFile.exists()
            ? await definitionsFile.readAsBytes()
            : null;
    return FrenchDictionary.fromGzipBytes(
      dictBytes,
      tiebreakGzipBytes: tbBytes,
      displayWordsGzipBytes: dwBytes,
      definitionsGzipBytes: defBytes,
    );
  }
}
