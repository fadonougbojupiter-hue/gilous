import 'dart:io';

import 'package:gilous_dict/gilous_dict_io.dart';
import 'package:gilous_server/gilous_server.dart';

Future<void> main() async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final dictPath = Platform.environment['GILOUS_DICT_PATH'] ??
      '../gilous_dict/lib/assets/fr_words_1_9.txt.gz';
  final tbPath = Platform.environment['GILOUS_TIEBREAK_PATH'] ??
      '../gilous_dict/lib/assets/fr_tiebreak.txt.gz';
  final displayPath = Platform.environment['GILOUS_DISPLAY_PATH'] ??
      '../gilous_dict/lib/assets/fr_display_words.txt.gz';
  final defsPath = Platform.environment['GILOUS_DEFINITIONS_PATH'] ??
      '../gilous_dict/lib/assets/fr_definitions.txt.gz';

  final dictionary = await FrenchDictionaryLoaderIo.loadFromFiles(
    dictFile: File(dictPath),
    tiebreakFile: File(tbPath),
    displayWordsFile: File(displayPath),
    definitionsFile: File(defsPath),
  );

  final server = GilousServer(dictionary: dictionary);
  final boundPort = await server.start(port: port);
  stdout.writeln(
    'Serveur A A Z GILOUS demarre sur le port $boundPort '
    '(${dictionary.wordCount} mots charges).',
  );
}
