import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

List<String> pdfStreams(Uint8List pdf) {
  final text = latin1.decode(pdf);
  return [
    for (final stream in RegExp(
      r'/FlateDecode/Length (\d+)>>stream\n',
    ).allMatches(text))
      latin1.decode(
        zlib.decode(
          pdf.sublist(stream.end, stream.end + int.parse(stream[1]!)),
        ),
      ),
  ];
}

int pdfTextCount(String drawing) =>
    RegExp(r'\bBT\b').allMatches(drawing).length;
