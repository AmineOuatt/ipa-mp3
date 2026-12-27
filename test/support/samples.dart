import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const second = Duration(seconds: 1);

Map<String, dynamic> audio(
  String name, {
  String? group,
  List<Map<String, dynamic>> segments = const [],
}) => {
  'path': '/music/$name.mp3',
  'name': name,
  'segments': segments,
  'groupId': group,
  'sourceReciterName': null,
  'sourceSurahName': null,
  'sourceSurahId': null,
  'playlistIndex': null,
};

Map<String, dynamic> segment(String name, int start, int end) => {
  'id': name,
  'name': name,
  'start': start * 1000,
  'end': end * 1000,
};

Map<String, Object> phone(
  List<Map<String, dynamic>> library, [
  List<Map<String, dynamic>> groups = const [],
]) => {'library': jsonEncode(library), 'audioGroups': jsonEncode(groups)};

/// The name of the open audio, at the top of the screen.
Finder title(String name) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(name));

/// The menu of the audio or group called [name], in the library.
Finder menuOf(String name) => find.descendant(
  of: find.ancestor(of: find.text(name), matching: find.byType(ListTile)).last,
  matching: find.byIcon(Icons.more_vert),
);
